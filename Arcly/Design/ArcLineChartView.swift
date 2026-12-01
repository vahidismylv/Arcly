import UIKit

nonisolated struct ArcLineChartModel: Equatable {
    struct Point: Equatable {
        let date: Date
        let value: Double
    }

    /// Points in time order. Their horizontal position follows the real date, so uneven gaps stay uneven.
    let points: [Point]
    let dateRange: ClosedRange<Date>
    let valueRange: ClosedRange<Double>
    /// Drawn as a dashed line when it falls inside `valueRange`.
    let target: Double?
    let upperLabel: String
    let lowerLabel: String
    let startLabel: String
    let endLabel: String

    static let empty = ArcLineChartModel(
        points: [],
        dateRange: Date.distantPast...Date.distantPast,
        valueRange: 0...1,
        target: nil,
        upperLabel: "",
        lowerLabel: "",
        startLabel: "",
        endLabel: ""
    )
}

/// A line over a real time axis with its value scale on the trailing edge and the period's dates below.
final class ArcLineChartView: UIView {
    private let plotView = ArcLinePlotView()
    private let upperLabel = UILabel()
    private let lowerLabel = UILabel()
    private let startLabel = UILabel()
    private let endLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        for label in [upperLabel, lowerLabel, startLabel, endLabel] {
            label.font = ArcFont.text(.caption2, maximumPointSize: 18)
            label.textColor = ArcColor.textTertiary
            label.adjustsFontForContentSizeCategory = true
            label.translatesAutoresizingMaskIntoConstraints = false
            addSubview(label)
        }
        endLabel.textAlignment = .right
        plotView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(plotView)

        NSLayoutConstraint.activate([
            plotView.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.xs),
            plotView.leadingAnchor.constraint(equalTo: leadingAnchor),
            plotView.trailingAnchor.constraint(equalTo: upperLabel.leadingAnchor, constant: -ArcSpacing.s),
            plotView.bottomAnchor.constraint(equalTo: startLabel.topAnchor, constant: -ArcSpacing.xs),

            upperLabel.topAnchor.constraint(equalTo: plotView.topAnchor),
            upperLabel.trailingAnchor.constraint(equalTo: trailingAnchor),
            lowerLabel.bottomAnchor.constraint(equalTo: plotView.bottomAnchor),
            lowerLabel.trailingAnchor.constraint(equalTo: trailingAnchor),
            lowerLabel.leadingAnchor.constraint(equalTo: upperLabel.leadingAnchor),
            upperLabel.widthAnchor.constraint(greaterThanOrEqualTo: lowerLabel.widthAnchor),

            startLabel.leadingAnchor.constraint(equalTo: plotView.leadingAnchor),
            startLabel.bottomAnchor.constraint(equalTo: bottomAnchor),
            endLabel.trailingAnchor.constraint(equalTo: plotView.trailingAnchor),
            endLabel.bottomAnchor.constraint(equalTo: bottomAnchor),
            endLabel.leadingAnchor.constraint(greaterThanOrEqualTo: startLabel.trailingAnchor, constant: ArcSpacing.s)
        ])
        upperLabel.setContentHuggingPriority(.required, for: .horizontal)
        upperLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with model: ArcLineChartModel) {
        upperLabel.text = model.upperLabel
        lowerLabel.text = model.lowerLabel
        startLabel.text = model.startLabel
        endLabel.text = model.endLabel
        plotView.model = model
    }
}

private final class ArcLinePlotView: UIView {
    private enum Metrics {
        static let lineWidth: CGFloat = 2
        static let dotDiameter: CGFloat = 7
    }

    var model = ArcLineChartModel.empty {
        didSet { setNeedsLayout() }
    }

