import UIKit

final class ArcProfileView: UIView {
    let nameRow = ArcFormFieldRow(title: String(localized: "Name"), placeholder: String(localized: "Name or nickname"), keyboard: .default)
    let heightRow = ArcFormFieldRow(title: String(localized: "Height"), placeholder: String(localized: "Not set"), keyboard: .decimalPad)
    let ageRow = ArcFormFieldRow(title: String(localized: "Age"), placeholder: String(localized: "Not set"), keyboard: .numberPad)
    let targetRow = ArcFormFieldRow(title: String(localized: "Target weight"), placeholder: String(localized: "Not set"), keyboard: .decimalPad)
    let goalRows: [ArcRhythmOptionRow]
    let scrollView = UIScrollView()

    private let targetSeparator = ArcSeparatorView()
    private let avatarView = ArcAvatarView(diameter: 88)
    /// Opens a menu to choose or remove the photo; the controller fills the menu.
    let photoButton = UIButton(type: .system)
    private let startingWeightLabel = UILabel()
    private lazy var targetCard = makeTargetCard()

    init(goals: [ArcProfileGoal]) {
        goalRows = goals.map { ArcRhythmOptionRow(title: $0.title, subtitle: $0.subtitle) }
        super.init(frame: .zero)
        backgroundColor = ArcColor.background
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcProfileViewModel.State, goals: [ArcProfileGoal]) {
        nameRow.setText(state.name)
        avatarView.setInitial(state.name.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() })
        avatarView.setPhoto(state.photo)
        var photoConfiguration = photoButton.configuration
        photoConfiguration?.attributedTitle = AttributedString(
            state.photo == nil ? String(localized: "Add photo") : String(localized: "Change photo"),
            attributes: AttributeContainer([.font: ArcFont.text(.subheadline, weight: .semibold)])
        )
        photoButton.configuration = photoConfiguration
        heightRow.setText(state.heightText)
        ageRow.setText(state.ageText)
        targetRow.setText(state.targetText)

        heightRow.unit = state.heightUnit
        targetRow.unit = state.weightUnit
        heightRow.errorMessage = state.heightError
        ageRow.errorMessage = state.ageError
        targetRow.errorMessage = state.targetError

        for (row, goal) in zip(goalRows, goals) {
            row.isSelected = goal == state.goal
            row.accessibilityHint = row.isSelected ? String(localized: "Double-tap to clear your goal.") : nil
        }

        targetCard.isHidden = !state.showsTarget
        startingWeightLabel.text = state.startingWeight
        startingWeightLabel.isHidden = state.startingWeight == nil
    }

    // MARK: - Layout

    private func setUpLayout() {
        let goalList = UIStackView(arrangedSubviews: goalRows)
        goalList.axis = .vertical
        goalList.spacing = ArcSpacing.s

        let aboutList = UIStackView(arrangedSubviews: [heightRow, ArcSeparatorView(), ageRow])
        aboutList.axis = .vertical

        var photoConfiguration = UIButton.Configuration.plain()
        photoConfiguration.baseForegroundColor = ArcColor.accent
        photoButton.configuration = photoConfiguration
        photoButton.showsMenuAsPrimaryAction = true

        let avatarRow = UIStackView(arrangedSubviews: [avatarView, photoButton])
        avatarRow.axis = .vertical
        avatarRow.alignment = .center
        avatarRow.spacing = ArcSpacing.xs

        let stack = UIStackView(arrangedSubviews: [
            avatarRow,
            ArcCardView(content: nameRow, insets: .compactCard.withVertical(ArcSpacing.xs)),
            ArcSectionHeaderLabel(text: String(localized: "Your goal")),
            goalList,
            ArcSectionHeaderLabel(text: String(localized: "About you")),
            ArcCardView(content: aboutList, insets: .compactCard.withVertical(ArcSpacing.xs)),
            makeCaption(String(localized: "All fields are optional. You can change them later. Arcly doesn't work out schedules, calories or medical advice from them.")),
            targetCard
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.s + 2
        stack.setCustomSpacing(ArcSpacing.m, after: avatarRow)
        stack.setCustomSpacing(ArcSpacing.l, after: stack.arrangedSubviews[1])
        stack.setCustomSpacing(ArcSpacing.l, after: goalList)
        stack.setCustomSpacing(ArcSpacing.l, after: stack.arrangedSubviews[6])

        scrollView.keyboardDismissMode = .interactive
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        scrollView.addSubview(stack)

        let content = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),

            content.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: ArcSpacing.m),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: ArcSpacing.m),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -ArcSpacing.m),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -ArcSpacing.l)
        ])
    }

    private func makeTargetCard() -> UIView {
        startingWeightLabel.font = ArcFont.text(.footnote)
        startingWeightLabel.textColor = ArcColor.textSecondary
        startingWeightLabel.numberOfLines = 0
        startingWeightLabel.adjustsFontForContentSizeCategory = true

        let caption = makeCaption(String(localized: "Your current weight changes through your entries. Your starting weight is your first entry."))

        let stack = UIStackView(arrangedSubviews: [
            ArcSectionHeaderLabel(text: String(localized: "Weight")),
            ArcCardView(content: targetRow, insets: .compactCard.withVertical(ArcSpacing.xs)),
            caption,
            startingWeightLabel
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.s + 2
        stack.setCustomSpacing(ArcSpacing.xs, after: caption)
        return stack
    }

    private func makeCaption(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = ArcFont.text(.footnote)
        label.textColor = ArcColor.textSecondary
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        return label
    }
}

extension NSDirectionalEdgeInsets {
    func withVertical(_ inset: CGFloat) -> NSDirectionalEdgeInsets {
        NSDirectionalEdgeInsets(top: inset, leading: leading, bottom: inset, trailing: trailing)
    }
}
