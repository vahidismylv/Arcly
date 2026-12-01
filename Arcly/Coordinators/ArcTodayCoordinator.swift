import UIKit

final class ArcTodayCoordinator {
    let navigationController = UINavigationController()

    private let store: ArcFastStore
    private let reminderScheduler: ArcReminderScheduler

    init(store: ArcFastStore, reminderScheduler: ArcReminderScheduler) {
        self.store = store
        self.reminderScheduler = reminderScheduler
        navigationController.tabBarItem = UITabBarItem(
            title: String(localized: "Today"),
            image: UIImage(systemName: "sun.horizon"),
            selectedImage: nil
        )
    }

    func start() {
        let viewModel = ArcTodayViewModel(store: store, reminderScheduler: reminderScheduler)
        viewModel.onShowSchedule = { [weak self] in self?.showSchedule() }
        viewModel.onEditActiveFast = { [weak self] id in self?.showStartEditor(forFastWithID: id) }
        navigationController.setViewControllers([ArcTodayViewController(viewModel: viewModel)], animated: false)
    }

    private func showSchedule() {
        let viewModel = ArcScheduleViewModel(store: store, reminderScheduler: reminderScheduler)
        viewModel.onSaved = { [weak self] in
            self?.navigationController.popViewController(animated: true)
        }
        let viewController = ArcScheduleViewController(viewModel: viewModel)
        viewController.hidesBottomBarWhenPushed = true
        navigationController.pushViewController(viewController, animated: true)
    }

    private func showStartEditor(forFastWithID id: ArcFast.ID) {
        guard let fast = store.fasts.first(where: { $0.id == id }) else { return }
        let viewModel = ArcFastEditViewModel(fast: fast, store: store)
        let editor = UINavigationController(rootViewController: ArcFastEditViewController(viewModel: viewModel))
        viewModel.onFinish = { [weak editor] in
            editor?.dismiss(animated: true)
        }
        if let sheet = editor.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        navigationController.present(editor, animated: true)
    }
}
