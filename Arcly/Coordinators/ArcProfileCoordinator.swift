import UIKit

final class ArcProfileCoordinator {
    let navigationController = UINavigationController()

    private let store: ArcFastStore
    private let reminderScheduler: ArcReminderScheduler

    init(store: ArcFastStore, reminderScheduler: ArcReminderScheduler) {
        self.store = store
        self.reminderScheduler = reminderScheduler
        navigationController.tabBarItem = UITabBarItem(
            title: String(localized: "Profile"),
            image: UIImage(systemName: "person.crop.circle"),
            selectedImage: nil
        )
        navigationController.isNavigationBarHidden = true
    }

    func start() {
        let viewModel = ArcProfileSummaryViewModel(store: store)
        viewModel.onEditProfile = { [weak self] in self?.showProfileEditor() }
        viewModel.onShowSettings = { [weak self] in self?.showSettings() }
        viewModel.onLogWeight = { [weak self] in self?.showWeightEditor(for: nil) }
        viewModel.onShowWeightEntries = { [weak self] in self?.showWeightEntries() }
        viewModel.onShowSchedule = { [weak self] in self?.showSchedule() }
        navigationController.setViewControllers([ArcProfileSummaryViewController(viewModel: viewModel)], animated: false)
    }

    // MARK: - Profile

    private func showProfileEditor() {
        let viewModel = ArcProfileViewModel(store: store)
        viewModel.onFinish = { [weak self] in
            self?.navigationController.popViewController(animated: true)
        }
        push(ArcProfileViewController(viewModel: viewModel))
    }

    // MARK: - Settings

    private func showSettings() {
        let viewModel = ArcSettingsViewModel(store: store, reminderScheduler: reminderScheduler)
        viewModel.onShowReminders = { [weak self] in self?.showSchedule() }
        viewModel.onShowIntroduction = { [weak self] in self?.showIntroduction() }
        viewModel.onOpenLanguageSettings = { [weak self] in
            self?.push(ArcLanguageViewController(viewModel: ArcLanguageViewModel()))
        }
        viewModel.onOpenSystemSettings = {
            guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
            UIApplication.shared.open(url)
        }
        push(ArcSettingsViewController(viewModel: viewModel))
    }

    /// A look back at the introduction. It only reads the current schedule and writes nothing.
    private func showIntroduction() {
        let introduction = ArcIntroductionViewController(fastingProtocol: store.schedule.fastingProtocol)
        introduction.modalPresentationStyle = .fullScreen
        introduction.onClose = { [weak introduction] in
            introduction?.dismiss(animated: true)
        }
        navigationController.present(introduction, animated: true)
    }

    // MARK: - Schedule

    private func showSchedule() {
        let viewModel = ArcScheduleViewModel(store: store, reminderScheduler: reminderScheduler)
        viewModel.onSaved = { [weak self] in
            self?.navigationController.popViewController(animated: true)
        }
        push(ArcScheduleViewController(viewModel: viewModel))
    }

    // MARK: - Weight

    private func showWeightEntries() {
        let viewModel = ArcWeightEntriesViewModel(store: store)
        viewModel.onAdd = { [weak self] in self?.showWeightEditor(for: nil) }
        viewModel.onEdit = { [weak self] entry in self?.showWeightEditor(for: entry) }
        push(ArcWeightEntriesViewController(viewModel: viewModel))
    }

    private func showWeightEditor(for entry: ArcWeightEntry?) {
        let viewModel = ArcWeightLogViewModel(store: store, entry: entry)
        let sheet = UINavigationController(rootViewController: ArcWeightLogViewController(viewModel: viewModel))
        viewModel.onFinish = { [weak sheet] in
            sheet?.dismiss(animated: true)
        }
        sheet.sheetPresentationController?.detents = [.medium(), .large()]
        sheet.sheetPresentationController?.prefersGrabberVisible = true
        navigationController.present(sheet, animated: true)
    }

    private func push(_ viewController: UIViewController) {
        viewController.hidesBottomBarWhenPushed = true
        navigationController.pushViewController(viewController, animated: true)
    }
}
