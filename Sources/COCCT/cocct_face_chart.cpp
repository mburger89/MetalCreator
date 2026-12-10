#include "cocct_internal.hpp"

#include <BRepAdaptor_Surface.hxx>
#include <BRepBuilderAPI_MakeVertex.hxx>
#include <BRepExtrema_DistShapeShape.hxx>
#include <BRepExtrema_SupportType.hxx>
#include <BRepAdaptor_Curve.hxx>
#include <BndLib_Add3dCurve.hxx>
#include <Bnd_Box.hxx>
#include <BRepGProp_Face.hxx>
#include <Extrema_ExtPC.hxx>
#include <BRepTopAdaptor_FClass2d.hxx>
#include <TopAbs_State.hxx>
#include <TopExp.hxx>
#include <TopoDS_Vertex.hxx>
#include <BRep_Builder.hxx>
#include <BRepTools.hxx>
#include <BRep_Tool.hxx>
#include <Geom_Surface.hxx>
#include <OSD_Parallel.hxx>
#include <ShapeAnalysis_Surface.hxx>
#include <TopoDS_Compound.hxx>
#include <TopoDS_Edge.hxx>
#include <gp_Pnt.hxx>
#include <gp_Pnt2d.hxx>
#include <gp_Vec.hxx>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <limits>
#include <mutex>
#include <memory>
#include <string>
#include <vector>

using namespace cocct;

namespace {

TopoDS_Face face_at(const occt_shape *shape, int index) {
    if (!shape) {
        throw user_error("there is no shape to take a face from");
    }
    const TopTools_IndexedMapOfShape all = map_of(shape->shape, TopAbs_FACE);
    if (index < 1 || index > all.Extent()) {
        throw user_error("face index out of range");
    }
    return TopoDS::Face(all(index));
}

/// `value` moved by whole periods to lie within half a period of `middle`.
double wrapped(double value, double middle, double period) {
    return middle + (value - middle) - period * std::round((value - middle) / period);
}

/// One border edge, ready to measure a point against: its curve, the extrema of a point against that curve and its two ends.
struct RimEdge {
    BRepAdaptor_Curve curve;
    Extrema_ExtPC extrema;
    gp_Pnt first_end, last_end;
    /// The edge's bounding box, which lower-bounds the distance to it.
    Bnd_Box box;

    explicit RimEdge(const TopoDS_Edge &edge) : curve(edge) {
        BndLib_Add3dCurve::Add(curve, 1e-6, box);
        extrema.Initialize(curve, curve.FirstParameter(), curve.LastParameter(), 1e-10);
        first_end = curve.Value(curve.FirstParameter());
        last_end = curve.Value(curve.LastParameter());
    }

    /// The distance from `point` to the edge when it is under `bound` (else `bound`, which the caller already has); negative when OCCT
    /// could not find it. An edge whose box is `bound` or more away is skipped.
    double distance(const gp_Pnt &point, double bound) {
        Bnd_Box at;
        at.Add(point);
        if (box.Distance(at) >= bound) {
            return bound;
        }
        double best = std::min({bound, point.Distance(first_end), point.Distance(last_end)});
        extrema.Perform(point);
        if (!extrema.IsDone()) {
            return -1;
        }
        for (int i = 1; i <= extrema.NbExt(); ++i) {
            if (extrema.IsMin(i)) {
                best = std::min(best, std::sqrt(std::max(0.0, extrema.SquareDistance(i))));
            }
        }
        return best;
    }
};

/// The nearest point of a face to each point of a run, in blocks that OCCT's own thread pool shares out. Each block builds its own
/// extrema, surface-analysis and normal objects, so the threads share only the face, which they read and never change.
struct FaceCoordinatesJob {
    static constexpr int block = 32;

    const TopoDS_Face &face;
    Handle(Geom_Surface) surface;
    bool u_periodic, v_periodic;
    double u_period, v_period, u_middle, v_middle;
    const double *points;
    double *out;
    int count;
    mutable std::atomic<bool> failed{false};
    mutable std::mutex lock;
    mutable std::string message;
    /// True for `occt_face_texture_samples`: five numbers per point (u, v, depth, distance, boundary), not three.
    bool with_boundary = false;
    /// True to measure every point with `BRepExtrema_DistShapeShape` only (the slow path, kept as the test's reference).
    bool reference = false;
    /// Classifies a (u, v) against the face's wires; built once per call and only read by the blocks. Null: no fast path.
    const BRepTopAdaptor_FClass2d *classifier = nullptr;

    int stride() const { return with_boundary ? 5 : 3; }

