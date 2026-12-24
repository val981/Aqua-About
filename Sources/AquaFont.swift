import Cocoa

extension NSFont {
    /// Lucida Grande, la police de Snow Leopard, avec repli sur la police
    /// système si elle est indisponible.
    static func aqua(size: CGFloat, bold: Bool = false) -> NSFont {
        if let lucida = NSFont(name: bold ? "LucidaGrande-Bold" : "LucidaGrande", size: size) {
            return lucida
        }
        return bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
    }
}
