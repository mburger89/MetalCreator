/// Everything the context inspector shows: the selected node's header and sections (when
/// exactly one node is selected), then the document parameters, which are always listed.
public struct InspectorPage: Equatable, Sendable {
    public var header: InspectorHeader?
    public var sections: [InspectorSectionRows]
    public var parameters: [ParameterRow]
    /// The selected comments' page: set when comments are selected and no node is (`EditorModel.inspectorPage`).
    public var comment: CommentPage?
    /// The definition behind the selected group node, Group Input or Group Output (`EditorModel.groupPanel`).
    public var group: GroupPanel?
}

extension InspectorPage {
    /// The sections with a key each, unique on the page: the title, and for a title that repeats "title#2", "title#3". Two sections
    /// may share a title (the Mesh node's own "Mesh" settings and its "Mesh" facts), and a `ForEach` keyed by title alone drops
    /// every one after the first.
    var identifiedSections: [(id: String, section: InspectorSectionRows)] {
        var seen: [String: Int] = [:]
        return sections.map { section in
            let count = (seen[section.title] ?? 0) + 1
            seen[section.title] = count
            return (count == 1 ? section.title : "\(section.title)#\(count)", section)
        }
    }
}
