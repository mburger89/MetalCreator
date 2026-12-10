/// The `style` setting of Hex and Voronoi: whether the walls or the cells carry the depth. The raw value is what the control stores.
enum WallStyle: Int, CaseIterable {
    case ridges, cells

    /// The names the segmented control shows, in raw-value order.
    static let options = ["Ridges", "Cells"]
}
