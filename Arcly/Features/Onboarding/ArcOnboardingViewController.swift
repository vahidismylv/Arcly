import Combine
import UIKit

final class ArcOnboardingViewController: UIViewController {
    private typealias Step = ArcOnboardingViewModel.Step

    private let viewModel: ArcOnboardingViewModel
    private var cancellables = Set<AnyCancellable>()

    // Steps change only through the buttons, because the path depends on the answers.
    private let pageViewController = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
    private let overviewView = ArcOnboardingOverviewView()
    private let nameView = ArcOnboardingNameView()
    private let goalView: ArcOnboardingGoalView
    private let weightView: ArcOnboardingWeightView
    private let rhythmView: ArcOnboardingRhythmView
    private let startTimeView = ArcOnboardingStartTimeView()
    private lazy var pages: [Step: ArcOnboardingPageController] = [
        .welcome: ArcOnboardingPageController(step: .welcome, content: ArcOnboardingWelcomeView()),
        .overview: ArcOnboardingPageController(step: .overview, content: overviewView),
        .name: ArcOnboardingPageController(step: .name, content: nameView),
        .goal: ArcOnboardingPageController(step: .goal, content: goalView),
        .weight: ArcOnboardingPageController(step: .weight, content: weightView),
        .rhythm: ArcOnboardingPageController(step: .rhythm, content: rhythmView),
        .startTime: ArcOnboardingPageController(step: .startTime, content: startTimeView)
    ]

    private let backButton = UIButton(type: .system)
    private let laterButton = UIButton(type: .system)
    private let wordmarkLabel = UILabel()
    private let stepIndicator = UIPageControl()
    private let footnoteIcon = UIImageView()
    private let footnoteLabel = UILabel()
    private let footnoteRow = UIStackView()
    private let primaryButton = ArcButton(style: .primary)
    private let secondaryButton = UIButton(type: .system)
    private var displayedStep: Step?

    init(viewModel: ArcOnboardingViewModel) {
        self.viewModel = viewModel
        goalView = ArcOnboardingGoalView(goals: viewModel.goals)
        weightView = ArcOnboardingWeightView(unitTitles: viewModel.weightUnits.map { ArcWeightFormatter.symbol(for: $0) })
        rhythmView = ArcOnboardingRhythmView(options: viewModel.options)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ArcColor.background
        setUpLayout()
        bindNavigation()
        bindFields()
        viewModel.$state
            .removeDuplicates()
            .sink { [weak self] state in self?.render(state) }
            .store(in: &cancellables)
    }

    // MARK: - Layout

    private func setUpLayout() {
        configurePlain(backButton, symbol: "chevron.left", color: ArcColor.textPrimary)
        backButton.accessibilityLabel = String(localized: "Back")
        configurePlain(laterButton, symbol: nil, color: ArcColor.textSecondary)

        wordmarkLabel.text = "arcly"
        wordmarkLabel.font = ArcFont.text(.title3, weight: .semibold, maximumPointSize: 28)
        wordmarkLabel.textColor = ArcColor.accent
        wordmarkLabel.adjustsFontForContentSizeCategory = true
        wordmarkLabel.isAccessibilityElement = false

        stepIndicator.currentPageIndicatorTintColor = ArcColor.accent
        stepIndicator.pageIndicatorTintColor = ArcColor.textTertiary
        stepIndicator.isUserInteractionEnabled = false

        let topBar = UIView()
        for subview in [backButton, wordmarkLabel, laterButton, stepIndicator] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            topBar.addSubview(subview)
        }

        pageViewController.setViewControllers([pages[.welcome]].compactMap { $0 }, direction: .forward, animated: false)
        addChild(pageViewController)

