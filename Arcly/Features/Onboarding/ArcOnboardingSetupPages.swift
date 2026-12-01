import UIKit

// MARK: - Shared

/// Centered title and subtitle used by the setup steps.
private func makeSetupHeader(title: String, subtitle: String) -> UIStackView {
    let titleLabel = ArcOnboardingText.title(title)
    titleLabel.font = ArcFont.text(.title1, weight: .bold)
    let subtitleLabel = ArcOnboardingText.body(subtitle)
    for label in [titleLabel, subtitleLabel] {
        label.textAlignment = .center
    }
    let header = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
    header.axis = .vertical
    header.spacing = ArcSpacing.s
    return header
}

/// One calm horizon at the bottom of the setup steps; it gives way first when space runs out.
private func makeSetupHorizon() -> UIView {
    let horizon = ArcHorizonView()
    horizon.setProgress(0, isActive: false, animated: false)
    horizon.alpha = 0.7
    horizon.isAccessibilityElement = false
    let height = horizon.heightAnchor.constraint(equalToConstant: 72)
    height.priority = .defaultLow
    height.isActive = true
    horizon.heightAnchor.constraint(lessThanOrEqualToConstant: 72).isActive = true
    horizon.setContentCompressionResistancePriority(.init(1), for: .vertical)
    return horizon
}

private func makeFlexibleSpacer() -> UIView {
    let spacer = UIView()
    spacer.setContentHuggingPriority(.init(1), for: .vertical)
    spacer.setContentCompressionResistancePriority(.init(1), for: .vertical)
    return spacer
}

private func pin(_ stack: UIStackView, in view: UIView) {
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
        stack.topAnchor.constraint(equalTo: view.topAnchor, constant: ArcSpacing.l),
        stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: ArcSpacing.l),
        stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -ArcSpacing.l),
        stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -ArcSpacing.s)
    ])
}

/// A large value typed on an underline, like a form on paper.
final class ArcUnderlinedField: UIView {
    let textField = UITextField()
    private let unitLabel = UILabel()

    init(font: UIFont, placeholder: String, keyboard: UIKeyboardType, alignment: NSTextAlignment) {
        super.init(frame: .zero)
        textField.font = font
        textField.textColor = ArcColor.textPrimary
        textField.tintColor = ArcColor.accent
        textField.textAlignment = alignment
        textField.keyboardType = keyboard
        textField.adjustsFontForContentSizeCategory = true
        textField.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: ArcColor.textTertiary])
        if keyboard != .default {
            textField.inputAccessoryView = ArcKeyboardDoneBar(for: textField)
        }

        unitLabel.font = ArcFont.text(.title2, weight: .medium)
        unitLabel.textColor = ArcColor.textSecondary
        unitLabel.adjustsFontForContentSizeCategory = true
        unitLabel.isAccessibilityElement = false
        unitLabel.isHidden = true
        unitLabel.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [textField, unitLabel])
        row.spacing = ArcSpacing.s
        // An empty field has no baseline to share, so the unit sits on the bottom edge instead.
        row.alignment = .bottom
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: ArcSpacing.xs, trailing: 0)

        let underline = UIView()
        underline.backgroundColor = ArcColor.accent
        underline.heightAnchor.constraint(equalToConstant: 2).isActive = true

        let stack = UIStackView(arrangedSubviews: [row, underline])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.xs + 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setText(_ text: String) {
        guard textField.text != text else { return }
        textField.text = text
    }

    func setUnit(_ unit: String?) {
        unitLabel.text = unit
        unitLabel.isHidden = unit == nil
    }
}

// MARK: - Name

/// "What should we call you?": a name or nickname with its first letter as the avatar.
final class ArcOnboardingNameView: UIView {
    let nameField = ArcUnderlinedField(
        font: ArcFont.text(.title1, weight: .medium),
        placeholder: String(localized: "Name or nickname"),
        keyboard: .default,
        alignment: .left
    )
    private let avatarView = ArcAvatarView(diameter: 120)

