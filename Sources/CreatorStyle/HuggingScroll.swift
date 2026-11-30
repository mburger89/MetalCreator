import MetalUI

/// A scroll view that is only as tall as its page, up to the height it is offered, and scrolls past that.
///
/// A MetalUI `ScrollView` fills the height it is offered, so a short inspector page in one has glass the window's full height.
/// The obvious fixes both cost something: `ViewThatFits(in: .vertical) { page; ScrollView { page } }` picks exactly but is
/// ineligible for MetalUI's retained replay by design (ruling VF-H), and a height estimate (what `InspectorPanel` used) is a
/// guess. MetalUI's recommendation (gap DH-b) is this layout: measure the scroll view at the proposal's width and no height,
/// where it reports its content's height, and answer the smaller of that and the proposed height. It builds once, hugs a
/// short page, scrolls a tall one and refuses no graft. MetalUI #471 (DH-b, SA-V) now caps
/// `ScrollView { page }.frame(maxHeight: H).fixedSize(horizontal: false, vertical: true)` at H as SwiftUI does, but that
/// spelling needs H known up front and this layout takes the offered height itself, so it stays.
public struct HuggingScroll<Page: ElementGroup>: Component {
    let page: Page

    public init(@ElementBuilder _ page: () -> Page) {
        self.page = page()
    }

    public var content: some ElementGroup {
        HuggingScrollLayout {
            ScrollView { page }
        }
    }
}

/// The layout behind `HuggingScroll`: one child, as tall as it would be unconstrained, capped at the proposed height.
struct HuggingScrollLayout: ProposalLayout {
    /// The size the one child is placed at for `proposal`, and the one `sizeThatFits` answers.
    private func fitted(_ proposal: ProposedSize, child: (ProposedSize) -> SizeD) -> SizeD {
        let ideal = child(ProposedSize(width: proposal.width, height: nil))
        guard let room = proposal.height, room.isFinite else { return ideal }
        return SizeD(width: ideal.width, height: Swift.min(ideal.height, Swift.max(0, room)))
    }

    func sizeThatFits(proposal: ProposedSize, subviews: MeasurementSubviews) -> LayoutMeasurement {
        guard !subviews.isEmpty else { return LayoutMeasurement(size: SizeD(width: 0, height: 0)) }
        return LayoutMeasurement(size: fitted(proposal) { subviews[0].sizeThatFits($0).size })
    }

    func placeSubviews(in bounds: LayoutRect, proposal: ProposedSize, subviews: PlacementSubviews) {
        guard !subviews.isEmpty else { return }
        subviews[0].place(at: Point(x: bounds.x, y: bounds.y), anchor: .topLeading,
                          proposal: ProposedSize(width: bounds.width, height: bounds.height))
    }
}