    /// An edge that borders the face: not degenerate (a pole) and not a seam (one the face meets twice).
    bool is_rim_edge(const TopoDS_Edge &edge) const {
        return !BRep_Tool::Degenerated(edge) && !BRep_Tool::IsClosed(edge, face);
    }

    /// A vertex of the face where every face edge is degenerate or a seam (a cone's apex, a sphere's pole): inside the face, no border.
    bool is_interior_vertex(const TopoDS_Vertex &vertex) const {
        for (TopExp_Explorer edges(face, TopAbs_EDGE); edges.More(); edges.Next()) {
            const TopoDS_Edge edge = TopoDS::Edge(edges.Current());
            if (is_rim_edge(edge) && (TopExp::FirstVertex(edge).IsSame(vertex) || TopExp::LastVertex(edge).IsSame(vertex))) {
                return false;
            }
        }
        return true;
    }

    int blocks() const { return (count + block - 1) / block; }

    void fail(const std::string &text) const {
        std::lock_guard<std::mutex> guard(lock);
        if (!failed.exchange(true)) {
            message = text;
        }
    }

    void operator()(int index) const {
        if (failed.load()) {
            return;
        }
        try {
            BRepExtrema_DistShapeShape distance;
            distance.LoadS2(face);
            ShapeAnalysis_Surface analysis(surface);
            BRepGProp_Face properties(face);
            // The boundary edges, once per block: the edges of the face that are neither degenerate nor a seam.
            BRepExtrema_DistShapeShape boundary_distance;
            std::vector<std::unique_ptr<RimEdge>> rim_edges;
            bool has_boundary = false;
            if (with_boundary) {
                BRep_Builder builder;
                TopoDS_Compound rim;
                builder.MakeCompound(rim);
                for (TopExp_Explorer edges(face, TopAbs_EDGE); edges.More(); edges.Next()) {
                    const TopoDS_Edge edge = TopoDS::Edge(edges.Current());
                    if (!is_rim_edge(edge)) {
                        continue;
                    }
                    builder.Add(rim, edge);
                    rim_edges.push_back(std::make_unique<RimEdge>(edge));
                    has_boundary = true;
                }
                if (has_boundary) {
                    boundary_distance.LoadS2(rim);
                }
            }
            gp_Pnt2d previous;
            bool have_previous = false;
            const int end = std::min(count, (index + 1) * block);
            for (int i = index * block; i < end; ++i) {
                const gp_Pnt point(points[3 * i], points[3 * i + 1], points[3 * i + 2]);
                gp_Pnt nearest;
                double u = 0, v = 0, distance_value = 0;
                // Whether the nearest point is strictly inside the face (not on a border edge, a vertex or a seam).
                bool inside = false;
                bool done = false;
                if (classifier && !reference) {
                    // The fast path: the nearest point of the face's surface, seeded by the previous point's (u, v) as the points
                    // come in block order; it is the face's nearest point when it lies strictly inside the face.
                    const gp_Pnt2d found = have_previous ? analysis.NextValueOfUV(previous, point, 1e-9) : analysis.ValueOfUV(point, 1e-9);
                    double fu = found.X(), fv = found.Y();
                    if (u_periodic) {
                        fu = wrapped(fu, u_middle, u_period);
                    }
                    if (v_periodic) {
                        fv = wrapped(fv, v_middle, v_period);
                    }
                    if (classifier->Perform(gp_Pnt2d(fu, fv), Standard_False) == TopAbs_IN) {
                        const gp_Pnt on_surface = analysis.Value(fu, fv);
                        previous = gp_Pnt2d(fu, fv);
                        have_previous = true;
                        nearest = on_surface;
                        u = fu;
                        v = fv;
                        distance_value = point.Distance(on_surface);
                        inside = true;
                        done = true;
                    }
                }
                if (!done) {
                    have_previous = false;
                    distance.LoadS1(BRepBuilderAPI_MakeVertex(point).Vertex());
                    if (!distance.Perform() || !distance.IsDone() || distance.NbSolution() < 1) {
                        throw user_error("OCCT could not project a point onto the face");
                    }
                    nearest = distance.PointOnShape2(1);
                    if (distance.SupportTypeShape2(1) == BRepExtrema_IsInFace) {
                        distance.ParOnFaceS2(1, u, v);
                    } else {
                        const gp_Pnt2d found = analysis.ValueOfUV(nearest, 1e-7);
                        u = found.X();
                        v = found.Y();
                    }
                    if (u_periodic) {
                        u = wrapped(u, u_middle, u_period);
                    }
                    if (v_periodic) {
                        v = wrapped(v, v_middle, v_period);
                    }
                    if (with_boundary) {
                        // Only the texture samples output these; the plain coordinates skip the edge and vertex tests.
                        distance_value = distance.Value();
                        inside = distance.SupportTypeShape2(1) == BRepExtrema_IsInFace;
                        if (distance.SupportTypeShape2(1) == BRepExtrema_IsOnEdge) {
                            // The nearest point is on a seam or a pole, which is no border: it lies inside the face.
                            inside = !is_rim_edge(TopoDS::Edge(distance.SupportOnShape2(1)));
                        } else if (distance.SupportTypeShape2(1) == BRepExtrema_IsVertex) {
                            inside = is_interior_vertex(TopoDS::Vertex(distance.SupportOnShape2(1)));
                        }
                    }
                }
                gp_Pnt on;
                gp_Vec normal;
                properties.Normal(u, v, on, normal);
                double depth = 0;
                if (normal.Magnitude() > 1e-12) {
                    depth = gp_Vec(nearest, point).Dot(normal) / normal.Magnitude();
                }
                double *slot = out + stride() * i;
                slot[0] = u;
                slot[1] = v;
                slot[2] = depth;
                if (with_boundary) {
                    slot[3] = distance_value;
                    slot[4] = -1;
                    if (has_boundary) {
                        if (inside) {
                            // Each border edge's own extrema, which are exact and far cheaper than a shape-to-shape distance; when
                            // OCCT cannot answer for one, the shape-to-shape distance does.
                            double nearest_rim = -1;
                            if (!reference) {
                                nearest_rim = std::numeric_limits<double>::max();
                                for (const auto &edge : rim_edges) {
                                    const double found = edge->distance(nearest, nearest_rim);
                                    if (found < 0) {
                                        nearest_rim = -1;
                                        break;
                                    }
                                    nearest_rim = std::min(nearest_rim, found);
                                }
                            }
                            if (nearest_rim < 0) {
                                boundary_distance.LoadS1(BRepBuilderAPI_MakeVertex(nearest).Vertex());
                                if (!boundary_distance.Perform() || !boundary_distance.IsDone() || boundary_distance.NbSolution() < 1) {
                                    throw user_error("OCCT could not measure the distance to the face's border");
                                }
                                nearest_rim = boundary_distance.Value();
                            }
                            slot[4] = nearest_rim;
                        } else {
                            slot[4] = 0;
                        }
                    }
                }
            }
        } catch (const user_error &error) {
            fail(error.what());
        } catch (const Standard_Failure &failure) {
            const char *text = failure.GetMessageString();
            fail(std::string("occt: ") + ((text && *text) ? text : "unknown exception"));
        } catch (const std::exception &error) {
            fail(std::string("occt: ") + error.what());
        } catch (...) {
            fail("occt: unknown exception");
        }
    }
};

} // namespace

