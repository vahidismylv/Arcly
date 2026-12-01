import UIKit

// MARK: - Welcome

/// "Find your rhythm": a large horizon with the first words about the app.
final class ArcOnboardingWelcomeView: UIView {
    private let horizonView = ArcHorizonView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.init(1), for: .vertical)

        let text = UIStackView(arrangedSubviews: [
            ArcOnboardingText.eyebrow(String(localized: "Your rhythm")),
            ArcOnboardingText.title(String(localized: "Find your rhythm.")),
            ArcOnboardingText.body(String(localized: "Pick a schedule that suits you. Arcly keeps track of the time."))
        ])
        text.axis = .vertical
        text.spacing = ArcSpacing.s + 2
        text.setCustomSpacing(ArcSpacing.m - 4, after: text.arrangedSubviews[1])

        let stack = UIStackView(arrangedSubviews: [horizonView, spacer, text])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        let heroHeight = horizonView.heightAnchor.constraint(equalTo: horizonView.widthAnchor, multiplier: 0.72)
        heroHeight.priority = .defaultHigh

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.xl),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.l),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ArcSpacing.l),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -ArcSpacing.m),
            heroHeight,
            horizonView.heightAnchor.constraint(lessThanOrEqualToConstant: 300)
        ])

        horizonView.setProgress(0.72, isActive: true, animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Overview

/// "It all starts with one step": an example schedule and what the app helps with.
final class ArcOnboardingOverviewView: UIView {
    private let exampleTitleLabel = UILabel()
    private let exampleFastingLabel = UILabel()
    private let exampleEatingLabel = UILabel()
    private let exampleHorizon = ArcHorizonView()
    private lazy var exampleCard = makeExampleCard()

    override init(frame: CGRect) {
        super.init(frame: frame)

        let header = UIStackView(arrangedSubviews: [
            ArcOnboardingText.title(String(localized: "It all starts with one step.")),
            ArcOnboardingText.body(String(localized: "Choose a schedule and start your first session."))
        ])
        header.axis = .vertical
        header.spacing = ArcSpacing.s + 2

        let features = UIStackView(arrangedSubviews: [
            makeFeature(symbol: "timer", text: String(localized: "Session timer")),
            makeFeature(symbol: "bell", text: String(localized: "Helpful reminders")),
            makeFeature(symbol: "chart.bar", text: String(localized: "History and progress"))
        ])
        features.axis = .vertical
        features.spacing = ArcSpacing.m

        let spacer = UIView()
        spacer.setContentHuggingPriority(.init(1), for: .vertical)

        let stack = UIStackView(arrangedSubviews: [header, exampleCard, features, spacer])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.l),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.l),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ArcSpacing.l),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -ArcSpacing.m)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with example: ArcOnboardingViewModel.Example) {
        exampleTitleLabel.text = example.title
        exampleFastingLabel.text = example.fasting
        exampleEatingLabel.text = example.eating
        exampleHorizon.setProgress(example.fastingShare, isActive: true, animated: false)
        exampleCard.accessibilityLabel = String(localized: "Example schedule")
        exampleCard.accessibilityValue = [example.title, example.fasting, example.eating].joined(separator: ", ")
    }

    private func makeExampleCard() -> UIView {
        exampleTitleLabel.font = ArcFont.digits(size: 56, weight: .bold, relativeTo: .largeTitle, maximumPointSize: 76)
        exampleTitleLabel.textColor = ArcColor.textPrimary
        exampleFastingLabel.font = ArcFont.text(.body, weight: .medium)
        exampleFastingLabel.textColor = ArcColor.textPrimary
        exampleEatingLabel.font = ArcFont.text(.subheadline)
        exampleEatingLabel.textColor = ArcColor.textSecondary

        let caption = UILabel()
        caption.text = String(localized: "Example schedule")
        caption.font = ArcFont.text(.caption1)
        caption.textColor = ArcColor.textTertiary

        for label in [exampleTitleLabel, exampleFastingLabel, exampleEatingLabel, caption] {
            label.textAlignment = .center
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        exampleHorizon.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let stack = UIStackView(arrangedSubviews: [exampleHorizon, exampleTitleLabel, exampleFastingLabel, exampleEatingLabel, caption])
        stack.axis = .vertical
        stack.spacing = 2
        stack.setCustomSpacing(ArcSpacing.s, after: exampleEatingLabel)
        let card = ArcCardView(content: stack, insets: .uniform(ArcSpacing.l - 4))
        card.isAccessibilityElement = true
        return card
    }

    private func makeFeature(symbol: String, text: String) -> UIView {
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = ArcColor.accent
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title3)
        icon.contentMode = .center
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 28).isActive = true

        let label = UILabel()
        label.text = text
        label.font = ArcFont.text(.body)
        label.textColor = ArcColor.textPrimary
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true

        let row = UIStackView(arrangedSubviews: [icon, label])
        row.spacing = ArcSpacing.m
        row.alignment = .center
        row.isAccessibilityElement = true
        row.accessibilityLabel = text
        return row
    }
}

