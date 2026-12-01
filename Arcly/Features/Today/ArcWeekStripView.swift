import UIKit

/// The current week, one marker per day. Each status has its own shape as well as colour,
/// the legend spells them out, and VoiceOver reads the whole week as one sentence.
final class ArcWeekStripView: UIView {
    private let titleLabel = UILabel()
    private let streakLabel = UILabel()
    private let daysStack = UIStackView()
    private let legendStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        titleLabel.text = String(localized: "Your week")
        titleLabel.font = ArcFont.text(.subheadline, weight: .semibold)
        titleLabel.textColor = ArcColor.textPrimary

        streakLabel.font = ArcFont.text(.footnote, weight: .medium)
        streakLabel.textColor = ArcColor.accent
        streakLabel.textAlignment = .right

        for label in [titleLabel, streakLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        let header = UIStackView(arrangedSubviews: [titleLabel, streakLabel])
        header.alignment = .firstBaseline
        header.spacing = ArcSpacing.s

        daysStack.distribution = .fillEqually

        legendStack.spacing = ArcSpacing.m - 4
        legendStack.alignment = .center
        legendStack.addArrangedSubview(makeLegendItem(.completed, text: String(localized: "Goal reached")))
        legendStack.addArrangedSubview(makeLegendItem(.endedEarly, text: String(localized: "Ended early")))
        legendStack.addArrangedSubview(makeLegendItem(.active, text: String(localized: "In progress")))
        legendStack.addArrangedSubview(UIView())

        let stack = UIStackView(arrangedSubviews: [header, daysStack, legendStack])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m - 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        updateLegendAxis()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: ArcWeekStripView, _: UITraitCollection) in
            view.updateLegendAxis()
        }

        isAccessibilityElement = true
        accessibilityLabel = titleLabel.text
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with days: [ArcTodayViewModel.WeekDay], streakText: String?, accessibilityValue: String) {
        streakLabel.text = streakText
        streakLabel.isHidden = streakText == nil
        self.accessibilityValue = [streakText, accessibilityValue].compactMap { $0 }.joined(separator: ". ")

        daysStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for day in days {
            daysStack.addArrangedSubview(makeDayView(day))
        }
    }

    // MARK: - Views

    private func makeDayView(_ day: ArcTodayViewModel.WeekDay) -> UIView {
        let marker = Self.marker(for: day.status, isFuture: day.isFuture)

        // Today is marked by its label, so it reads the same whatever its status is.
        let label = UILabel()
        label.text = day.symbol
        label.font = ArcFont.text(.caption1, weight: day.isToday ? .bold : .medium, maximumPointSize: 20)
        label.textColor = day.isToday ? ArcColor.onAccent : (day.isFuture ? ArcColor.textTertiary : ArcColor.textSecondary)
        label.textAlignment = .center
        label.adjustsFontForContentSizeCategory = true

        let labelBackground = UIView()
        labelBackground.backgroundColor = day.isToday ? ArcColor.accent : .clear
        labelBackground.layer.cornerRadius = 9
        label.translatesAutoresizingMaskIntoConstraints = false
        labelBackground.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: labelBackground.topAnchor, constant: 1),
            label.bottomAnchor.constraint(equalTo: labelBackground.bottomAnchor, constant: -1),
            label.leadingAnchor.constraint(equalTo: labelBackground.leadingAnchor, constant: 7),
            label.trailingAnchor.constraint(equalTo: labelBackground.trailingAnchor, constant: -7)
        ])

        let column = UIStackView(arrangedSubviews: [marker, labelBackground])
        column.axis = .vertical
        column.alignment = .center
        column.spacing = ArcSpacing.xs + 2
        return column
    }

    private static func marker(for status: ArcDayStatus, isFuture: Bool, pointSize: CGFloat = 22) -> UIImageView {
        let (symbol, color): (String, UIColor) = switch status {
        case .completed: ("checkmark.circle.fill", ArcColor.accent)
        case .endedEarly: ("circle.fill", ArcColor.textTertiary)
        case .active: ("circle.circle", ArcColor.accent)
        case .none: ("circle", isFuture ? ArcColor.separator : ArcColor.textTertiary)
        }
        let view = UIImageView(image: UIImage(systemName: symbol))
        view.tintColor = color
        view.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.required, for: .vertical)
        view.setContentHuggingPriority(.required, for: .horizontal)
        return view
    }

    private func makeLegendItem(_ status: ArcDayStatus, text: String) -> UIView {
        let marker = Self.marker(for: status, isFuture: false, pointSize: 11)

        let label = UILabel()
        label.text = text
        label.font = ArcFont.text(.caption2)
        label.textColor = ArcColor.textSecondary
        label.adjustsFontForContentSizeCategory = true

        let item = UIStackView(arrangedSubviews: [marker, label])
        item.spacing = ArcSpacing.xs
        item.alignment = .center
        return item
    }

    private func updateLegendAxis() {
        legendStack.axis = traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .vertical : .horizontal
        legendStack.alignment = legendStack.axis == .vertical ? .leading : .center
    }
}
