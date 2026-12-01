import UIKit

final class ArcStatsView: UIView {
    let rangeControl: UISegmentedControl
    let logWeightButton = ArcButton(style: .outline)
    let allEntriesButton = ArcButton(style: .chip)
    let firstEntryButton = ArcButton(style: .secondary)
    let enableWeightButton = ArcButton(style: .outline)

    private let sessionsCard = ArcStatCardView()
    private let averageCard = ArcStatCardView()
    private let metricsRow = UIStackView()
    private let weightHeader = UIStackView()
    private let barChart = ArcBarChartView()
    private let chartCaptionLabel = UILabel()
    private lazy var weightCard = makeWeightCard()
    private lazy var weightOffCard = makeWeightOffCard()
    private let weightEntriesStack = UIStackView()
    private let weightEmptyStack = UIStackView()
    private let latestWeightLabel = UILabel()
    private let lastEntryLabel = UILabel()
    private let weightChangeLabel = UILabel()
    private let weightTargetLabel = UILabel()
    private let weightPeriodLabel = UILabel()
    private let weightNoteLabel = UILabel()
    private let weightChart = ArcLineChartView()
    private let bestStreakRow = ArcValueRow(title: String(localized: "Longest streak"), isInteractive: false)

    init(ranges: [ArcStatsViewModel.Range]) {
        rangeControl = UISegmentedControl(items: ranges.map(\.title))
        super.init(frame: .zero)
        backgroundColor = ArcColor.background
        setUpLayout()
        updateMetricsAxis()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: ArcStatsView, _: UITraitCollection) in
            view.updateMetricsAxis()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcStatsViewModel.State, ranges: [ArcStatsViewModel.Range], animated: Bool) {
        rangeControl.selectedSegmentIndex = ranges.firstIndex(of: state.range) ?? 0
        sessionsCard.configure(title: String(localized: "Sessions"), value: state.sessionsValue)
        averageCard.configure(
            title: String(localized: "Average"),
            value: state.averageValue,
            accessibilityValue: state.averageAccessibilityValue
        )

        barChart.configure(with: state.chart, animated: animated)
        barChart.accessibilityLabel = String(localized: "Fasting duration, last \(state.range.title)")
        barChart.accessibilityValue = state.chartAccessibilityValue
        chartCaptionLabel.text = state.chartCaption
        bestStreakRow.value = state.bestStreakValue

        configureWeight(state.weight)
    }

    // MARK: - Layout

    private func setUpLayout() {
        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Your progress")
        titleLabel.font = ArcFont.text(.largeTitle, weight: .bold)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.accessibilityTraits = .header

        rangeControl.accessibilityLabel = String(localized: "Period")

        metricsRow.addArrangedSubview(sessionsCard)
        metricsRow.addArrangedSubview(averageCard)
        metricsRow.distribution = .fillEqually
        metricsRow.spacing = ArcSpacing.s + 4

        let content = UIStackView(arrangedSubviews: [
            titleLabel,
            rangeControl,
            metricsRow,
            makeDurationCard(),
            weightCard,
            weightOffCard,
            ArcCardView(content: bestStreakRow, insets: .uniform(0))
        ])
        content.axis = .vertical
        content.spacing = ArcSpacing.m - 4
        content.setCustomSpacing(ArcSpacing.m, after: titleLabel)

        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        scrollView.addSubview(content)

        let guide = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            guide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            content.topAnchor.constraint(equalTo: guide.topAnchor, constant: ArcSpacing.s),
            content.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: ArcSpacing.m + 4),
            content.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -(ArcSpacing.m + 4)),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -ArcSpacing.l),
            rangeControl.heightAnchor.constraint(greaterThanOrEqualToConstant: 36)
        ])
    }

    private func makeDurationCard() -> UIView {
        barChart.heightAnchor.constraint(equalToConstant: 200).isActive = true

        chartCaptionLabel.font = ArcFont.text(.footnote)
        chartCaptionLabel.textColor = ArcColor.textSecondary
        chartCaptionLabel.numberOfLines = 0
        chartCaptionLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [
            ArcSectionHeaderLabel(text: String(localized: "Duration")),
            barChart,
            chartCaptionLabel
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m - 4
        return ArcCardView(content: stack)
    }

    private func makeWeightCard() -> UIView {
        allEntriesButton.text = String(localized: "All entries")
        logWeightButton.text = String(localized: "Log")
        logWeightButton.symbolName = "plus"
        for button in [allEntriesButton, logWeightButton] {
            button.setContentHuggingPriority(.required, for: .horizontal)
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        let title = ArcSectionHeaderLabel(text: String(localized: "Weight"))
        [title, allEntriesButton, logWeightButton].forEach(weightHeader.addArrangedSubview)
        weightHeader.spacing = ArcSpacing.s

        latestWeightLabel.font = ArcFont.digits(size: 32, weight: .bold, relativeTo: .title1)
        latestWeightLabel.textColor = ArcColor.textPrimary
        lastEntryLabel.font = ArcFont.text(.footnote)
        lastEntryLabel.textColor = ArcColor.textSecondary
        weightChangeLabel.font = ArcFont.text(.subheadline, weight: .medium)
        weightChangeLabel.textColor = ArcColor.textPrimary
        weightTargetLabel.font = ArcFont.text(.subheadline)
        weightTargetLabel.textColor = ArcColor.textSecondary
        weightPeriodLabel.font = ArcFont.text(.caption1, weight: .semibold)
        weightPeriodLabel.textColor = ArcColor.textSecondary
        weightNoteLabel.font = ArcFont.text(.footnote)
        weightNoteLabel.textColor = ArcColor.textSecondary
        for label in [latestWeightLabel, lastEntryLabel, weightChangeLabel, weightTargetLabel, weightPeriodLabel, weightNoteLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        weightChart.heightAnchor.constraint(equalToConstant: 132).isActive = true

        let summary = UIStackView(arrangedSubviews: [latestWeightLabel, lastEntryLabel, weightChangeLabel, weightTargetLabel])
        summary.axis = .vertical
        summary.spacing = ArcSpacing.xs
        summary.isAccessibilityElement = true
        summary.accessibilityLabel = String(localized: "Weight")

        weightEntriesStack.addArrangedSubview(summary)
        weightEntriesStack.addArrangedSubview(weightPeriodLabel)
        weightEntriesStack.addArrangedSubview(weightChart)
        weightEntriesStack.addArrangedSubview(weightNoteLabel)
        weightEntriesStack.axis = .vertical
        weightEntriesStack.spacing = ArcSpacing.s
        weightEntriesStack.setCustomSpacing(ArcSpacing.m, after: summary)

        let emptyLabel = UILabel()
        emptyLabel.text = String(localized: "Log your first weight to see how it changes over time.")
        emptyLabel.font = ArcFont.text(.subheadline)
        emptyLabel.textColor = ArcColor.textSecondary
        emptyLabel.numberOfLines = 0
        emptyLabel.adjustsFontForContentSizeCategory = true
        firstEntryButton.text = String(localized: "Log first weight")
        firstEntryButton.symbolName = "plus"
        weightEmptyStack.addArrangedSubview(emptyLabel)
        weightEmptyStack.addArrangedSubview(firstEntryButton)
        weightEmptyStack.axis = .vertical
        weightEmptyStack.spacing = ArcSpacing.m - 4

        let stack = UIStackView(arrangedSubviews: [weightHeader, weightEntriesStack, weightEmptyStack])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m - 4
        let card = ArcCardView(content: stack)
        card.isHidden = true
        return card
    }

    private func makeWeightOffCard() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "scalemass"))
        icon.tintColor = ArcColor.accent
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title3)
        icon.setContentHuggingPriority(.required, for: .horizontal)

        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Track weight")
        titleLabel.font = ArcFont.text(.headline, weight: .semibold)
        titleLabel.textColor = ArcColor.textPrimary
        let detailLabel = UILabel()
        detailLabel.text = String(localized: "Log measurements and see how they change. Optional.")
        detailLabel.font = ArcFont.text(.footnote)
        detailLabel.textColor = ArcColor.textSecondary
        for label in [titleLabel, detailLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        let labels = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        labels.axis = .vertical
        labels.spacing = 2

        enableWeightButton.text = String(localized: "Turn on")
        enableWeightButton.accessibilityLabel = String(localized: "Turn on weight tracking")
        enableWeightButton.setContentHuggingPriority(.required, for: .horizontal)
        enableWeightButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [icon, labels, enableWeightButton])
        row.alignment = .center
        row.spacing = ArcSpacing.m - 4
        let card = ArcCardView(content: row, insets: .compactCard)
        card.isHidden = true
        return card
    }

    private func configureWeight(_ weight: ArcStatsViewModel.Weight) {
        weightOffCard.isHidden = weight != .off
        weightCard.isHidden = weight == .off

        switch weight {
        case .off:
            return
        case .noEntries:
            weightEntriesStack.isHidden = true
            weightEmptyStack.isHidden = false
            allEntriesButton.isHidden = true
            logWeightButton.isHidden = true
        case .entries(let summary):
            weightEntriesStack.isHidden = false
            weightEmptyStack.isHidden = true
            allEntriesButton.isHidden = false
            logWeightButton.isHidden = false

            latestWeightLabel.text = summary.latest
            lastEntryLabel.text = summary.lastEntry
            weightChangeLabel.text = summary.change
            weightChangeLabel.isHidden = summary.change == nil
            weightTargetLabel.text = summary.target
            weightTargetLabel.isHidden = summary.target == nil
            weightEntriesStack.arrangedSubviews.first?.accessibilityValue = summary.accessibilityValue
            weightPeriodLabel.text = summary.periodTitle.uppercased()
            weightPeriodLabel.accessibilityLabel = summary.periodTitle
            weightChart.isHidden = summary.chart == nil
            if let chart = summary.chart {
                weightChart.configure(with: chart)
            }
            weightNoteLabel.text = summary.chartNote
            weightNoteLabel.isHidden = summary.chartNote == nil
        }
    }

    private func updateMetricsAxis() {
        let isLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        metricsRow.axis = isLarge ? .vertical : .horizontal
        weightHeader.axis = isLarge ? .vertical : .horizontal
        weightHeader.alignment = isLarge ? .leading : .center
    }
}
