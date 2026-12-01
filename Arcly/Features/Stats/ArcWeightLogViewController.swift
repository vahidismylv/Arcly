import Combine
import UIKit

final class ArcWeightLogViewController: UIViewController {
    private let viewModel: ArcWeightLogViewModel
    private let textField = UITextField()
    private let unitLabel = UILabel()
    private let errorLabel = UILabel()
    private let datePicker = UIDatePicker()
    private let deleteButton = UIButton(type: .system)
    private var cancellables = Set<AnyCancellable>()

    private lazy var saveButton = UIBarButtonItem(
        systemItem: .save,
        primaryAction: UIAction { [weak self] _ in self?.viewModel.save() }
    )

    init(viewModel: ArcWeightLogViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = viewModel.state.title
        view.backgroundColor = ArcColor.background
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .cancel,
            primaryAction: UIAction { [weak self] _ in self?.viewModel.cancel() }
        )
        navigationItem.rightBarButtonItem = saveButton
        setUpLayout()
        textField.text = viewModel.initialText

        textField.addAction(UIAction { [weak self] _ in
            self?.viewModel.setText(self?.textField.text ?? "")
        }, for: .editingChanged)
        datePicker.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            viewModel.setDate(datePicker.date)
        }, for: .valueChanged)
        deleteButton.addAction(UIAction { [weak self] _ in self?.confirmDelete() }, for: .primaryActionTriggered)

        viewModel.$state
            .removeDuplicates()
            .sink { [weak self] state in self?.render(state) }
            .store(in: &cancellables)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        textField.becomeFirstResponder()
    }

    private func render(_ state: ArcWeightLogViewModel.State) {
        unitLabel.text = state.unitSymbol
        textField.attributedPlaceholder = NSAttributedString(
            string: state.placeholder,
            attributes: [.foregroundColor: ArcColor.textTertiary]
        )
        textField.accessibilityValue = textField.text?.isEmpty == false ? "\(textField.text ?? "") \(state.unitSymbol)" : nil
        datePicker.maximumDate = state.maximumDate
        if datePicker.date != state.date {
            datePicker.date = state.date
        }
        errorLabel.text = state.errorMessage
        errorLabel.isHidden = state.errorMessage == nil
        deleteButton.isHidden = !state.canDelete
        saveButton.isEnabled = state.canSave
        // A half-typed entry shouldn't vanish on an accidental swipe down.
        isModalInPresentation = state.hasChanges
    }

    private func confirmDelete() {
        let alert = UIAlertController(
            title: String(localized: "Delete this entry?"),
            message: String(localized: "This can't be undone."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: String(localized: "Delete"), style: .destructive) { [weak self] _ in
            self?.viewModel.delete()
        })
        present(alert, animated: true)
    }

    // MARK: - Layout

    private func setUpLayout() {
        textField.font = ArcFont.digits(size: 48, weight: .bold, relativeTo: .largeTitle, maximumPointSize: 64)
        textField.textColor = ArcColor.textPrimary
        textField.tintColor = ArcColor.accent
        textField.textAlignment = .right
        textField.keyboardType = .decimalPad
        textField.adjustsFontForContentSizeCategory = true
        textField.accessibilityLabel = String(localized: "Weight")

        unitLabel.font = ArcFont.text(.title2, weight: .semibold)
        unitLabel.textColor = ArcColor.textSecondary
        unitLabel.adjustsFontForContentSizeCategory = true
        unitLabel.isAccessibilityElement = false
        unitLabel.setContentHuggingPriority(.required, for: .horizontal)

        errorLabel.font = ArcFont.text(.subheadline, weight: .medium)
        errorLabel.textColor = ArcColor.error
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.isHidden = true

        let valueRow = UIStackView(arrangedSubviews: [textField, unitLabel])
        valueRow.spacing = ArcSpacing.s
        valueRow.alignment = .firstBaseline

        let valueStack = UIStackView(arrangedSubviews: [valueRow, errorLabel])
        valueStack.axis = .vertical
        valueStack.alignment = .center
        valueStack.spacing = ArcSpacing.s

        let dateLabel = UILabel()
        dateLabel.text = String(localized: "Measured")
        dateLabel.font = ArcFont.text(.body)
        dateLabel.textColor = ArcColor.textPrimary
        dateLabel.numberOfLines = 0
        dateLabel.adjustsFontForContentSizeCategory = true

        datePicker.datePickerMode = .dateAndTime
        datePicker.preferredDatePickerStyle = .compact
        datePicker.tintColor = ArcColor.accent
        datePicker.accessibilityLabel = dateLabel.text
        datePicker.setContentHuggingPriority(.required, for: .horizontal)

        let dateRow = UIStackView(arrangedSubviews: [dateLabel, datePicker])
        dateRow.spacing = ArcSpacing.m
        dateRow.alignment = .center
        let dateCard = ArcCardView(content: dateRow, insets: .compactCard)

        var deleteConfiguration = UIButton.Configuration.plain()
        deleteConfiguration.attributedTitle = AttributedString(
            String(localized: "Delete Entry"),
            attributes: AttributeContainer([.font: ArcFont.text(.body, weight: .medium)])
        )
        deleteConfiguration.baseForegroundColor = ArcColor.error
        deleteButton.configuration = deleteConfiguration
        deleteButton.isHidden = true

        let stack = UIStackView(arrangedSubviews: [valueStack, dateCard, deleteButton])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.l
        stack.setCustomSpacing(ArcSpacing.m, after: dateCard)

        let scrollView = UIScrollView()
        scrollView.keyboardDismissMode = .interactive
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(stack)

        let guide = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            guide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: ArcSpacing.l),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: ArcSpacing.m),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -ArcSpacing.m),
            stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -ArcSpacing.l),
            textField.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            errorLabel.widthAnchor.constraint(equalTo: valueStack.widthAnchor)
        ])
    }
}
