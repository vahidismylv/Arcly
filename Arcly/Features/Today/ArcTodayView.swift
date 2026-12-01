import UIKit

final class ArcTodayView: UIView {
    let protocolChip = ArcButton(style: .outline)
    let chooseRhythmRow = ArcValueRow(title: String(localized: "Choose your rhythm"), isInteractive: true)
    let detailsView = ArcSessionDetailsView()
    let actionButton = ArcButton(style: .primary)

    private let dateLabel = UILabel()
    private let titleRow = UIStackView()
    private let eyebrowLabel = UILabel()
    private let timerLabel = UILabel()
    private let statusTitleLabel = UILabel()
    private let statusDetailLabel = UILabel()
    private let horizonView = ArcHorizonView()
    private let horizonCaptionLabel = UILabel()
    private lazy var detailsCard = ArcCardView(content: detailsView, insets: .compactCard)
    private lazy var firstLaunchCard = makeFirstLaunchCard()
    private let weekStrip = ArcWeekStripView()
    private let bottomFade = ArcFadeView()
    private var stackBottom: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = ArcColor.background
        setUpLayout()
        updateTitleAxis()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: ArcTodayView, _: UITraitCollection) in
            view.updateTitleAxis()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with state: ArcTodayViewModel.State, animated: Bool) {
        dateLabel.text = state.dateText
        protocolChip.text = state.protocolTitle
        protocolChip.accessibilityValue = state.protocolTitle
        chooseRhythmRow.value = state.protocolTitle

        eyebrowLabel.text = state.eyebrow
        eyebrowLabel.isHidden = state.eyebrow == nil
        timerLabel.attributedText = timerText(main: state.timerMain, seconds: state.timerSeconds, accented: state.isTimerAccented)
        timerLabel.accessibilityLabel = state.timerAccessibilityLabel
        statusTitleLabel.text = state.statusTitle
        statusTitleLabel.textColor = state.phase == .goalReached ? ArcColor.accent : ArcColor.textSecondary
        statusDetailLabel.text = state.statusDetail
        statusDetailLabel.isHidden = state.statusDetail.isEmpty

        let isRunning = state.phase == .fasting || state.phase == .goalReached
        horizonView.setProgress(state.horizonProgress, isActive: isRunning, animated: animated)
        horizonCaptionLabel.text = state.horizonCaption
        horizonCaptionLabel.isHidden = state.horizonCaption == nil

        detailsView.configure(with: state.details)
        detailsCard.isHidden = state.details.isEmpty
        firstLaunchCard.isHidden = state.phase != .firstLaunch
        weekStrip.configure(with: state.week, streakText: state.streakText, accessibilityValue: state.weekAccessibilityValue)

        updateActionButton(isFasting: state.isFasting, animated: animated)
    }

    // The last card must be able to scroll fully above the floating button.
    override func layoutSubviews() {
        super.layoutSubviews()
        let clearance = bounds.maxY - actionButton.frame.minY + ArcSpacing.s
        if stackBottom?.constant != -clearance {
            stackBottom?.constant = -clearance
        }
    }

    // MARK: - Layout

    private static func makeFlexibleSpacer() -> UIView {
        let spacer = UIView()
        spacer.isAccessibilityElement = false
        spacer.setContentHuggingPriority(.init(1), for: .vertical)
        spacer.setContentCompressionResistancePriority(.init(1), for: .vertical)
        return spacer
    }

    private func setUpLayout() {
        // On tall screens the leftover height is shared between these gaps instead of
        // collecting above the button; on short screens they shrink to nothing and the content scrolls.
        let spacers = (0..<3).map { _ in Self.makeFlexibleSpacer() }
        let titleBlock = makeTitleBlock()
        let timerBlock = makeTimerBlock()
        let horizonBlock = makeHorizonBlock()
        let stack = UIStackView(arrangedSubviews: [
            makeHeader(),
            titleBlock,
            spacers[0],
            timerBlock,
            horizonBlock,
            spacers[1],
            detailsCard,
            firstLaunchCard,
            spacers[2],
            ArcCardView(content: weekStrip, insets: .compactCard)
        ])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.s + 2
        stack.setCustomSpacing(ArcSpacing.m + 4, after: titleBlock)
        stack.setCustomSpacing(0, after: timerBlock)
        for spacer in spacers.dropFirst() {
            spacer.heightAnchor.constraint(equalTo: spacers[0].heightAnchor).isActive = true
        }

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        actionButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)
        scrollView.addSubview(stack)
        // The main action floats over the end of the scroll view so it stays reachable at any text
        // size; content slides under it and fades out instead of being cut off at a hard edge.
        bottomFade.translatesAutoresizingMaskIntoConstraints = false
        addSubview(bottomFade)
        addSubview(actionButton)

        let content = scrollView.contentLayoutGuide
        let horizonHeight = horizonView.heightAnchor.constraint(equalTo: horizonView.widthAnchor, multiplier: 0.34)
        horizonHeight.priority = .defaultHigh

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            bottomFade.topAnchor.constraint(equalTo: actionButton.topAnchor, constant: -ArcSpacing.l),
            bottomFade.leadingAnchor.constraint(equalTo: leadingAnchor),
            bottomFade.trailingAnchor.constraint(equalTo: trailingAnchor),
            bottomFade.bottomAnchor.constraint(equalTo: bottomAnchor),

            content.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            content.heightAnchor.constraint(greaterThanOrEqualTo: scrollView.frameLayoutGuide.heightAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: ArcSpacing.xs),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: ArcSpacing.m + 4),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -(ArcSpacing.m + 4)),

            actionButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.m + 4),
            actionButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -(ArcSpacing.m + 4)),
            actionButton.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -ArcSpacing.m),

            horizonHeight,
            horizonView.heightAnchor.constraint(lessThanOrEqualToConstant: 150)
        ])
        let stackBottom = stack.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        stackBottom.isActive = true
        self.stackBottom = stackBottom
    }

    private func makeHeader() -> UIView {
        let wordmark = UILabel()
        wordmark.text = "arcly"
        wordmark.font = ArcFont.text(.title2, weight: .bold, maximumPointSize: 30)
        wordmark.textColor = ArcColor.accent
        wordmark.adjustsFontForContentSizeCategory = true
        wordmark.accessibilityTraits = .header
        wordmark.accessibilityLabel = "Arcly"

        // Settings live in the Profile tab now, so the header is just the name.
        return wordmark
    }

    private func makeTitleBlock() -> UIView {
        dateLabel.font = ArcFont.text(.caption1, weight: .semibold)
        dateLabel.textColor = ArcColor.textSecondary

        let titleLabel = UILabel()
        titleLabel.text = String(localized: "In your own rhythm")
        titleLabel.font = ArcFont.text(.title1, weight: .bold)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.accessibilityTraits = .header

        for label in [dateLabel, titleLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        protocolChip.accessibilityLabel = String(localized: "Fasting protocol")
        protocolChip.accessibilityHint = String(localized: "Opens your schedule.")
        protocolChip.setContentHuggingPriority(.required, for: .horizontal)
        protocolChip.setContentCompressionResistancePriority(.required, for: .horizontal)

        titleRow.addArrangedSubview(titleLabel)
        titleRow.addArrangedSubview(protocolChip)
        titleRow.spacing = ArcSpacing.s

        let block = UIStackView(arrangedSubviews: [dateLabel, titleRow])
        block.axis = .vertical
        block.spacing = 2
        return block
    }

    private func makeTimerBlock() -> UIView {
        eyebrowLabel.font = ArcFont.text(.headline, weight: .semibold)
        eyebrowLabel.textColor = ArcColor.textPrimary

        timerLabel.textAlignment = .center
        timerLabel.adjustsFontForContentSizeCategory = true
        timerLabel.adjustsFontSizeToFitWidth = true
        timerLabel.minimumScaleFactor = 0.6
        timerLabel.accessibilityTraits = .updatesFrequently

        statusTitleLabel.font = ArcFont.text(.subheadline, weight: .medium)
        statusDetailLabel.font = ArcFont.text(.body)
        statusDetailLabel.textColor = ArcColor.textPrimary

        for label in [eyebrowLabel, statusTitleLabel, statusDetailLabel] {
            label.textAlignment = .center
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        let block = UIStackView(arrangedSubviews: [eyebrowLabel, timerLabel, statusTitleLabel, statusDetailLabel])
        block.axis = .vertical
        block.spacing = 0
        block.setCustomSpacing(ArcSpacing.xs, after: timerLabel)
        block.setCustomSpacing(ArcSpacing.xs, after: statusTitleLabel)
        return block
    }

    private func makeHorizonBlock() -> UIView {
        horizonCaptionLabel.font = ArcFont.text(.footnote)
        horizonCaptionLabel.textColor = ArcColor.textSecondary
        horizonCaptionLabel.textAlignment = .center
        horizonCaptionLabel.numberOfLines = 0
        horizonCaptionLabel.adjustsFontForContentSizeCategory = true

        let block = UIStackView(arrangedSubviews: [horizonView, horizonCaptionLabel])
        block.axis = .vertical
        block.spacing = 0
        return block
    }

    private func makeFirstLaunchCard() -> UIView {
        let message = UILabel()
        message.text = String(localized: "Pick the rhythm that suits you, then start your first session whenever you're ready.")
        message.font = ArcFont.text(.subheadline)
        message.textColor = ArcColor.textSecondary
        message.numberOfLines = 0
        message.adjustsFontForContentSizeCategory = true

        let messageContainer = UIView()
        message.translatesAutoresizingMaskIntoConstraints = false
        messageContainer.addSubview(message)
        NSLayoutConstraint.activate([
            message.topAnchor.constraint(equalTo: messageContainer.topAnchor, constant: ArcSpacing.m - 4),
            message.leadingAnchor.constraint(equalTo: messageContainer.leadingAnchor, constant: ArcSpacing.m),
            message.trailingAnchor.constraint(equalTo: messageContainer.trailingAnchor, constant: -ArcSpacing.m),
            message.bottomAnchor.constraint(equalTo: messageContainer.bottomAnchor)
        ])

        let stack = UIStackView(arrangedSubviews: [messageContainer, chooseRhythmRow])
        stack.axis = .vertical
        return ArcCardView(content: stack, insets: .uniform(0))
    }

    // Seconds are set smaller so hours and minutes read first; a planned time is shown in the accent.
    private func timerText(main: String, seconds: String, accented: Bool) -> NSAttributedString {
        let text = NSMutableAttributedString(string: main, attributes: [
            .font: ArcFont.digits(size: 64, weight: .bold, relativeTo: .largeTitle, maximumPointSize: 88),
            .foregroundColor: accented ? ArcColor.accent : ArcColor.textPrimary
        ])
        text.append(NSAttributedString(string: seconds, attributes: [
            .font: ArcFont.digits(size: 28, weight: .semibold, relativeTo: .title2, maximumPointSize: 40),
            .foregroundColor: ArcColor.textSecondary
        ]))
        return text
    }

    private func updateActionButton(isFasting: Bool, animated: Bool) {
        let title = isFasting ? String(localized: "End session") : String(localized: "Start session")
        guard actionButton.text != title else { return }

        let changes = { self.actionButton.text = title }
        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.transition(with: actionButton, duration: 0.25, options: .transitionCrossDissolve, animations: changes)
        } else {
            changes()
        }
    }

    private func updateTitleAxis() {
        let isAccessibilitySize = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        titleRow.axis = isAccessibilitySize ? .vertical : .horizontal
        titleRow.alignment = isAccessibilitySize ? .leading : .center
    }
}

/// The background colour fading in from clear, so scrolled content dissolves behind the button.
private final class ArcFadeView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = [ArcColor.background.withAlphaComponent(0).cgColor, ArcColor.background.cgColor]
        gradient.locations = [0, 0.45]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
