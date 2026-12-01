import UIKit

final class ArcStatsCoordinator {
    let navigationController = UINavigationController()

    private let store: ArcFastStore

    init(store: ArcFastStore) {
        self.store = store
        navigationController.tabBarItem = UITabBarItem(
            title: String(localized: "Progress"),
            image: UIImage(systemName: "chart.line.uptrend.xyaxis"),
            selectedImage: nil
        )
        // The screen draws its own large title.
        navigationController.isNavigationBarHidden = true
    }

    func start() {
        let viewModel = ArcStatsViewModel(store: store)
        viewModel.onLogWeight = { [weak self] in self?.showWeightEditor(for: nil) }
        viewModel.onShowWeightEntries = { [weak self] in self?.showWeightEntries() }
        navigationController.setViewControllers([ArcStatsViewController(viewModel: viewModel)], animated: false)
    }

    private func showWeightEntries() {
        let viewModel = ArcWeightEntriesViewModel(store: store)
        viewModel.onAdd = { [weak self] in self?.showWeightEditor(for: nil) }
        viewModel.onEdit = { [weak self] entry in self?.showWeightEditor(for: entry) }
        let viewController = ArcWeightEntriesViewController(viewModel: viewModel)
        viewController.hidesBottomBarWhenPushed = true
        navigationController.pushViewController(viewController, animated: true)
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
}