    private let gridLayer = CAShapeLayer()
    private let targetLayer = CAShapeLayer()
    private let areaLayer = CAGradientLayer()
    private let areaMask = CAShapeLayer()
    private let lineLayer = CAShapeLayer()
    private let dotsLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gridLayer.strokeColor = ArcColor.separator.cgColor
        gridLayer.lineWidth = ArcBorder.hairline
        gridLayer.fillColor = nil

        targetLayer.strokeColor = ArcColor.textSecondary.cgColor
        targetLayer.lineWidth = 1
        targetLayer.lineDashPattern = [4, 4]
        targetLayer.fillColor = nil

        areaLayer.colors = [ArcColor.accent.withAlphaComponent(0.18).cgColor, ArcColor.accent.withAlphaComponent(0).cgColor]
        areaLayer.startPoint = CGPoint(x: 0.5, y: 0)
        areaLayer.endPoint = CGPoint(x: 0.5, y: 1)
        areaLayer.mask = areaMask

        lineLayer.strokeColor = ArcColor.accent.cgColor
        lineLayer.fillColor = nil
        lineLayer.lineWidth = Metrics.lineWidth
        lineLayer.lineCap = .round
        lineLayer.lineJoin = .round

        dotsLayer.fillColor = ArcColor.accent.cgColor
        dotsLayer.strokeColor = ArcColor.surface.cgColor
        dotsLayer.lineWidth = 1.5

        [gridLayer, targetLayer, areaLayer, lineLayer, dotsLayer].forEach(layer.addSublayer)
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let inset = Metrics.dotDiameter / 2 + Metrics.lineWidth
        let plot = bounds.insetBy(dx: inset, dy: inset)
        let points = plot.width > 0 && plot.height > 0 ? model.points.map { position(of: $0, in: plot) } : []

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let grid = CGMutablePath()
        for y in [plot.minY, plot.maxY] {
            grid.move(to: CGPoint(x: bounds.minX, y: y))
            grid.addLine(to: CGPoint(x: bounds.maxX, y: y))
        }
        gridLayer.path = grid

        if let target = model.target, model.valueRange.contains(target), plot.height > 0 {
            let y = yPosition(of: target, in: plot)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: bounds.minX, y: y))
            path.addLine(to: CGPoint(x: bounds.maxX, y: y))
            targetLayer.path = path
        } else {
            targetLayer.path = nil
        }

        let line = CGMutablePath()
        let area = CGMutablePath()
        if let first = points.first, let last = points.last, points.count > 1 {
            line.move(to: first)
            points.dropFirst().forEach { line.addLine(to: $0) }
            area.move(to: CGPoint(x: first.x, y: plot.maxY))
            points.forEach { area.addLine(to: $0) }
            area.addLine(to: CGPoint(x: last.x, y: plot.maxY))
            area.closeSubpath()
        }
        lineLayer.path = line
        areaLayer.frame = bounds
        areaMask.frame = bounds
        areaMask.path = area

        let dots = CGMutablePath()
        let radius = Metrics.dotDiameter / 2
        for point in points {
            dots.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        }
        dotsLayer.path = dots

        CATransaction.commit()
    }

    private func position(of point: ArcLineChartModel.Point, in plot: CGRect) -> CGPoint {
        let start = model.dateRange.lowerBound.timeIntervalSinceReferenceDate
        let span = model.dateRange.upperBound.timeIntervalSinceReferenceDate - start
        let fraction = span > 0 ? (point.date.timeIntervalSinceReferenceDate - start) / span : 0.5
        let x = plot.minX + CGFloat(min(max(fraction, 0), 1)) * plot.width
        return CGPoint(x: x, y: yPosition(of: point.value, in: plot))
    }

    private func yPosition(of value: Double, in plot: CGRect) -> CGFloat {
        let span = model.valueRange.upperBound - model.valueRange.lowerBound
        let fraction = span > 0 ? (value - model.valueRange.lowerBound) / span : 0.5
        return plot.maxY - CGFloat(min(max(fraction, 0), 1)) * plot.height
    }
}
