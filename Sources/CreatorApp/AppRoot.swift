import CreatorEditor
import CreatorSketchEditor
import CreatorStyle
import CreatorViewport
import MetalUI

/// The window's content (spec §6.1): the viewport fills the window, and the glass top bar, the graph panel in its dock
/// and the inspector float over it. A pick in progress shows its banner over the top. While sketching, the pointer
/// readout is drawn over all of those (it never takes the pointer). The add-node palette and a node-library type
/// being dragged float over everything (spec §6.2), drawn last so nothing clips or covers them. Every view below
/// reads the app's theme from the environment, and the window's MetalUI controls follow its light or dark (spec §6.6).
/// All behaviour is in `AppModel`; this is glue.
public struct AppRoot: Component {
    public let model: AppModel
    public let input: AppInput
    /// The window buttons' space under a hidden title bar (gap M6-c; at the right on SDL, MetalUI S1); zero in a standard
    /// window. `TopBar` clears it at both ends.
    @Environment(\.titleBarInsets) var titleBarInsets

    public init(model: AppModel, input: AppInput) {
        self.model = model
        self.input = input
    }

    public var content: some ElementGroup {
        ZStack(alignment: .topLeading) {
            if model.mode == .drawing {
                DrawingDock(model: model)
            } else {
                ViewportPane(model: model.viewport)
            }
            VStack(alignment: .leading, spacing: AppLayout.margin.px) {
                ZStack {
                    TopBar(model: model,
                           clearance: Pixels(Float(AppLayout.topBarClearance(titleBarInsets: titleBarInsets))),
                           trailingClearance: Pixels(Float(AppLayout.topBarTrailingClearance(titleBarInsets: titleBarInsets))))
                }
                .frame(height: AppLayout.topBarHeight.px)
                PanelArea(model: model)
            }
            .padding(Edges(all: AppLayout.margin.px))
            // Under a hidden title bar the window is dragged by its top bar (gap M6-c): this strip, and the bar's empty space.
            // Drawn above the panels so a sketch's chrome backdrop (a drag gesture from y = 12) cannot take a press in it;
            // it ends where the bar's controls start, so it covers none of them.
            WindowDragHandle()
                .frame(maxWidth: .infinity)
                .frame(height: AppLayout.windowDragStripHeight.px)
            if let session = model.modelDimension {
                HStack {
                    Spacer()
                    ModelDimensionBanner(model: model, session: session).fixedSize()
                    Spacer()
                }
                .padding(bannerPadding)
            }
            if let pick = model.pick {
                HStack {
                    Spacer()
                    PickBanner(model: model, picked: pick.trimRegions != nil ? pick.pickedPieces.count
                                   : pick.texture != nil ? pick.pickedFaces.count : pick.picked.count,
                               prompt: pick.prompt).fixedSize()
                    Spacer()
                }
                .padding(bannerPadding)
            }
            if let session = model.sketch { PointerReadoutView(model: session.editor) }
            if let session = model.controlNet {
                ControlNetKeys(model: model, session: session)
                ControlNetBoxView(session: session)
            }
            // The legend and the mesh badge belong to the 3D view; Drawing shows neither (plan R28).
            if model.mode == .model {
                FieldLegendDock(model: model)
                MeshBadgeDock(model: model)
            }
            SlowEvaluationDock(model: model)
            AIConnectedDock(model: model)
            ExportSheetDock(model: model)
            PaletteDock(model: model)
            LibraryDragOverlay(model: model.editor)
        }
        .onChange(of: model.editor.inspectorRequest) { _, request in
            if let request { model.handle(request) }
        }
        .alert(model.alert?.title ?? "", isPresented: Binding(get: { model.alert != nil }, set: { shown in
            if !shown { model.alert = nil }
        }), presenting: model.alert) { alert in
            if case .discardChanges = alert {
                Button("Discard Changes", role: .destructive) { Task { await model.discardChanges() } }
                Button("Cancel", role: .cancel) { model.keepChanges() }
            } else if case .saveChanges = alert {
                for answer in SaveChangesAnswer.allCases {
                    Button(answer.title, role: answer.role) { Task { await model.answerSaveChanges(answer) } }
                }
            }
        } message: { alert in
            Text(alert.message)
        }
        .environment(model.themes)
        .preferredColorScheme(model.themes.current.isDark ? .dark : .light)
    }

    /// The padding that centres a banner in the model area, clear of the section dock's cards (`AppLayout.bannerInsets`).
    private var bannerPadding: Edges<Pixels> {
        let insets = AppLayout.bannerInsets(dock: model.editor.dock, panelWidth: model.panelWidth, panelHeight: model.panelHeight,
                                            cardsShown: model.showsSectionCards)
        return Edges(top: insets.top.px, right: insets.trailing.px, bottom: Pixels(0), left: insets.leading.px)
    }
}
