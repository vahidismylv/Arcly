import Combine
import PhotosUI
import UIKit

final class ArcProfileViewController: UIViewController {
    private let viewModel: ArcProfileViewModel
    private let contentView: ArcProfileView
    private var cancellables = Set<AnyCancellable>()

    private lazy var doneButton = UIBarButtonItem(
        title: String(localized: "Done"),
        primaryAction: UIAction { [weak self] _ in
            self?.view.endEditing(true)
            self?.viewModel.save()
        }
    )

    init(viewModel: ArcProfileViewModel) {
        self.viewModel = viewModel
        contentView = ArcProfileView(goals: viewModel.goals)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = contentView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "Personal details")
        doneButton.style = .done
        navigationItem.rightBarButtonItem = doneButton
        // Back asks first when there are unsaved edits instead of dropping them silently.
        navigationItem.backAction = UIAction { [weak self] _ in self?.leave() }
        bindControls()

        viewModel.$state
            .removeDuplicates()
            .sink { [weak self] state in
                guard let self else { return }
                contentView.configure(with: state, goals: viewModel.goals)
                doneButton.isEnabled = state.isValid
                updatePhotoMenu(hasPhoto: state.photo != nil)
                navigationController?.interactivePopGestureRecognizer?.isEnabled = !state.hasChanges
            }
            .store(in: &cancellables)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }

    // MARK: - Photo

    private func updatePhotoMenu(hasPhoto: Bool) {
        var actions: [UIMenuElement] = [
            UIAction(title: String(localized: "Choose from Library"), image: UIImage(systemName: "photo.on.rectangle")) { [weak self] _ in
                self?.presentPhotoPicker()
            }
        ]
        if hasPhoto {
            actions.append(UIAction(
                title: String(localized: "Remove Photo"),
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { [weak self] _ in
                self?.viewModel.setPhoto(nil)
            })
        }
        contentView.photoButton.menu = UIMenu(children: actions)
    }

    // The system picker shows only what the user picks, so no photo library permission is needed.
    private func presentPhotoPicker() {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func leave() {
        view.endEditing(true)
        guard viewModel.state.hasChanges else {
            viewModel.discard()
            return
        }
        let alert = UIAlertController(
            title: String(localized: "Save your changes?"),
            message: viewModel.state.isValid ? nil : String(localized: "Some fields need fixing before they can be saved."),
            preferredStyle: .actionSheet
        )
        if viewModel.state.isValid {
            alert.addAction(UIAlertAction(title: String(localized: "Save"), style: .default) { [weak self] _ in
                self?.viewModel.save()
            })
        }
        alert.addAction(UIAlertAction(title: String(localized: "Discard Changes"), style: .destructive) { [weak self] _ in
            self?.viewModel.discard()
        })
        alert.addAction(UIAlertAction(title: String(localized: "Keep Editing"), style: .cancel))
        alert.popoverPresentationController?.sourceItem = navigationItem.backBarButtonItem ?? doneButton
        present(alert, animated: true)
    }

    private func bindControls() {
        bind(contentView.nameRow) { $0.setName($1) }
        bind(contentView.heightRow) { $0.setHeightText($1) }
        bind(contentView.ageRow) { $0.setAgeText($1) }
        bind(contentView.targetRow) { $0.setTargetText($1) }

        contentView.nameRow.textField.autocapitalizationType = .words
        contentView.nameRow.textField.textContentType = .nickname
        contentView.nameRow.textField.returnKeyType = .done
        contentView.nameRow.textField.addAction(UIAction { [weak self] _ in
            self?.view.endEditing(true)
        }, for: .editingDidEndOnExit)

        for (row, goal) in zip(contentView.goalRows, viewModel.goals) {
            row.addAction(UIAction { [weak self] _ in self?.viewModel.toggleGoal(goal) }, for: .touchUpInside)
        }
    }

    private func bind(_ row: ArcFormFieldRow, update: @escaping (ArcProfileViewModel, String) -> Void) {
        let field = row.textField
        field.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            update(viewModel, field.text ?? "")
        }, for: [.editingChanged, .editingDidEnd])
    }
}

extension ArcProfileViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        let viewModel = viewModel
        // The provider calls back on a background queue, so the work hops to the main actor first.
        provider.loadObject(ofClass: UIImage.self) { @Sendable object, _ in
            guard let image = object as? UIImage else { return }
            Task { @MainActor in
                guard let data = ArcAvatarView.photoData(from: image) else { return }
                viewModel.setPhoto(data)
            }
        }
    }
}
