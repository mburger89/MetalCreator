import CreatorGraph

/// The built-in node types in palette order: the vertical slice's 26 (spec §7.1), the sketcher's Plane from Face and
/// Sketch (sketcher spec §7, S4), the Lists & Trees nodes (7a spec §4), the Patterns nodes, the Fields nodes (fields spec §3) and the
/// Implicit nodes (implicit spec §3); the Mesh nodes follow in a later task.
public enum BuiltInNodes {
    public static let all: [any NodeDefinition.Type] = [
        NumberNode.self, IntegerNode.self, VectorNode.self, PlaneNode.self, PlaneFromFaceNode.self, GraphParameterNode.self,
        SeriesNode.self, RangeNode.self, GridPointsNode.self, ConvertUnitsNode.self,
        RectangleNode.self, RoundedRectangleNode.self, CircleNode.self, RegularPolygonNode.self, PolylineNode.self,
        SketchNode.self,
        ExtrudeNode.self, RevolveNode.self, LoftNode.self, BooleanNode.self, TransformNode.self,
        EdgesByTagNode.self, EdgesByDirectionNode.self, EdgeFilterNode.self, AllEdgesNode.self, EdgeSetOpNode.self,
        FilletNode.self, ChamferNode.self,
        LinearPatternNode.self, GridPatternNode.self, CircularPatternNode.self, CurvePatternNode.self,
        FacePatternNode.self,
        PlaceNode.self, PointsToPlacementsNode.self,
        HolePatternNode.self, BossPatternNode.self, SlotPatternNode.self, PatternFeatureNode.self,
        FlattenNode.self, GraftNode.self, PartitionNode.self, TreeStatisticsNode.self, ListItemNode.self, BranchByPathNode.self,
        PathMapperNode.self, MergeNode.self,
        CullPatternNode.self,
        CullIndexNode.self,
        CullByRegionNode.self,
        RandomReduceNode.self,
        RandomValuesNode.self,
        JitterNode.self,
        DistanceFieldNode.self, LinearGradientNode.self, RadialGradientNode.self, NoiseFieldNode.self,
        ImageFieldNode.self,
        FieldAddNode.self, FieldMultiplyNode.self, FieldMinMaxNode.self, FieldRemapNode.self, FieldClampNode.self,
        FieldSmoothBlendNode.self, SampleFieldNode.self, CullByFieldNode.self, FieldScatterNode.self,
        ImplicitSphereNode.self, ImplicitBoxNode.self, ImplicitCylinderNode.self, ImplicitUnionNode.self, ImplicitSubtractNode.self,
        ImplicitIntersectNode.self, ImplicitShellNode.self, ImplicitOffsetNode.self, TextureNode.self, ToImplicitNode.self,
        IsosurfaceNode.self, DrainHolesNode.self,
        TPMSNode.self, StrutLatticeNode.self, VoronoiLatticeNode.self,
        MeshNode.self, DecimateNode.self, CheckThinWallsNode.self, CheckTrappedVolumesNode.self, MeshToSolidNode.self,
        ImportMeshNode.self,
        ImportKiCadBoardNode.self,
        ImportModelNode.self,
        CurveThroughPointsNode.self, CurveFromEdgesNode.self, ProfileToCurvesNode.self, ExtrudeCurveNode.self, RevolveCurveNode.self,
        LoftSurfaceNode.self, SweepNode.self, PlanarSurfaceNode.self, NetworkSurfaceNode.self, BoundaryPatchNode.self,
        EditSurfaceNode.self, EditCurveNode.self, RebuildSurfaceNode.self, RebuildCurveNode.self,
        TrimSurfaceNode.self, SplitSurfaceNode.self, IntersectionCurvesNode.self, ExtendSurfaceNode.self,
        MatchSurfaceNode.self, BlendSurfaceNode.self,
        SewNode.self, ThickenNode.self, OffsetSurfaceNode.self, CapPlanarHolesNode.self, SplitSolidNode.self,
        SeparateSolidsNode.self,
        OutputNode.self,
    ]

    /// Create nodes with `registry.makeNode(_:at:)`: it seeds `defaultSettings` and flags
    /// Output nodes, the same way the editor's palette does.
    public static let registry = NodeRegistry(all)
}