        footnoteIcon.tintColor = ArcColor.textSecondary
        footnoteIcon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote)
        footnoteIcon.setContentHuggingPriority(.required, for: .horizontal)
        footnoteLabel.font = ArcFont.text(.footnote)
        footnoteLabel.textColor = ArcColor.textSecondary
        footnoteLabel.textAlignment = .center
        footnoteLabel.numberOfLines = 0
        footnoteLabel.adjustsFontForContentSizeCategory = true
        footnoteRow.addArrangedSubview(footnoteIcon)
        footnoteRow.addArrangedSubview(footnoteLabel)
        footnoteRow.spacing = ArcSpacing.xs + 2
        footnoteRow.alignment = .firstBaseline
        let footnoteWrapper = UIStackView(arrangedSubviews: [footnoteRow])
        footnoteWrapper.axis = .vertical
        footnoteWrapper.alignment = .center

        configurePlain(secondaryButton, symbol: nil, color: ArcColor.textPrimary)

        let bottom = UIStackView(arrangedSubviews: [primaryButton, secondaryButton, footnoteWrapper])
        bottom.axis = .vertical
        bottom.spacing = ArcSpacing.s

        for subview: UIView in [topBar, pageViewController.view, bottom].compactMap({ $0 }) {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        pageViewController.didMove(toParent: self)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: ArcSpacing.s),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -ArcSpacing.s),

            backButton.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            backButton.centerYAnchor.constraint(equalTo: wordmarkLabel.centerYAnchor),
            laterButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor),
            laterButton.centerYAnchor.constraint(equalTo: wordmarkLabel.centerYAnchor),
            wordmarkLabel.topAnchor.constraint(equalTo: topBar.topAnchor, constant: ArcSpacing.s),
            wordmarkLabel.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            wordmarkLabel.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: ArcSpacing.s),
            wordmarkLabel.trailingAnchor.constraint(lessThanOrEqualTo: laterButton.leadingAnchor, constant: -ArcSpacing.s),
            backButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            backButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            laterButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            stepIndicator.topAnchor.constraint(equalTo: wordmarkLabel.bottomAnchor),
            stepIndicator.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            stepIndicator.bottomAnchor.constraint(equalTo: topBar.bottomAnchor),

            pageViewController.view.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            pageViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pageViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pageViewController.view.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -ArcSpacing.s),

            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: ArcSpacing.l),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -ArcSpacing.l),
            // Follows the keyboard so Continue stays reachable while typing.
            bottom.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -ArcSpacing.s)
        ])
    }

    private func configurePlain(_ button: UIButton, symbol: String?, color: UIColor) {
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = color
        if let symbol {
            configuration.image = UIImage(systemName: symbol)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .headline)
        }
        button.configuration = configuration
    }

    // MARK: - Binding

    private func bindNavigation() {
        backButton.addAction(UIAction { [weak self] _ in self?.viewModel.back() }, for: .primaryActionTriggered)
        laterButton.addAction(UIAction { [weak self] _ in self?.viewModel.later() }, for: .primaryActionTriggered)
        primaryButton.addAction(UIAction { [weak self] _ in
            self?.view.endEditing(true)
            self?.viewModel.primaryAction()
        }, for: .primaryActionTriggered)
        secondaryButton.addAction(UIAction { [weak self] _ in self?.viewModel.secondaryAction() }, for: .primaryActionTriggered)
    }

    private func bindFields() {
        bindText(nameView.nameField.textField) { $0.setName($1) }
        nameView.nameField.textField.addAction(UIAction { [weak self] _ in
            self?.viewModel.primaryAction()
        }, for: .editingDidEndOnExit)

        for (row, goal) in zip(goalView.goalRows, viewModel.goals) {
            row.addAction(UIAction { [weak self] _ in self?.viewModel.toggleGoal(goal) }, for: .touchUpInside)
        }

        let unitControl = weightView.unitControl
        unitControl.addAction(UIAction { [weak self] _ in
            guard let self, viewModel.weightUnits.indices.contains(unitControl.selectedSegmentIndex) else { return }
            viewModel.selectWeightUnit(viewModel.weightUnits[unitControl.selectedSegmentIndex])
        }, for: .valueChanged)
        bindText(weightView.weightField.textField) { $0.setWeightText($1) }
        bindText(weightView.targetRow.textField) { $0.setTargetText($1) }
        bindText(weightView.heightRow.textField) { $0.setHeightText($1) }
        bindText(weightView.ageRow.textField) { $0.setAgeText($1) }
        weightView.bodyToggle.addAction(UIAction { [weak self] _ in self?.viewModel.toggleBodyDetails() }, for: .touchUpInside)

        for (row, content) in zip(rhythmView.optionRows, viewModel.options) {
            row.addAction(UIAction { [weak self] _ in self?.viewModel.select(content.option) }, for: .touchUpInside)
        }
        let stepper = rhythmView.customHoursStepper
        stepper.minimumValue = Double(viewModel.customHoursRange.lowerBound)
        stepper.maximumValue = Double(viewModel.customHoursRange.upperBound)
        stepper.addAction(UIAction { [weak self] _ in self?.viewModel.setCustomHours(Int(stepper.value)) }, for: .valueChanged)

        let dial = startTimeView.dial
        dial.addAction(UIAction { [weak self] _ in self?.viewModel.setStartMinutes(dial.startMinutes) }, for: .valueChanged)
    }

    private func bindText(_ field: UITextField, update: @escaping (ArcOnboardingViewModel, String) -> Void) {
        field.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            update(viewModel, field.text ?? "")
        }, for: [.editingChanged, .editingDidEnd])
    }

    private func render(_ state: ArcOnboardingViewModel.State) {
        let animated = view.window != nil
        showPage(for: state.step, animated: animated)

        backButton.isHidden = !state.canGoBack
        laterButton.isHidden = state.laterTitle == nil
        var later = laterButton.configuration
        later?.attributedTitle = state.laterTitle.map {
            AttributedString($0, attributes: AttributeContainer([.font: ArcFont.text(.body, weight: .medium)]))
        }
        laterButton.configuration = later
        laterButton.accessibilityHint = state.laterTitle == nil ? nil : String(localized: "Skips this step. You can fill it in later in your profile.")

        stepIndicator.numberOfPages = state.setupCount
        stepIndicator.currentPage = state.setupIndex ?? 0
        stepIndicator.accessibilityValue = state.setupIndex.map {
            String(localized: "Step \($0 + 1) of \(state.setupCount)")
        }
        // Set last: changing the page count can make the control show itself again.
        stepIndicator.isHidden = state.setupIndex == nil

        primaryButton.text = state.primaryTitle
        primaryButton.isEnabled = state.canContinue
        primaryButton.alpha = state.canContinue ? 1 : 0.5

        var secondary = secondaryButton.configuration
        secondary?.attributedTitle = state.secondaryTitle.map {
            AttributedString($0, attributes: AttributeContainer([.font: ArcFont.text(.subheadline, weight: .medium)]))
        }
        secondaryButton.configuration = secondary
        secondaryButton.isHidden = state.secondaryTitle == nil

        footnoteLabel.text = state.footnote
        footnoteRow.isHidden = state.footnote == nil
        footnoteIcon.image = state.footnoteSymbol.flatMap { UIImage(systemName: $0) }
        footnoteIcon.isHidden = state.footnoteSymbol == nil

        overviewView.configure(with: state.example)
        nameView.configure(with: state)
        goalView.configure(with: state, goals: viewModel.goals)
        weightView.configure(with: state, units: viewModel.weightUnits, animated: animated)
        rhythmView.configure(with: state, options: viewModel.options, animated: animated)
        startTimeView.configure(with: state)
    }

    private func showPage(for step: Step, animated: Bool) {
        guard step != displayedStep, let page = pages[step] else { return }
        let direction: UIPageViewController.NavigationDirection = step.rawValue >= (displayedStep?.rawValue ?? 0) ? .forward : .reverse
        let isFirstPage = displayedStep == nil
        displayedStep = step
        view.endEditing(true)
        pageViewController.setViewControllers(
            [page],
            direction: direction,
            animated: animated && !isFirstPage && !UIAccessibility.isReduceMotionEnabled
        )
        UIAccessibility.post(notification: .screenChanged, argument: page.view)
    }
}
