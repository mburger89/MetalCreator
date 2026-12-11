import CreatorGraph

/// V14: the Texture node's inspector rows, which show only the active pattern's.
enum TextureInspector {
    static func sections(for node: Node) -> [InspectorSection] {
        var choice = TexturePatternChoice.knurl
        if case .integer(let stored)? = node.inputValues["pattern"], let known = TexturePatternChoice(rawValue: stored) { choice = known }
        var form = KnurlForm.diamond
        if case .integer(let stored)? = node.inputValues["knurl"], let known = KnurlForm(rawValue: stored) { form = known }
        let faces = node.inputValues[NodeSetting.textureFaces]?.facePicks?.count ?? 0
        return sections(faces: faces, choice: choice, form: form)
    }

    static func sections(faces: Int, choice: TexturePatternChoice, form: KnurlForm) -> [InspectorSection] {
        var controls: [InspectorControl] = [
            .note(TextureWording.facesStatus(faces)),
            .button(title: "Pick Faces in View…", action: .pickTextureFaces),
            .button(title: "Clear Faces", action: .clearTextureFaces),
            .segmented("pattern", options: TextureNode.patterns),
            .number("depth"),
        ]
        switch choice {
        case .knurl:
            controls += [.number("size"), .segmented("knurl", options: KnurlForm.options)]
            if form.usesAngle { controls.append(.slider("angle")) }
        case .hex:
            controls += [.number("size"), .segmented("style", options: WallStyle.options), .number("wall"), .slider("flank"),
                         .slider("rotation"),
            ]
        case .voronoi:
            controls += [.number("size"), .segmented("style", options: WallStyle.options), .number("wall"), .slider("flank"),
                         .integer("seed"),
            ]
        case .image:
            controls += [.image(NodeSetting.image), .number("size"), .slider("rotation"), .toggle("tile", label: "Tile"),
                         .number("offsetU"), .number("offsetV"),
            ]
        case .field:
            break
        }
        controls += [.number("margin"), .note(TextureWording.sizeLine(choice) + " " + TextureWording.help)]
        return [InspectorSection(title: "Texture", controls: controls)]
    }
}
