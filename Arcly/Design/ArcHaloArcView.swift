import UIKit

/// A thin warm arc that fades out at both ends, drawn behind an avatar like the horizon at dawn.
final class ArcHaloArcView: UIView {
    private let arcLayer = CAShapeLayer()
    private let fadeMask = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false

        arcLayer.fillColor = nil
        arcLayer.strokeColor = ArcColor.accent.cgColor
        arcLayer.lineWidth = 1.5
        arcLayer.lineCap = .round
        // A soft glow, kept small so the arc stays a line rather than a halo of light.
        arcLayer.shadowColor = ArcColor.accent.cgColor
        arcLayer.shadowOpacity = 0.6
        arcLayer.shadowRadius = 6
        arcLayer.shadowOffset = .zero
        layer.addSublayer(arcLayer)

        fadeMask.colors = [UIColor.clear.cgColor, UIColor.white.cgColor, UIColor.white.cgColor, UIColor.clear.cgColor]
        fadeMask.locations = [0, 0.3, 0.7, 1]
        fadeMask.startPoint = CGPoint(x: 0, y: 0.5)
        fadeMask.endPoint = CGPoint(x: 1, y: 0.5)
        layer.mask = fadeMask
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fadeMask.frame = bounds
        arcLayer.frame = bounds
        // A shallow slice of a large circle, peaking at the top centre of the view.
        let width = bounds.width
        let sagitta = bounds.height * 0.8
        guard width > 0, sagitta > 0 else { return }
        let radius = (width * width / 4 + sagitta * sagitta) / (2 * sagitta)
        let center = CGPoint(x: bounds.midX, y: bounds.minY + 2 + radius)
        let halfAngle = asin(min(width / 2 / radius, 1))
        arcLayer.path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: -.pi / 2 - halfAngle,
            endAngle: -.pi / 2 + halfAngle,
            clockwise: true
        ).cgPath
    }
}
