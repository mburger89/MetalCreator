import CreatorDrawing
import CreatorGeometry
import CreatorStyle
import MetalUI

/// The drawing sheet (plan R12, R27): paper-coloured, under the canvas transform. The paper, its border and title block and each
/// view are layers in paper space; only the offset changes with a pan, so no layer evaluates, and each view layer is
/// `.equatable()` and built only while its frame meets the visible rectangle grown by 20 %. The surface is a MetalUI key
/// region (`hoverKeyRegion`): F, Delete, ⌫, the arrows and Esc act while the pointer is over it and nothing is focused.
/// One `DragGesture` carries the press, drag and release, a middle drag and the scroll wheel pan, ⌘-scroll and a pinch zoom,
/// and `onGeometryChange` tells the model the canvas's size.
public struct SheetCanvas: Component {
    let model: DrawingEditorModel
    @Environment(ThemeStore.self) var themes: ThemeStore?

    public init(model: DrawingEditorModel) {
        self.model = model
    }

    public var content: some ElementGroup {
        let colors = DrawingColors(themes)
        if let picture = model.picture, let layers = model.layers, let sheet = model.sheet {
            surface(picture, layers: layers, sheet: sheet, colors: colors)
        } else {
            EmptyDrawingView(model: model, colors: colors)
        }
    }

    /// What the selection layer draws: the selected annotations, the draft being placed and what the tool would pick.
    private func highlighted(
        in picture: SheetPicture, layers: SheetLayers
    ) -> (strokes: [SheetStroke], fills: [SheetFill], texts: [SheetText], ring: Vector2?) {
        let selected = model.selection
        // The selected annotations' and marks' pieces come from the buckets (a selected derived view's cutting line, arrow or
        // detail circle: DR-3 R13); the hover candidate's stroke stays a lookup in the flat picture, whose order its index names.
        let chosen = layers.selection(annotations: model.selectedAnnotations, marks: selected)
        var strokes = chosen.strokes
        var fills = chosen.fills
        var texts = chosen.texts
        if let draft = model.draftPicture {
            let marks = model.draftViewID
            let draftID = model.draftAnnotationID
            strokes += draft.strokes.filter { $0.annotation == draftID || $0.mark == marks }
            fills += draft.fills.filter { $0.annotation == draftID || $0.mark == marks }
            texts += draft.texts.filter { $0.annotation == draftID || $0.mark == marks }
        }
        var ring: Vector2?
        switch model.hoverCandidate {
        case .edge(_, let index), .outline(_, let index):
            if picture.strokes.indices.contains(index) { strokes.append(picture.strokes[index]) }
        case .corner(_, let point), .centre(_, let point):
            ring = point
        case nil:
            break
        }
        return (strokes, fills, texts, ring)
    }

    /// The texts past MetalUI's re-key cap at the band's `reference`, in the order the layers paint (the frame's, each shown view's
    /// annotations, the selection's); empty groups are left out, so the common sheet has none.
    private func overCapGroups(
        _ picture: SheetPicture, layers: SheetLayers, shown: [DrawingView], marked: [SheetText], reference: Double,
        colors: DrawingColors
    ) -> [SheetOverCapTexts.Group] {
        var groups: [SheetOverCapTexts.Group] = []
        func add(_ id: String, _ texts: [SheetText], ink: HexColor, warning: HexColor, opacity: Double = 1) {
            let over = SheetTextZoom.overCap(texts, reference: reference)
            if !over.isEmpty { groups.append(.init(id: id, texts: over, ink: ink, warning: warning, opacity: opacity)) }
        }
        add("frame", layers.frame.texts, ink: colors.ink, warning: colors.warning)
        for view in shown {
            let texts = layers.annotations(of: view.id).texts
            let pending = model.contents[view.id]?.isPending ?? false
            add("\(view.id):text", texts.filter { !$0.isNotice }, ink: colors.ink, warning: colors.warning, opacity: pending ? 0.4 : 1)
            add("\(view.id):notice", texts.filter(\.isNotice), ink: colors.ink, warning: colors.warning)
        }
        add("selection", marked, ink: colors.highlight, warning: colors.highlight)
        return groups
    }

