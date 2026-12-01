import UIKit

/// A 24-hour dial: midnight at the top, the fasting window as a bright arc from the start time,
/// the eating window as a faint one. The start handle is dragged around the ring in 5-minute steps.
final class ArcDayDialView: UIControl {
    private enum Metrics {
        static let ringWidth: CGFloat = 14
        static let handleDiameter: CGFloat = 30
        static let stepMinutes = 5
        static let accessibilityStepMinutes = 15
        static let dayMinutes = 24 * 60
    }

    /// Minutes since midnight of the start time.
    private(set) var startMinutes = 20 * 60
    private var fastingHours = 16

    private let trackLayer = CAShapeLayer()
    private let eatingLayer = CAShapeLayer()
    private let fastingLayer = CAShapeLayer()
    private let ticksLayer = CAShapeLayer()
    private let goalMarker = CAShapeLayer()
    private let handleLayer = CAShapeLayer()
    private let handleGlow = CAShapeLayer()
    private var hourLabels: [UILabel] = []

    private let startCaption = UILabel()
    private let startLabel = UILabel()
    private let goalLabel = UILabel()
    private let feedback = UISelectionFeedbackGenerator()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpLayers()
        setUpLabels()
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        accessibilityLabel = String(localized: "Start time")
        accessibilityHint = String(localized: "Swipe up or down to change the start time.")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(startMinutes: Int, fastingHours: Int, startText: String, goalText: String) {
        self.fastingHours = fastingHours
        // While the handle is being dragged the dial owns its value; the state only confirms it.
        if !isTracking {
            self.startMinutes = startMinutes
        }
        startLabel.text = startText
        goalLabel.text = goalText
        accessibilityValue = String(localized: "Starts at \(startText). Goal at \(goalText).")
        setNeedsLayout()
    }

    // MARK: - Layout

    private var ringCenter: CGPoint {
        CGPoint(x: bounds.midX, y: bounds.midY)
    }

    private var ringRadius: CGFloat {
        max(min(bounds.width, bounds.height) / 2 - Metrics.handleDiameter / 2 - 2, 0)
    }

    private func angle(forMinutes minutes: Int) -> CGFloat {
        CGFloat(minutes) / CGFloat(Metrics.dayMinutes) * 2 * .pi - .pi / 2
    }

    private func point(forMinutes minutes: Int, radius: CGFloat) -> CGPoint {
        let angle = angle(forMinutes: minutes)
        return CGPoint(x: ringCenter.x + cos(angle) * radius, y: ringCenter.y + sin(angle) * radius)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = ringRadius
        guard radius > 0 else { return }
        let goalMinutes = startMinutes + fastingHours * 60
        let start = angle(forMinutes: startMinutes)
        let goal = angle(forMinutes: goalMinutes)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let full = UIBezierPath(arcCenter: ringCenter, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true)
        trackLayer.path = full.cgPath
        eatingLayer.path = UIBezierPath(arcCenter: ringCenter, radius: radius, startAngle: goal, endAngle: start + 2 * .pi, clockwise: true).cgPath
        fastingLayer.path = UIBezierPath(arcCenter: ringCenter, radius: radius, startAngle: start, endAngle: goal, clockwise: true).cgPath

        let ticks = CGMutablePath()
        for hour in 0..<24 {
            let isMajor = hour.isMultiple(of: 6)
            let inner = radius - Metrics.ringWidth / 2 - (isMajor ? 10 : 6)
            let outer = radius - Metrics.ringWidth / 2 - 3
            ticks.move(to: point(forMinutes: hour * 60, radius: inner))
            ticks.addLine(to: point(forMinutes: hour * 60, radius: outer))
        }
        ticksLayer.path = ticks

        for (index, label) in hourLabels.enumerated() {
            label.sizeToFit()
            label.center = point(forMinutes: index * 6 * 60, radius: radius - Metrics.ringWidth / 2 - 24)
        }

        let goalPoint = point(forMinutes: goalMinutes, radius: radius)
        goalMarker.path = UIBezierPath(arcCenter: goalPoint, radius: 6, startAngle: 0, endAngle: 2 * .pi, clockwise: true).cgPath

        let handlePoint = point(forMinutes: startMinutes, radius: radius)
        let half = Metrics.handleDiameter / 2
        handleLayer.path = UIBezierPath(ovalIn: CGRect(x: handlePoint.x - half, y: handlePoint.y - half, width: half * 2, height: half * 2)).cgPath
        handleGlow.path = UIBezierPath(ovalIn: CGRect(x: handlePoint.x - half - 6, y: handlePoint.y - half - 6, width: half * 2 + 12, height: half * 2 + 12)).cgPath

        CATransaction.commit()
    }

