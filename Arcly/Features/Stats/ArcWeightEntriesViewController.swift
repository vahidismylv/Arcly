import Combine
import UIKit

final class ArcWeightEntriesViewController: UIViewController {
    private nonisolated enum Section: Hashable {
        case entries
    }

    private let viewModel: ArcWeightEntriesViewModel
    private var cancellables = Set<AnyCancellable>()
    private var rowsByID: [ArcWeightEntry.ID: ArcWeightEntriesViewModel.Row] = [:]
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()
    private let emptyLabel = UILabel()

    init(viewModel: ArcWeightEntriesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "Weight Entries")
        view.backgroundColor = ArcColor.background
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in self?.viewModel.add() }
        )
        navigationItem.rightBarButtonItem?.accessibilityLabel = String(localized: "Log Weight")
        setUpLayout()

        viewModel.$rows
            .removeDuplicates()
            .sink { [weak self] rows in self?.apply(rows) }
            .store(in: &cancellables)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    // MARK: - Layout

    private func setUpLayout() {
        collectionView.backgroundColor = .clear
        collectionView.delegate = self
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        emptyLabel.text = String(localized: "No entries yet. Tap + to log your weight.")
        emptyLabel.font = ArcFont.text(.body)
        emptyLabel.textColor = ArcColor.textSecondary
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            emptyLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.backgroundColor = .clear
        configuration.separatorConfiguration.color = ArcColor.separator
        configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            guard let self, let id = dataSource.itemIdentifier(for: indexPath) else { return nil }
            let delete = UIContextualAction(style: .destructive, title: String(localized: "Delete")) { [weak self] _, _, completion in
                self?.confirmDelete(id: id, completion: completion)
            }
            return UISwipeActionsConfiguration(actions: [delete])
        }
        return UICollectionViewCompositionalLayout.list(using: configuration)
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, ArcWeightEntry.ID> {
        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, ArcWeightEntry.ID> { [weak self] cell, _, id in
            guard let row = self?.rowsByID[id] else { return }
            var content = UIListContentConfiguration.subtitleCell()
            content.text = row.weight
            content.textProperties.font = ArcFont.digits(size: 17, weight: .semibold, relativeTo: .body)
            content.textProperties.color = ArcColor.textPrimary
            content.secondaryText = row.date
            content.secondaryTextProperties.font = ArcFont.text(.footnote)
            content.secondaryTextProperties.color = ArcColor.textSecondary
            content.textToSecondaryTextVerticalPadding = 2
            cell.contentConfiguration = content

            let changeLabel = UILabel()
            changeLabel.text = row.change
            changeLabel.font = ArcFont.text(.subheadline)
            changeLabel.textColor = ArcColor.textSecondary
            changeLabel.adjustsFontForContentSizeCategory = true
            cell.accessories = [
                .customView(configuration: .init(customView: changeLabel, placement: .trailing(), isHidden: row.change == nil)),
                .disclosureIndicator(options: .init(tintColor: ArcColor.textTertiary))
            ]

            var background = UIBackgroundConfiguration.listGroupedCell()
            background.backgroundColor = ArcColor.surface
            cell.backgroundConfiguration = background
            cell.accessibilityLabel = row.accessibilityLabel
            cell.accessibilityHint = String(localized: "Opens the entry to edit or delete it.")
        }
        return UICollectionViewDiffableDataSource(collectionView: collectionView) { collectionView, indexPath, id in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: id)
        }
    }

    private func apply(_ rows: [ArcWeightEntriesViewModel.Row]) {
        let changed = rows.filter { rowsByID[$0.id] != nil && rowsByID[$0.id] != $0 }.map(\.id)
        rowsByID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })

        var snapshot = NSDiffableDataSourceSnapshot<Section, ArcWeightEntry.ID>()
        snapshot.appendSections([.entries])
        snapshot.appendItems(rows.map(\.id))
        snapshot.reconfigureItems(changed)
        dataSource.apply(snapshot, animatingDifferences: view.window != nil)
        emptyLabel.isHidden = !rows.isEmpty
    }

    private func confirmDelete(id: ArcWeightEntry.ID, completion: @escaping (Bool) -> Void) {
        let alert = UIAlertController(
            title: String(localized: "Delete this entry?"),
            message: String(localized: "This can't be undone."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel) { _ in completion(false) })
        alert.addAction(UIAlertAction(title: String(localized: "Delete"), style: .destructive) { [weak self] _ in
            self?.viewModel.delete(id: id)
            completion(true)
        })
        present(alert, animated: true)
    }
}

extension ArcWeightEntriesViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = dataSource.itemIdentifier(for: indexPath) else { return }
        viewModel.edit(id: id)
    }
}
