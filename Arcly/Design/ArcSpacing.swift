import CoreGraphics

enum ArcSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
}

enum ArcRadius {
    static let card: CGFloat = 16
    static let control: CGFloat = 12
}

enum ArcBorder {
    static let width: CGFloat = 1
    /// Card outlines stay light so the surfaces, not the lines, carry the structure.
    static let hairline: CGFloat = 0.5
}