    private func setUpLayers() {
        trackLayer.strokeColor = ArcColor.surfaceElevated.cgColor
        eatingLayer.strokeColor = ArcColor.accent.withAlphaComponent(0.22).cgColor
        fastingLayer.strokeColor = ArcColor.accent.cgColor
        for ring in [trackLayer, eatingLayer, fastingLayer] {
            ring.fillColor = nil
            ring.lineWidth = Metrics.ringWidth
            ring.lineCap = .round
        }
        trackLayer.lineCap = .butt
        // A soft glow under the fasting arc only, like light along the horizon.
        fastingLayer.shadowColor = ArcColor.accent.cgColor
        fastingLayer.shadowOpacity = 0.45
        fastingLayer.shadowRadius = 8
        fastingLayer.shadowOffset = .zero

        ticksLayer.strokeColor = ArcColor.textTertiary.cgColor
        ticksLayer.lineWidth = 1
        ticksLayer.lineCap = .round

        goalMarker.fillColor = ArcColor.background.cgColor
        goalMarker.strokeColor = ArcColor.accent.cgColor
        goalMarker.lineWidth = 2

        handleGlow.fillColor = ArcColor.accent.withAlphaComponent(0.18).cgColor
        handleLayer.fillColor = ArcColor.textPrimary.cgColor
        handleLayer.strokeColor = ArcColor.accent.cgColor
        handleLayer.lineWidth = 3

        [trackLayer, eatingLayer, fastingLayer, ticksLayer, goalMarker, handleGlow, handleLayer].forEach(layer.addSublayer)

        for hour in [0, 6, 12, 18] {
            let label = UILabel()
            label.text = String(format: "%02d", hour)
            label.font = ArcFont.digits(size: 11, weight: .medium, relativeTo: .caption2, maximumPointSize: 14)
            label.textColor = ArcColor.textTertiary
            label.isAccessibilityElement = false
            addSubview(label)
            hourLabels.append(label)
        }
    }

    private func setUpLabels() {
        startCaption.text = String(localized: "Start")
        startCaption.font = ArcFont.text(.footnote, weight: .medium, maximumPointSize: 20)
        startCaption.textColor = ArcColor.textSecondary
        startLabel.font = ArcFont.digits(size: 40, weight: .bold, relativeTo: .largeTitle, maximumPointSize: 52)
        startLabel.textColor = ArcColor.textPrimary
        startLabel.adjustsFontSizeToFitWidth = true
        startLabel.minimumScaleFactor = 0.6
        goalLabel.font = ArcFont.text(.footnote, weight: .semibold, maximumPointSize: 20)
        goalLabel.textColor = ArcColor.accent
        goalLabel.numberOfLines = 2

        let stack = UIStackView(arrangedSubviews: [startCaption, startLabel, goalLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 2
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        for label in [startCaption, startLabel, goalLabel] {
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
            label.isAccessibilityElement = false
        }
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, multiplier: 0.5)
        ])
    }

    // MARK: - Dragging

    // Like a slider: a drag that starts on the dial turns it instead of scrolling the page.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer is UIPanGestureRecognizer, gestureRecognizer.view !== self {
            return false
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let distance = hypot(touch.location(in: self).x - ringCenter.x, touch.location(in: self).y - ringCenter.y)
        // Only the ring itself responds, so taps in the middle don't jump the time.
        guard abs(distance - ringRadius) <= Metrics.handleDiameter else { return false }
        feedback.prepare()
        update(with: touch)
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        update(with: touch)
        return true
    }

    private func update(with touch: UITouch) {
        let location = touch.location(in: self)
        var angle = atan2(location.y - ringCenter.y, location.x - ringCenter.x) + .pi / 2
        if angle < 0 { angle += 2 * .pi }
        let raw = Double(angle / (2 * .pi)) * Double(Metrics.dayMinutes)
        let snapped = Int((raw / Double(Metrics.stepMinutes)).rounded()) * Metrics.stepMinutes % Metrics.dayMinutes
        setStart(snapped)
    }

    private func setStart(_ minutes: Int) {
        let wrapped = (minutes % Metrics.dayMinutes + Metrics.dayMinutes) % Metrics.dayMinutes
        guard wrapped != startMinutes else { return }
        startMinutes = wrapped
        feedback.selectionChanged()
        setNeedsLayout()
        sendActions(for: .valueChanged)
    }

    // MARK: - VoiceOver

    override func accessibilityIncrement() {
        setStart(startMinutes + Metrics.accessibilityStepMinutes)
    }

    override func accessibilityDecrement() {
        setStart(startMinutes - Metrics.accessibilityStepMinutes)
    }
}