    override init(frame: CGRect) {
        super.init(frame: frame)

        let field = nameField.textField
        field.autocapitalizationType = .words
        field.textContentType = .nickname
        field.returnKeyType = .done
        field.accessibilityLabel = String(localized: "Name or nickname")

        let caption = ArcOnboardingText.body(String(localized: "A nickname works too."))
        caption.font = ArcFont.text(.footnote)
        caption.textAlignment = .center

        let avatarRow = UIStackView(arrangedSubviews: [avatarView])
        avatarRow.axis = .vertical
        avatarRow.alignment = .center

        let stack = UIStackView(arrangedSubviews: [
            makeSetupHeader(title: String(localized: "What should we call you?"), subtitle: String(localized: "Add a little personal touch.")),
            avatarRow,
            nameField,
            caption,
            makeFlexibleSpacer(),
            makeSetupHorizon()
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.setCustomSpacing(ArcSpacing.s, after: nameField)
        pin(stack, in: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcOnboardingViewModel.State) {
        nameField.setText(state.name)
        avatarView.setInitial(state.initial)
    }
}

// MARK: - Goal

/// "What matters to you?": routine or weight, both described without promises.
final class ArcOnboardingGoalView: UIView {
    let goalRows: [ArcRhythmOptionRow]

    init(goals: [ArcProfileGoal]) {
        goalRows = goals.map { ArcRhythmOptionRow(title: $0.title, subtitle: $0.subtitle, symbolName: $0.symbolName) }
        super.init(frame: .zero)

        let list = UIStackView(arrangedSubviews: goalRows)
        list.axis = .vertical
        list.spacing = ArcSpacing.m - 4

        let stack = UIStackView(arrangedSubviews: [
            makeSetupHeader(title: String(localized: "What matters to you?"), subtitle: String(localized: "Choose your goal.")),
            list,
            makeFlexibleSpacer(),
            makeSetupHorizon()
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        pin(stack, in: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcOnboardingViewModel.State, goals: [ArcProfileGoal]) {
        for (row, goal) in zip(goalRows, goals) {
            row.isSelected = goal == state.goal
            row.accessibilityHint = row.isSelected ? String(localized: "Double-tap to clear your goal.") : nil
        }
    }
}

// MARK: - Weight

/// "Your starting point": the first measurement, an optional target and, folded away, height and age.
final class ArcOnboardingWeightView: UIView {
    let unitControl: UISegmentedControl
    let weightField = ArcUnderlinedField(
        font: ArcFont.digits(size: 48, weight: .bold, relativeTo: .largeTitle, maximumPointSize: 64),
        placeholder: String(localized: "e.g. 70"),
        keyboard: .decimalPad,
        alignment: .center
    )
    let targetRow = ArcFormFieldRow(title: String(localized: "Target weight"), placeholder: String(localized: "Optional"), keyboard: .decimalPad)
    let heightRow = ArcFormFieldRow(title: String(localized: "Height"), placeholder: String(localized: "Optional"), keyboard: .decimalPad)
    let ageRow = ArcFormFieldRow(title: String(localized: "Age"), placeholder: String(localized: "Optional"), keyboard: .numberPad)
    let bodyToggle = UIControl()

    private let weightErrorLabel = UILabel()
    private let bodyChevron = UIImageView(image: UIImage(systemName: "chevron.down"))
    private let bodyFields = UIStackView()

    init(unitTitles: [String]) {
        unitControl = UISegmentedControl(items: unitTitles)
        super.init(frame: .zero)

        unitControl.accessibilityLabel = String(localized: "Weight units")

        let currentLabel = ArcOnboardingText.body(String(localized: "Current weight"))
        currentLabel.textAlignment = .center
        currentLabel.isAccessibilityElement = false
        weightField.textField.accessibilityLabel = String(localized: "Current weight")

        weightErrorLabel.font = ArcFont.text(.footnote, weight: .medium)
        weightErrorLabel.textColor = ArcColor.error
        weightErrorLabel.textAlignment = .center
        weightErrorLabel.numberOfLines = 0
        weightErrorLabel.adjustsFontForContentSizeCategory = true
        weightErrorLabel.isHidden = true

        let weightBlock = UIStackView(arrangedSubviews: [currentLabel, weightField, weightErrorLabel])
        weightBlock.axis = .vertical
        weightBlock.alignment = .center
        weightBlock.spacing = ArcSpacing.xs
        weightField.widthAnchor.constraint(greaterThanOrEqualToConstant: 180).isActive = true

        let unitRow = UIStackView(arrangedSubviews: [unitControl])
        unitRow.axis = .vertical
        unitRow.alignment = .center

        let stack = UIStackView(arrangedSubviews: [
            makeSetupHeader(title: String(localized: "Your starting point"), subtitle: String(localized: "Add your weight to follow how it changes.")),
            unitRow,
            weightBlock,
            ArcCardView(content: targetRow, insets: .compactCard.withVertical(ArcSpacing.xs)),
            makeBodyCard(),
            makeFlexibleSpacer(),
            makeSetupHorizon()
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m + 4
        stack.setCustomSpacing(ArcSpacing.s + 2, after: stack.arrangedSubviews[3])
        pin(stack, in: self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcOnboardingViewModel.State, units: [ArcWeightUnit], animated: Bool) {
        unitControl.selectedSegmentIndex = units.firstIndex(of: state.weightUnit) ?? 0
        weightField.setText(state.weightText)
        weightField.setUnit(state.weightUnitSymbol)
        weightField.textField.accessibilityValue = state.weightText.isEmpty ? nil : "\(state.weightText) \(state.weightUnitSymbol)"
        weightErrorLabel.text = state.weightError
        weightErrorLabel.isHidden = state.weightError == nil
        weightField.textField.accessibilityHint = state.weightError

        targetRow.setText(state.targetText)
        targetRow.unit = state.weightUnitSymbol
        targetRow.errorMessage = state.targetError
        heightRow.setText(state.heightText)
        heightRow.unit = state.heightUnitSymbol
        heightRow.errorMessage = state.heightError
        ageRow.setText(state.ageText)
        ageRow.errorMessage = state.ageError

        bodyToggle.accessibilityValue = state.isBodyExpanded ? String(localized: "Expanded") : String(localized: "Collapsed")
        guard bodyFields.isHidden == state.isBodyExpanded else { return }
        let changes = {
            self.bodyFields.isHidden = !state.isBodyExpanded
            self.bodyChevron.transform = state.isBodyExpanded ? CGAffineTransform(rotationAngle: .pi) : .identity
            self.layoutIfNeeded()
        }
        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(springDuration: 0.3, bounce: 0, animations: changes)
        } else {
            changes()
        }
    }

    private func makeBodyCard() -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Height and age")
        titleLabel.font = ArcFont.text(.body)
        titleLabel.textColor = ArcColor.textPrimary
        let optionalLabel = UILabel()
        optionalLabel.text = String(localized: "Optional")
        optionalLabel.font = ArcFont.text(.footnote)
        optionalLabel.textColor = ArcColor.textSecondary
        for label in [titleLabel, optionalLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }
        let labels = UIStackView(arrangedSubviews: [titleLabel, optionalLabel])
        labels.axis = .vertical
        labels.spacing = 2

        bodyChevron.tintColor = ArcColor.textSecondary
        bodyChevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        bodyChevron.setContentHuggingPriority(.required, for: .horizontal)

        let header = UIStackView(arrangedSubviews: [labels, bodyChevron])
        header.alignment = .center
        header.spacing = ArcSpacing.m
        header.isUserInteractionEnabled = false
        header.translatesAutoresizingMaskIntoConstraints = false
        bodyToggle.addSubview(header)
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: bodyToggle.topAnchor, constant: ArcSpacing.s + 2),
            header.leadingAnchor.constraint(equalTo: bodyToggle.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: bodyToggle.trailingAnchor),
            header.bottomAnchor.constraint(equalTo: bodyToggle.bottomAnchor, constant: -(ArcSpacing.s + 2))
        ])
        bodyToggle.isAccessibilityElement = true
        bodyToggle.accessibilityLabel = String(localized: "Height and age, optional")
        bodyToggle.accessibilityTraits = .button

        bodyFields.addArrangedSubview(ArcSeparatorView())
        bodyFields.addArrangedSubview(heightRow)
        bodyFields.addArrangedSubview(ArcSeparatorView())
        bodyFields.addArrangedSubview(ageRow)
        bodyFields.axis = .vertical
        bodyFields.isHidden = true

        let stack = UIStackView(arrangedSubviews: [bodyToggle, bodyFields])
        stack.axis = .vertical
        return ArcCardView(content: stack, insets: .compactCard.withVertical(ArcSpacing.xs))
    }
}

// MARK: - Start time

/// "When do you usually start?": the planned start with the goal time it leads to.
final class ArcOnboardingStartTimeView: UIView {
    let picker = UIDatePicker()

    private let goalLabel = UILabel()
    private let summaryLabel = UILabel()
    private let horizonView = ArcHorizonView()
    private var goalCard: UIView?

    override init(frame: CGRect) {
        super.init(frame: frame)

        horizonView.heightAnchor.constraint(equalToConstant: 72).isActive = true
        horizonView.setProgress(0.5, isActive: true, animated: false)

        let header = UIStackView(arrangedSubviews: [
            ArcOnboardingText.title(String(localized: "When do you usually start?")),
            ArcOnboardingText.body(String(localized: "Pick the time your sessions usually begin, for example after dinner."))
        ])
        header.axis = .vertical
        header.spacing = ArcSpacing.s + 2

        picker.datePickerMode = .time
        picker.preferredDatePickerStyle = .wheels
        picker.minuteInterval = 5
        picker.accessibilityLabel = String(localized: "Start time")

        let goalCaption = UILabel()
        goalCaption.text = String(localized: "Goal reached at")
        goalCaption.font = ArcFont.text(.footnote, weight: .medium)
        goalCaption.textColor = ArcColor.textSecondary
        goalLabel.font = ArcFont.digits(size: 22, weight: .semibold, relativeTo: .title2)
        goalLabel.textColor = ArcColor.accent
        summaryLabel.font = ArcFont.text(.footnote)
        summaryLabel.textColor = ArcColor.textSecondary
        for label in [goalCaption, goalLabel, summaryLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        let goalStack = UIStackView(arrangedSubviews: [goalCaption, goalLabel, summaryLabel])
        goalStack.axis = .vertical
        goalStack.spacing = 2
        let goalCard = ArcCardView(content: goalStack, insets: .compactCard)
        goalCard.isAccessibilityElement = true
        goalCard.accessibilityLabel = goalCaption.text
        self.goalCard = goalCard

        let stack = UIStackView(arrangedSubviews: [horizonView, header, picker, goalCard])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.setCustomSpacing(ArcSpacing.m, after: horizonView)
        stack.setCustomSpacing(ArcSpacing.s, after: picker)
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

    func configure(with state: ArcOnboardingViewModel.State) {
        // Writing back the same value while the wheel is spinning would make it jump.
        if picker.date != state.startTime {
            picker.setDate(state.startTime, animated: false)
        }
        goalLabel.text = state.goalTimeText
        summaryLabel.text = state.startSummary
        goalCard?.accessibilityValue = [state.goalTimeText, state.startSummary].joined(separator: ", ")
    }
}