    /// The paper, then the layers under one scale, in paper space. Every layer is built at the octave band's reference zoom
    /// (`SheetTextZoom.reference`), so its `==` holds across a zoom step within the band, and the group is drawn under
    /// `scaleEffect(zoom / reference)`: MetalUI re-keys the text and paths in it on its 2^(1/8) ladder (DZ-a, DZ-b) and the
    /// floor of one point keeps a hairline visible. Only text past the re-key cap is built at the true zoom, over the group.
    private func paperStack(
        _ picture: SheetPicture, layers: SheetLayers, shown: [DrawingView], hovered: SheetStroke?, colors: DrawingColors,
        style: DrawingStyle
    ) -> some ProposalElementGroup {
        let zoom = model.transform.zoom
        let reference = SheetTextZoom.reference(for: zoom)
        let paper = picture.size
        let marked = highlighted(in: picture, layers: layers)
        let overCap = overCapGroups(
            picture, layers: layers, shown: shown, marked: marked.texts, reference: reference, colors: colors)
        return ZStack(alignment: .topLeading) {
            Rectangle().fill(colors.paper.color).frame(width: (paper.x * zoom).px, height: (paper.y * zoom).px)
            ZStack(alignment: .topLeading) {
                SheetFrameLayer(
                    bucket: layers.frame, images: picture.images, bitmaps: model.bitmaps, zoom: reference, paperHeight: paper.y,
                    colors: colors, style: style)
                    .equatable()
                ForEach(shown, id: \.id) { view in
                    // Linework under annotations, view by view, as one layer used to draw them.
                    let pending = model.contents[view.id]?.isPending ?? false
                    SheetViewLayer(
                        id: view.id, bucket: layers.linework(of: view.id), zoom: reference, paperHeight: paper.y,
                        isPending: pending, colors: colors, style: style)
                        .equatable()
                    SheetAnnotationLayer(
                        id: view.id, bucket: layers.annotations(of: view.id),
                        frame: picture.viewFrames[view.id] ?? Rect2D(min: .zero, max: .zero), zoom: reference,
                        paperHeight: paper.y, isPending: pending, isSelected: model.selection.contains(view.id),
                        hovered: hovered?.view == view.id ? hovered : nil, colors: colors, style: style)
                        .equatable()
                }
                SheetSelectionLayer(
                    strokes: marked.strokes, fills: marked.fills, texts: marked.texts, ring: marked.ring, zoom: reference,
                    paperHeight: paper.y, colors: colors, style: style)
                    .equatable()
            }
            .frame(width: (paper.x * reference).px, height: (paper.y * reference).px, alignment: .topLeading)
            .scaleEffect(zoom / reference, anchor: .topLeading)
            // A scale leaves the layout size alone, so size the group as the paper is at the true zoom: below the reference the
            // unscaled group is larger than the paper and would move the stack's alignment.
            .frame(width: (paper.x * zoom).px, height: (paper.y * zoom).px, alignment: .topLeading)
            .minimumScreenLineWidth(Pixels(1))
            ForEach(overCap) { group in
                SheetOverCapTexts(group: group, zoom: zoom, paperHeight: paper.y)
                    .equatable()
            }
        }
        .offset(x: model.transform.offset.x.px, y: (model.transform.offset.y - paper.y * zoom).px)
        .allowsHitTesting(false)
    }

    private func surface(_ picture: SheetPicture, layers: SheetLayers, sheet: DrawingSheet, colors: DrawingColors) -> some ElementGroup {
        let zoom = model.transform.zoom
        let style = DrawingStyle.of(model.document.settings.standard)
        let visible = model.visibleSheetRect
        // A view is built while its frame and its annotations meet the visible rectangle (plan R16).
        let shown = sheet.views.filter {
            (picture.viewExtents[$0.id] ?? picture.viewFrames[$0.id])?.intersects(visible) ?? true
        }
        let hovered = model.hoveredStroke.flatMap { picture.strokes.indices.contains($0) ? picture.strokes[$0] : nil }
        return colors.surround.color
            .overlay(alignment: .topLeading) {
                paperStack(picture, layers: layers, shown: shown, hovered: hovered, colors: colors, style: style)
            }
            .clipped()
            .gesture(SheetCanvasInput.primaryGesture(model))
            .gesture(SheetCanvasInput.middleGesture(model))
            .gesture(SheetCanvasInput.pinchGesture(model))
            .contentShape(Rectangle())
            .hoverKeyRegion()
            .onKeyPress(phases: [.down, .repeat]) { press in
                guard let key = SheetCanvasInput.key(
                    press.key, modifiers: press.modifiers, isRepeat: press.phase.contains(.repeat)) else { return .ignored }
                return model.keyPressed(key) ? .handled : .ignored
            }
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): model.pointerMoved(to: SheetCanvasInput.vector(point))
                case .ended: model.pointerLeft()
                }
            }
            .onModifierKeysChanged(mask: .shift) { _, held in
                model.modifiersChanged(held.contains(.shift) ? [.shift] : [])
            }
            .onScrollWheel { event in SheetCanvasInput.scrolled(event, model) }
            .onGeometryChange(for: Size<Pixels>.self, of: { $0.size }, action: { size in
                let width = Double(size.width.value), height = Double(size.height.value)
                model.canvasSize = Vector2(width, height)
                model.visibleRect = Rect2D(min: .zero, max: Vector2(width, height))
            })
    }
}
