import Combine
import UIKit

final class ArcProfileSummaryViewController: UIViewController {
    private let viewModel: ArcProfileSummaryViewModel
    private let contentView = ArcProfileSummaryView()
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: ArcProfileSummaryViewModel) {
        self.viewModel = viewModel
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
        title = String(localized: "Profile")

        let actions: [(UIControl, UIControl.Event, () -> Void)] = [
            (contentView.settingsButton, .primaryActionTriggered, { [weak self] in self?.viewModel.showSettings() }),
            (contentView.editButton, .primaryActionTriggered, { [weak self] in self?.viewModel.editProfile() }),
            (contentView.fillButton, .primaryActionTriggered, { [weak self] in self?.viewModel.editProfile() }),
            (contentView.goalRow, .touchUpInside, { [weak self] in self?.viewModel.editProfile() }),
            (contentView.logWeightRow, .touchUpInside, { [weak self] in self?.viewModel.logWeight() }),
            (contentView.historyRow, .touchUpInside, { [weak self] in self?.viewModel.showWeightEntries() }),
            (contentView.scheduleRow, .touchUpInside, { [weak self] in self?.viewModel.showSchedule() })
        ]
        for (control, event, action) in actions {
            control.addAction(UIAction { _ in action() }, for: event)
        }

        viewModel.$state
            .removeDuplicates()
            .sink { [weak self] state in self?.contentView.configure(with: state) }
            .store(in: &cancellables)
    }

    // The screen draws its own large title; pushed screens bring the bar back.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
}
