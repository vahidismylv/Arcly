import UIKit

final class ArcAppCoordinator {
    private let window: UIWindow
    private let store: ArcFastStore
    private let tabBarController = UITabBarController()
    private let todayCoordinator: ArcTodayCoordinator
    private let historyCoordinator: ArcHistoryCoordinator
    private let statsCoordinator: ArcStatsCoordinator
    private let profileCoordinator: ArcProfileCoordinator

    init(window: UIWindow, store: ArcFastStore, reminderScheduler: ArcReminderScheduler) {
        self.window = window
        self.store = store
        todayCoordinator = ArcTodayCoordinator(store: store, reminderScheduler: reminderScheduler)
        historyCoordinator = ArcHistoryCoordinator(store: store)
        statsCoordinator = ArcStatsCoordinator(store: store)
        profileCoordinator = ArcProfileCoordinator(store: store, reminderScheduler: reminderScheduler)
    }

    func start() {
        if store.needsOnboarding {
            showOnboarding()
        } else {
            showMain(animated: false)
        }
        window.makeKeyAndVisible()
    }

    private func showOnboarding() {
        let viewModel = ArcOnboardingViewModel(store: store)
        viewModel.onFinish = { [weak self] in self?.showMain(animated: true) }
        window.rootViewController = ArcOnboardingViewController(viewModel: viewModel)
    }

    private func showMain(animated: Bool) {
        todayCoordinator.start()
        historyCoordinator.start()
        statsCoordinator.start()
        profileCoordinator.start()

        tabBarController.viewControllers = [
            todayCoordinator.navigationController,
            historyCoordinator.navigationController,
            statsCoordinator.navigationController,
            profileCoordinator.navigationController
        ]

        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            window.rootViewController = tabBarController
            return
        }
        UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve) {
            self.window.rootViewController = self.tabBarController
        }
    }
}