extern "C" {

int occt_face_chart_info_of(const occt_shape *shape, int face_index, occt_face_chart_info *out, occt_status *status) {
    return guarded(status, [&]() -> int {
        if (!out) {
            throw user_error("there is nowhere to put the face's parametrization");
        }
        const TopoDS_Face face = face_at(shape, face_index);
        const BRepAdaptor_Surface surface(face);
        double u0 = 0, u1 = 0, v0 = 0, v1 = 0;
        BRepTools::UVBounds(face, u0, u1, v0, v1);
        out->u_min = u0;
        out->u_max = u1;
        out->v_min = v0;
        out->v_max = v1;
        out->u_period = (surface.IsUPeriodic() && (u1 - u0) >= surface.UPeriod() * (1 - 1e-6)) ? surface.UPeriod() : 0;
        out->v_period = (surface.IsVPeriodic() && (v1 - v0) >= surface.VPeriod() * (1 - 1e-6)) ? surface.VPeriod() : 0;
        constexpr int steps = 12;
        double along_u = 0, along_v = 0;
        for (int i = 0; i < steps; ++i) {
            for (int j = 0; j < steps; ++j) {
                gp_Pnt on;
                gp_Vec du, dv;
                surface.D1(u0 + (u1 - u0) * (i + 0.5) / steps, v0 + (v1 - v0) * (j + 0.5) / steps, on, du, dv);
                along_u += du.Magnitude();
                along_v += dv.Magnitude();
            }
        }
        out->u_scale = along_u / (steps * steps) > 1e-9 ? along_u / (steps * steps) : 1;
        out->v_scale = along_v / (steps * steps) > 1e-9 ? along_v / (steps * steps) : 1;
        // The largest anisotropy of the parametrization over a 24 x 24 grid: the ratio of the singular values of
        // [dS/du / u_scale, dS/dv / v_scale], leaving out singular samples (R5).
        constexpr int grid = 24;
        constexpr double stretch_limit = 25;
        double stretch = 1;
        for (int i = 0; i < grid; ++i) {
            for (int j = 0; j < grid; ++j) {
                gp_Pnt on;
                gp_Vec du, dv;
                surface.D1(u0 + (u1 - u0) * (i + 0.5) / grid, v0 + (v1 - v0) * (j + 0.5) / grid, on, du, dv);
                if (du.Magnitude() < 1e-9 || dv.Magnitude() < 1e-9) {
                    continue;
                }
                const gp_Vec a = du / out->u_scale;
                const gp_Vec b = dv / out->v_scale;
                const double aa = a.Dot(a), bb = b.Dot(b), ab = a.Dot(b);
                const double trace = aa + bb;
                const double det = aa * bb - ab * ab;
                const double root = std::sqrt(std::max(0.0, trace * trace - 4 * det));
                const double sigma_high = (trace + root) / 2, sigma_low = (trace - root) / 2;
                if (!(sigma_low > 0)) {
                    continue;
                }
                const double ratio = std::sqrt(sigma_high / sigma_low);
                if (ratio <= stretch_limit) {
                    stretch = std::max(stretch, ratio);
                }
            }
        }
        out->stretch = stretch;
        out->degenerate = 0;
        for (TopExp_Explorer edges(face, TopAbs_EDGE); edges.More(); edges.Next()) {
            if (BRep_Tool::Degenerated(TopoDS::Edge(edges.Current()))) {
                out->degenerate = 1;
            }
        }
        return 1;
    });
}

int occt_face_coordinates(const occt_shape *shape, int face_index, const double *points, int point_count, double *out,
                          occt_status *status) {
    return guarded(status, [&]() -> int {
        if (!points || !out || point_count < 0) {
            throw user_error("there are no points to project");
        }
        const TopoDS_Face face = face_at(shape, face_index);
        const BRepAdaptor_Surface adaptor(face);
        double u0 = 0, u1 = 0, v0 = 0, v1 = 0;
        BRepTools::UVBounds(face, u0, u1, v0, v1);
        FaceCoordinatesJob job{face,
                               BRep_Tool::Surface(face),
                               adaptor.IsUPeriodic(),
                               adaptor.IsVPeriodic(),
                               adaptor.IsUPeriodic() ? adaptor.UPeriod() : 0,
                               adaptor.IsVPeriodic() ? adaptor.VPeriod() : 0,
                               (u0 + u1) / 2,
                               (v0 + v1) / 2,
                               points,
                               out,
                               point_count};
        OSD_Parallel::For(0, job.blocks(), job, job.blocks() < 2);
        if (job.failed.load()) {
            throw user_error(job.message.c_str());
        }
        return 1;
    });
}

} // extern "C"

