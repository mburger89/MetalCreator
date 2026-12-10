/// A piece of the 7d-2 texture library, emitted after 7d-1's knurl library only when a layer of the tree calls it, in this order.
/// Later patterns add `voronoi`, `image` and `field`.
enum TextureLibraryPiece: Int, CaseIterable {
    case frame, walls, hex, voronoi, image

    /// The piece's Metal text.
    var metal: String {
        switch self {
        case .frame: ImplicitShaderLibrary.textureFrame
        case .walls: ImplicitShaderLibrary.textureWalls
        case .hex: ImplicitShaderLibrary.textureHex
        case .voronoi: ImplicitShaderLibrary.textureVoronoi
        case .image: ImplicitShaderLibrary.textureImage
        }
    }

    /// The piece's HLSL text.
    var hlsl: String {
        switch self {
        case .frame: HLSLShaderLibrary.textureFrame
        case .walls: HLSLShaderLibrary.textureWalls
        case .hex: HLSLShaderLibrary.textureHex
        case .voronoi: HLSLShaderLibrary.textureVoronoi
        case .image: HLSLShaderLibrary.textureImage
        }
    }
}
