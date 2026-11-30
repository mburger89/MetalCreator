import CreatorGraph
import CreatorStyle
import MetalUI

/// The context inspector (spec §6.4): the selected node's header and sections, then the document
/// parameters, which are always listed. The app shell (M6) docks it on the right.
public struct InspectorPanel: Component, Equatable {
    public let model: EditorModel
    @Environment(ThemeStore.self) var themes: ThemeStore?

    public init(model: EditorModel) {
        self.model = model
    }

    /// Compares the model by identity: it is a final `@Observable` class, so MetalUI re-evaluates the panel when a property
    /// its content read (the selection, the results, the parameters) changes; the theme comes from the environment, which
    /// MetalUI's environment epoch covers.
    public nonisolated static func == (lhs: InspectorPanel, rhs: InspectorPanel) -> Bool {
        lhs.model === rhs.model
    }

    /// The page, in a `HuggingScroll`: as tall as the page, up to the room the window offers, then it scrolls (display finding 1;
    /// gap DH-b). The layout measures rather than estimates, and unlike a `ViewThatFits` it stays eligible for MetalUI's retained
    /// replay, which the steady-frame pins in `CanvasContentSkipWindowTests` hold the inspector to.
    public var content: some ElementGroup {
        let page = model.inspectorPage
        return GlassPanel(.inspector) {
            HuggingScroll { pageBody(page) }
        }
    }

    private func pageBody(_ page: InspectorPage) -> some ElementGroup {
        VStack(alignment: .leading, spacing: Pixels(10)) {
            if let header = page.header {
                InspectorHeaderView(header: header)
            }
            if let group = page.group {
                GroupPanelView(panel: group, model: model)
            }
            ForEach(page.identifiedSections, id: \.id) { identified in
                let section = identified.section
                InspectorSectionView(title: section.title) {
                    ForEach(section.rows.indices, id: \.self) { index in
                        InspectorRowView(row: section.rows[index], model: model, node: page.header?.node)
                    }
                }
            }
            if let comment = page.comment {
                CommentInspectorView(page: comment, model: model)
            }
            InspectorSectionView(title: "Document Parameters") {
                if page.parameters.isEmpty {
                    Text("No parameters").font(.caption).foregroundStyle(Palette(themes).secondaryText.color)
                }
                ForEach(page.parameters, id: \.id) { row in
                    ParameterRowView(row: row, model: model)
                }
            }
        }
        .frame(width: Pixels(280), alignment: .topLeading)
    }
}
