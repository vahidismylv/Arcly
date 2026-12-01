import UIKit

final class ArcProfileSummaryView: UIView {
    let settingsButton = ArcButton(style: .chip)
    let editButton = UIButton(type: .system)
    let fillButton = ArcButton(style: .secondary)
    let goalRow = ArcLinkRow(title: "", symbolName: "flag")
    let logWeightRow = ArcLinkRow(title: String(localized: "Log weight"), symbolName: "plus.circle", tint: ArcColor.accent, iconTint: ArcColor.accent)
    let historyRow = ArcLinkRow(title: String(localized: "Measurement history"), symbolName: "chart.bar")
    let scheduleRow = ArcLinkRow(title: String(localized: "My schedule"), symbolName: "calendar")

    private let avatarView = ArcAvatarView(diameter: 88)
    private let nameLabel = UILabel()
    private let taglineLabel = UILabel()
    private let emptyTextLabel = UILabel()
    private let factsStack = UIStackView()
    private lazy var factsCard = ArcCardView(content: factsStack, insets: .compactCard)
    private let weightValues = UIStackView()
    private let progressTrack = UIView()
    private let progressFill = UIView()
    private var progressWidth: NSLayoutConstraint?
    private let progressCaptionLabel = UILabel()
    private let progressSourceLabel = UILabel()
    private let progressBlock = UIStackView()
    private let weightEmptyLabel = UILabel()
    private lazy var weightCard = makeWeightCard()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = ArcColor.background
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcProfileSummaryViewModel.State) {
        avatarView.setInitial(state.initial)
        avatarView.setPhoto(state.photo)
        // A photo alone already makes the profile the user's own, so the empty invitation steps aside.
        let isEmpty = state.isEmpty && state.photo == nil
        nameLabel.text = isEmpty ? String(localized: "Your profile") : (state.name ?? String(localized: "No name yet"))
        taglineLabel.isHidden = isEmpty
        emptyTextLabel.isHidden = !isEmpty
        fillButton.isHidden = !isEmpty
        editButton.isHidden = isEmpty

        factsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var factViews: [UIView] = []
        for (index, fact) in state.facts.enumerated() {
            if index > 0 {
                factsStack.addArrangedSubview(makeDivider())
            }
            let view = makeFactView(fact)
            factsStack.addArrangedSubview(view)
            factViews.append(view)
        }
        // Columns share the width evenly whatever is shown, with hairlines between them.
        for view in factViews.dropFirst() {
            view.widthAnchor.constraint(equalTo: factViews[0].widthAnchor).isActive = true
        }
        factsCard.accessibilityValue = state.facts.map { "\($0.title) \($0.value)" }.joined(separator: ", ")

        goalRow.title = state.goal

        weightCard.isHidden = state.weight == nil
        historyRow.isHidden = state.weight == nil
        if let weight = state.weight {
            configureWeight(weight)
        }
    }

    // MARK: - Layout

    private func setUpLayout() {
        let titleLabel = UILabel()
        titleLabel.text = String(localized: "Profile")
        titleLabel.font = ArcFont.text(.largeTitle, weight: .bold)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.accessibilityTraits = .header

        settingsButton.symbolName = "gearshape"
        settingsButton.accessibilityLabel = String(localized: "Settings")
        settingsButton.setContentHuggingPriority(.required, for: .horizontal)
        let header = UIStackView(arrangedSubviews: [titleLabel, settingsButton])
        header.alignment = .center

        factsStack.distribution = .fill
        factsStack.alignment = .center
        factsStack.spacing = ArcSpacing.s
        factsCard.isAccessibilityElement = true
        factsCard.accessibilityLabel = String(localized: "Summary")

        goalRow.accessibilityHint = String(localized: "Opens your personal details.")

        let stack = UIStackView(arrangedSubviews: [
            header,
            makeIdentityBlock(),
            factsCard,
            ArcSectionHeaderLabel(text: String(localized: "My goal")),
            ArcCardView.grouped([goalRow]),
            weightCard,
            ArcCardView.grouped([historyRow, scheduleRow])
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m - 4
        stack.setCustomSpacing(ArcSpacing.l, after: stack.arrangedSubviews[1])
        stack.setCustomSpacing(ArcSpacing.l, after: factsCard)
        stack.setCustomSpacing(ArcSpacing.s, after: stack.arrangedSubviews[3])
        stack.setCustomSpacing(ArcSpacing.l, after: stack.arrangedSubviews[4])
        stack.setCustomSpacing(ArcSpacing.l, after: weightCard)

        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        scrollView.addSubview(stack)

        let guide = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            guide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: ArcSpacing.s),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: ArcSpacing.m + 4),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -(ArcSpacing.m + 4)),
            stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -ArcSpacing.l)
        ])
    }

    private func makeIdentityBlock() -> UIView {
        nameLabel.font = ArcFont.text(.title1, weight: .bold)
        nameLabel.textColor = ArcColor.textPrimary
        taglineLabel.text = String(localized: "In your own rhythm")
        taglineLabel.font = ArcFont.text(.subheadline)
        taglineLabel.textColor = ArcColor.textSecondary
        emptyTextLabel.text = String(localized: "Add a name and a goal if you like. Everything is optional and stays on this device.")
        emptyTextLabel.font = ArcFont.text(.subheadline)
        emptyTextLabel.textColor = ArcColor.textSecondary
        for label in [nameLabel, taglineLabel, emptyTextLabel] {
            label.numberOfLines = 0
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
        }
        nameLabel.accessibilityTraits = .header

        var editConfiguration = UIButton.Configuration.plain()
        editConfiguration.attributedTitle = AttributedString(
            String(localized: "Edit profile"),
            attributes: AttributeContainer([.font: ArcFont.text(.subheadline, weight: .semibold)])
        )
        editConfiguration.baseForegroundColor = ArcColor.accent
        editButton.configuration = editConfiguration

        fillButton.text = String(localized: "Fill in profile")

        let halo = ArcHaloArcView()
        let avatarStage = UIView()
        for view in [halo, avatarView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            avatarStage.addSubview(view)
        }
        NSLayoutConstraint.activate([
            avatarView.topAnchor.constraint(equalTo: avatarStage.topAnchor),
            avatarView.bottomAnchor.constraint(equalTo: avatarStage.bottomAnchor),
            avatarView.centerXAnchor.constraint(equalTo: avatarStage.centerXAnchor),
            halo.leadingAnchor.constraint(equalTo: avatarStage.leadingAnchor),
            halo.trailingAnchor.constraint(equalTo: avatarStage.trailingAnchor),
            halo.topAnchor.constraint(equalTo: avatarView.centerYAnchor, constant: -ArcSpacing.m),
            halo.heightAnchor.constraint(equalToConstant: 40)
        ])

        let stack = UIStackView(arrangedSubviews: [avatarStage, nameLabel, taglineLabel, emptyTextLabel, editButton, fillButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = ArcSpacing.xs
        stack.setCustomSpacing(ArcSpacing.m - 4, after: avatarStage)
        avatarStage.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(ArcSpacing.m - 4, after: emptyTextLabel)
        fillButton.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        return stack
    }

    private func makeWeightCard() -> UIView {
        weightValues.distribution = .fillEqually
        weightValues.spacing = ArcSpacing.s
        weightValues.isAccessibilityElement = true
        weightValues.accessibilityLabel = String(localized: "Weight")

        progressTrack.backgroundColor = ArcColor.surfaceElevated
        progressTrack.layer.cornerRadius = 3
        progressTrack.clipsToBounds = true
        progressFill.backgroundColor = ArcColor.accent
        progressFill.layer.cornerRadius = 3
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressTrack.addSubview(progressFill)
        NSLayoutConstraint.activate([
            progressTrack.heightAnchor.constraint(equalToConstant: 6),
            progressFill.topAnchor.constraint(equalTo: progressTrack.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressTrack.bottomAnchor),
            progressFill.leadingAnchor.constraint(equalTo: progressTrack.leadingAnchor)
        ])

        progressCaptionLabel.font = ArcFont.text(.footnote)
        progressCaptionLabel.textColor = ArcColor.textSecondary
        progressSourceLabel.text = String(localized: "Based on your entries")
        progressSourceLabel.font = ArcFont.text(.footnote)
        progressSourceLabel.textColor = ArcColor.textTertiary
        progressSourceLabel.textAlignment = .right
        weightEmptyLabel.text = String(localized: "No entries yet. Your first entry becomes your starting weight.")
        weightEmptyLabel.font = ArcFont.text(.subheadline)
        weightEmptyLabel.textColor = ArcColor.textSecondary
        for label in [progressCaptionLabel, progressSourceLabel, weightEmptyLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }
        let captions = UIStackView(arrangedSubviews: [progressCaptionLabel, progressSourceLabel])
        captions.spacing = ArcSpacing.s
        captions.isAccessibilityElement = false

        progressBlock.addArrangedSubview(progressTrack)
        progressBlock.addArrangedSubview(captions)
        progressBlock.axis = .vertical
        progressBlock.spacing = ArcSpacing.s
        progressBlock.isAccessibilityElement = false
        progressBlock.accessibilityElementsHidden = true

        let top = UIStackView(arrangedSubviews: [weightValues, weightEmptyLabel, progressBlock])
        top.axis = .vertical
        top.spacing = ArcSpacing.m - 4
        let topCard = UIView()
        top.translatesAutoresizingMaskIntoConstraints = false
        topCard.addSubview(top)
        NSLayoutConstraint.activate([
            top.topAnchor.constraint(equalTo: topCard.topAnchor, constant: ArcSpacing.m),
            top.leadingAnchor.constraint(equalTo: topCard.leadingAnchor, constant: ArcSpacing.m),
            top.trailingAnchor.constraint(equalTo: topCard.trailingAnchor, constant: -ArcSpacing.m),
            top.bottomAnchor.constraint(equalTo: topCard.bottomAnchor, constant: -ArcSpacing.m)
        ])
        let section = UIStackView(arrangedSubviews: [
            ArcSectionHeaderLabel(text: String(localized: "Weight")),
            ArcCardView.grouped([topCard, logWeightRow])
        ])
        section.axis = .vertical
        section.spacing = ArcSpacing.s
        section.isHidden = true
        return section
    }

    private func configureWeight(_ weight: ArcProfileSummaryViewModel.Weight) {
        weightValues.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let values: [(String, String?, Bool)] = [
            (String(localized: "Starting"), weight.initial, false),
            (String(localized: "Now"), weight.current, true),
            (String(localized: "Target"), weight.target, false)
        ]
        for (title, value, isAccent) in values {
            guard let value else { continue }
            weightValues.addArrangedSubview(makeFactView(.init(title: title, value: value), isAccent: isAccent))
        }
        weightValues.isHidden = weight.current == nil
        weightValues.accessibilityValue = weight.accessibilityValue
        weightEmptyLabel.isHidden = weight.current != nil

        progressBlock.isHidden = weight.progressCaption == nil
        progressTrack.isHidden = weight.progress == nil
        progressCaptionLabel.text = weight.progressCaption
        progressWidth?.isActive = false
        progressWidth = progressFill.widthAnchor.constraint(equalTo: progressTrack.widthAnchor, multiplier: max(weight.progress ?? 0, 0.001))
        progressWidth?.isActive = true
    }

    private func makeFactView(_ fact: ArcProfileSummaryViewModel.Fact, isAccent: Bool = false) -> UIView {
        let title = UILabel()
        title.text = fact.title
        title.font = ArcFont.text(.caption1)
        title.textColor = ArcColor.textSecondary
        let value = UILabel()
        value.text = fact.value
        value.font = ArcFont.digits(size: 22, weight: .semibold, relativeTo: .title2)
        value.textColor = isAccent ? ArcColor.accent : ArcColor.textPrimary
        value.adjustsFontSizeToFitWidth = true
        value.minimumScaleFactor = 0.7
        for label in [title, value] {
            label.textAlignment = .center
            label.adjustsFontForContentSizeCategory = true
        }
        title.numberOfLines = 0
        let stack = UIStackView(arrangedSubviews: [title, value])
        stack.axis = .vertical
        stack.spacing = 2
        stack.alignment = .center
        return stack
    }

    private func makeDivider() -> UIView {
        let divider = UIView()
        divider.backgroundColor = ArcColor.separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.widthAnchor.constraint(equalToConstant: ArcBorder.hairline).isActive = true
        divider.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return divider
    }
}