namespace {
int texture_samples(const occt_shape *shape, int face_index, const double *points, int point_count, double *out,
                    occt_status *status, bool reference) {
    return guarded(status, [&]() -> int {
        if (!points || !out || point_count < 0) {
            throw user_error("there are no points to project");
        }
        const TopoDS_Face face = face_at(shape, face_index);
        const BRepAdaptor_Surface adaptor(face);
        double u0 = 0, u1 = 0, v0 = 0, v1 = 0;
        BRepTools::UVBounds(face, u0, u1, v0, v1);
        FaceCoordinatesJob job{face,
                               BRep_Tool::Surface(face),
                               adaptor.IsUPeriodic(),
                               adaptor.IsVPeriodic(),
                               adaptor.IsUPeriodic() ? adaptor.UPeriod() : 0,
                               adaptor.IsVPeriodic() ? adaptor.VPeriod() : 0,
                               (u0 + u1) / 2,
                               (v0 + v1) / 2,
                               points,
                               out,
                               point_count};
        job.with_boundary = true;
        job.reference = reference;
        const BRepTopAdaptor_FClass2d classifier(face, 1e-7);
        job.classifier = &classifier;
        OSD_Parallel::For(0, job.blocks(), job, job.blocks() < 2);
        if (job.failed.load()) {
            throw user_error(job.message.c_str());
        }
        return 1;
    });
}
} // namespace

extern "C" {

int occt_face_texture_samples(const occt_shape *shape, int face_index, const double *points, int point_count, double *out,
                              occt_status *status) {
    return texture_samples(shape, face_index, points, point_count, out, status, false);
}

int occt_face_texture_samples_reference(const occt_shape *shape, int face_index, const double *points, int point_count, double *out,
                                        occt_status *status) {
    return texture_samples(shape, face_index, points, point_count, out, status, true);
}

} // extern "C"