// MARK: - Rhythm

/// "Which rhythm suits you?": the real presets plus a custom length.
final class ArcOnboardingRhythmView: UIView {
    let optionRows: [ArcRhythmOptionRow]
    let customHoursStepper = UIStepper()

    private let customHoursLabel = UILabel()
    private lazy var customHoursCard = makeCustomHoursCard()
    private let horizonView = ArcHorizonView()

    init(options: [ArcOnboardingViewModel.OptionContent]) {
        optionRows = options.map { ArcRhythmOptionRow(title: $0.title, subtitle: $0.subtitle) }
        super.init(frame: .zero)

        horizonView.heightAnchor.constraint(equalToConstant: 72).isActive = true
        horizonView.setProgress(0.5, isActive: true, animated: false)

        let header = UIStackView(arrangedSubviews: [
            ArcOnboardingText.title(String(localized: "Which rhythm suits you?")),
            ArcOnboardingText.body(String(localized: "Pick a starting schedule. You can change it at any time."))
        ])
        header.axis = .vertical
        header.spacing = ArcSpacing.s + 2

        let list = UIStackView(arrangedSubviews: optionRows + [customHoursCard])
        list.axis = .vertical
        list.spacing = ArcSpacing.s + 2
        customHoursCard.isHidden = true

        let stack = UIStackView(arrangedSubviews: [horizonView, header, list])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.setCustomSpacing(ArcSpacing.m, after: horizonView)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.s),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.l),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ArcSpacing.l),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -ArcSpacing.m)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcOnboardingViewModel.State, options: [ArcOnboardingViewModel.OptionContent], animated: Bool) {
        for (row, content) in zip(optionRows, options) {
            row.isSelected = content.option == state.selectedOption
        }
        customHoursLabel.text = String(localized: "\(state.customHours) hours")
        customHoursStepper.value = Double(state.customHours)
        customHoursStepper.accessibilityValue = customHoursLabel.text

        let isVisible = state.selectedOption == .custom
        guard customHoursCard.isHidden == isVisible else { return }
        let changes = {
            self.customHoursCard.isHidden = !isVisible
            self.customHoursCard.alpha = isVisible ? 1 : 0
            self.layoutIfNeeded()
        }
        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(springDuration: 0.35, bounce: 0, animations: changes)
        } else {
            changes()
        }
    }

    private func makeCustomHoursCard() -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Fasting hours")
        titleLabel.font = ArcFont.text(.body)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true

        customHoursLabel.font = ArcFont.digits(size: 17, relativeTo: .body)
        customHoursLabel.textColor = ArcColor.accent
        customHoursLabel.adjustsFontForContentSizeCategory = true
        customHoursLabel.isAccessibilityElement = false

        customHoursStepper.accessibilityLabel = titleLabel.text
        customHoursStepper.setContentHuggingPriority(.required, for: .horizontal)

        let labels = UIStackView(arrangedSubviews: [titleLabel, customHoursLabel])
        labels.axis = .vertical
        labels.spacing = 2

        let row = UIStackView(arrangedSubviews: [labels, customHoursStepper])
        row.alignment = .center
        row.spacing = ArcSpacing.m
        return ArcCardView(content: row)
    }
}
