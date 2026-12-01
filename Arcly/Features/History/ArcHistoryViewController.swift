import Combine
import UIKit

final class ArcHistoryViewController: UIViewController {
    private nonisolated enum Section: Hashable {
        case calendar
        case sessions
        case summary
    }

    private nonisolated enum Item: Hashable {
        case calendar
        case session(ArcFast.ID)
        case empty
        case summary
    }

    private typealias DataSource = UICollectionViewDiffableDataSource<Section, Item>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, Item>

    private let viewModel: ArcHistoryViewModel
    private var cancellables = Set<AnyCancellable>()
    private lazy var collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
    private lazy var dataSource = makeDataSource()
    private let calendarView = ArcCalendarView()
    private let addButton = ArcButton(style: .chipAccent)
    private lazy var calendarHeader = makeCalendarHeader()

    // A copy of the latest state: @Published delivers new values before the property itself is updated.
    private var state: ArcHistoryViewModel.State?

    init(viewModel: ArcHistoryViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = collectionView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "History")
        collectionView.backgroundColor = ArcColor.background
        collectionView.showsVerticalScrollIndicator = false
        collectionView.delegate = self
        _ = dataSource
        bindCalendar()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refresh()
    }

    // MARK: - Binding

    private func bindCalendar() {
        calendarView.onSelectDay = { [weak self] day in self?.viewModel.select(day: day) }
        addButton.addAction(
            UIAction { [weak self] _ in self?.viewModel.addFast() },
            for: .primaryActionTriggered
        )
        calendarView.previousButton.addAction(
            UIAction { [weak self] _ in self?.viewModel.showPreviousMonth() },
            for: .primaryActionTriggered
        )
        calendarView.nextButton.addAction(
            UIAction { [weak self] _ in self?.viewModel.showNextMonth() },
            for: .primaryActionTriggered
        )
    }

    private func bindViewModel() {
        viewModel.$state
            .sink { [weak self] state in self?.apply(state) }
            .store(in: &cancellables)
    }

    private func apply(_ newState: ArcHistoryViewModel.State) {
        let previous = state
        state = newState
        calendarView.configure(with: newState)

        var snapshot = Snapshot()
        snapshot.appendSections([.calendar, .sessions])
        snapshot.appendItems([.calendar], toSection: .calendar)
        snapshot.appendItems(
            newState.sessions.isEmpty ? [.empty] : newState.sessions.map { .session($0.id) },
            toSection: .sessions
        )
        if newState.monthSummary != nil {
            snapshot.appendSections([.summary])
            snapshot.appendItems([.summary], toSection: .summary)
        }

        // Rows keep their identity, so edited content and a changed month height are reconfigured in place.
        var changed: [Item] = []
        if previous?.days.count != newState.days.count {
            changed.append(.calendar)
        }
        if previous?.emptyMessage != newState.emptyMessage, newState.sessions.isEmpty {
            changed.append(.empty)
        }
        if previous?.monthSummary != newState.monthSummary {
            changed.append(.summary)
        }
        let previousSessions = Dictionary(uniqueKeysWithValues: (previous?.sessions ?? []).map { ($0.id, $0) })
        for session in newState.sessions where previousSessions[session.id].map({ $0 != session }) ?? false {
            changed.append(.session(session.id))
        }
        snapshot.reconfigureItems(changed.filter { snapshot.itemIdentifiers.contains($0) })

        dataSource.apply(snapshot, animatingDifferences: view.window != nil)
        refreshSessionsHeader()
    }

    // MARK: - Layout

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            guard let self, let section = dataSource.sectionIdentifier(for: index) else { return nil }
            switch section {
            case .calendar:
                let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(420))
                let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
                let layoutSection = NSCollectionLayoutSection(group: group)
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: ArcSpacing.s, leading: 20, bottom: ArcSpacing.s, trailing: 20)
                return layoutSection
            case .summary:
                var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
                configuration.backgroundColor = .clear
                configuration.showsSeparators = false
                let layoutSection = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: ArcSpacing.l, trailing: 20)
                return layoutSection
            case .sessions:
                var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
                configuration.backgroundColor = .clear
                configuration.showsSeparators = false
                configuration.headerMode = .supplementary
                configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
                    self?.swipeActions(for: indexPath)
                }
                let layoutSection = NSCollectionLayoutSection.list(using: configuration, layoutEnvironment: environment)
                layoutSection.interGroupSpacing = ArcSpacing.s
                layoutSection.contentInsets = NSDirectionalEdgeInsets(top: ArcSpacing.xs, leading: 20, bottom: ArcSpacing.l, trailing: 20)
                return layoutSection
            }
        }
    }

    private func makeCalendarHeader() -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = String(localized: "History")
        titleLabel.font = ArcFont.text(.largeTitle, weight: .bold)
        titleLabel.textColor = ArcColor.textPrimary
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header

        addButton.symbolName = "plus"
        addButton.accessibilityLabel = String(localized: "Add a missed fast")
        addButton.accessibilityHint = String(localized: "Records a fast for the selected day.")
        addButton.setContentHuggingPriority(.required, for: .horizontal)

        let titleRow = UIStackView(arrangedSubviews: [titleLabel, addButton])
        titleRow.alignment = .center
        titleRow.spacing = ArcSpacing.s

        let stack = UIStackView(arrangedSubviews: [titleRow, ArcCardView(content: calendarView, insets: .uniform(ArcSpacing.s + 2))])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.m - 4
        return stack
    }

    // MARK: - Data source

    private func makeDataSource() -> DataSource {
        let calendarRegistration = UICollectionView.CellRegistration<UICollectionViewCell, Item> { [weak self] cell, _, _ in
            guard let self else { return }
            calendarHeader.removeFromSuperview()
            calendarHeader.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(calendarHeader)
            NSLayoutConstraint.activate([
                calendarHeader.topAnchor.constraint(equalTo: cell.contentView.topAnchor),
                calendarHeader.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
                calendarHeader.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor),
                calendarHeader.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor)
            ])
        }

        let sessionRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, ArcHistoryViewModel.Session> { cell, _, session in
            cell.contentConfiguration = Self.content(for: session)
            cell.accessories = [.disclosureIndicator(options: .init(tintColor: ArcColor.textTertiary))]
            cell.backgroundConfiguration = Self.cardBackground()
            cell.accessibilityLabel = session.accessibilityLabel
            cell.accessibilityHint = String(localized: "Opens the editor.")
        }

        let emptyRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, message in
            var content = UIListContentConfiguration.cell()
            content.text = message
            content.textProperties.font = ArcFont.text(.subheadline)
            content.textProperties.color = ArcColor.textSecondary
            content.textProperties.alignment = .center
            content.directionalLayoutMargins = .uniform(ArcSpacing.l)
            cell.contentConfiguration = content
            cell.backgroundConfiguration = Self.cardBackground()
        }

        // Informational only: there is no month screen to open, so the card has no chevron and can't be selected.
        let summaryRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, ArcHistoryViewModel.MonthSummary> { cell, _, summary in
            var content = UIListContentConfiguration.subtitleCell()
            content.text = summary.value
            content.textProperties.font = ArcFont.text(.title3, weight: .semibold)
            content.textProperties.color = ArcColor.textPrimary
            content.secondaryText = "\(summary.title) · \(summary.detail)"
            content.secondaryTextProperties.font = ArcFont.text(.footnote)
            content.secondaryTextProperties.color = ArcColor.textSecondary
            content.textToSecondaryTextVerticalPadding = ArcSpacing.xs
            content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: ArcSpacing.m, bottom: 12, trailing: ArcSpacing.m)
            cell.contentConfiguration = content
            cell.backgroundConfiguration = Self.cardBackground()
            cell.accessibilityLabel = "\(summary.title): \(summary.value). \(summary.detail)"
            cell.accessibilityTraits = .staticText
        }

        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] header, _, _ in
            self?.configureSessionsHeader(header)
        }

        let source = DataSource(collectionView: collectionView) { [weak self] collectionView, indexPath, item in
            switch item {
            case .calendar:
                return collectionView.dequeueConfiguredReusableCell(using: calendarRegistration, for: indexPath, item: item)
            case .session(let id):
                let session = self?.state?.sessions.first { $0.id == id }
                return session.map {
                    collectionView.dequeueConfiguredReusableCell(using: sessionRegistration, for: indexPath, item: $0)
                } ?? collectionView.dequeueConfiguredReusableCell(using: emptyRegistration, for: indexPath, item: "")
            case .empty:
                return collectionView.dequeueConfiguredReusableCell(
                    using: emptyRegistration,
                    for: indexPath,
                    item: self?.state?.emptyMessage ?? ""
                )
            case .summary:
                guard let summary = self?.state?.monthSummary else {
                    return collectionView.dequeueConfiguredReusableCell(using: emptyRegistration, for: indexPath, item: "")
                }
                return collectionView.dequeueConfiguredReusableCell(using: summaryRegistration, for: indexPath, item: summary)
            }
        }
        source.supplementaryViewProvider = { collectionView, kind, indexPath in
            guard kind == UICollectionView.elementKindSectionHeader else { return nil }
            return collectionView.dequeueConfiguredReusableSupplementary(using: headerRegistration, for: indexPath)
        }
        return source
    }

    private func configureSessionsHeader(_ header: UICollectionViewListCell) {
        var content = UIListContentConfiguration.plainHeader()
        content.text = String(localized: "Sessions")
        content.textProperties.font = ArcFont.text(.title3, weight: .semibold)
        content.textProperties.color = ArcColor.textPrimary
        content.secondaryText = state?.selectedDayTitle
        content.secondaryTextProperties.font = ArcFont.text(.subheadline)
        content.secondaryTextProperties.color = ArcColor.textSecondary
        content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: ArcSpacing.m, leading: 0, bottom: ArcSpacing.s, trailing: 0)
        header.contentConfiguration = content
        header.backgroundConfiguration = .clear()
        header.accessibilityTraits = .header
    }

    // Headers aren't covered by item reconfiguration, so the selected day is written into the visible one.
    private func refreshSessionsHeader() {
        for indexPath in collectionView.indexPathsForVisibleSupplementaryElements(ofKind: UICollectionView.elementKindSectionHeader) {
            guard let header = collectionView.supplementaryView(
                forElementKind: UICollectionView.elementKindSectionHeader,
                at: indexPath
            ) as? UICollectionViewListCell else { continue }
            configureSessionsHeader(header)
        }
    }

    private static func content(for session: ArcHistoryViewModel.Session) -> UIListContentConfiguration {
        var content = UIListContentConfiguration.subtitleCell()
        content.text = session.duration
        content.textProperties.font = ArcFont.digits(size: 20, weight: .semibold, relativeTo: .title3)
        content.textProperties.color = ArcColor.textPrimary
        content.secondaryAttributedText = details(for: session)
        content.secondaryTextProperties.numberOfLines = 0
        content.textToSecondaryTextVerticalPadding = ArcSpacing.xs
        content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: ArcSpacing.m, bottom: 12, trailing: ArcSpacing.xs)
        return content
    }

    // Ending early is shown neutrally: a plain minus in grey, never a checkmark or a warning colour.
    private static func details(for session: ArcHistoryViewModel.Session) -> NSAttributedString {
        let (symbol, color): (String, UIColor) = switch session.status {
        case .completed: ("checkmark.circle.fill", ArcColor.accent)
        case .endedEarly: ("minus.circle", ArcColor.textSecondary)
        case .active: ("timer", ArcColor.accent)
        }
        let rangeFont = ArcFont.text(.subheadline)
        let statusFont = ArcFont.text(.subheadline, weight: .medium)

        let text = NSMutableAttributedString(string: session.timeRange + "\n", attributes: [
            .font: rangeFont,
            .foregroundColor: ArcColor.textSecondary
        ])
        if let icon = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(font: statusFont))?
            .withTintColor(color, renderingMode: .alwaysOriginal) {
            text.append(NSAttributedString(attachment: NSTextAttachment(image: icon)))
            text.append(NSAttributedString(string: " "))
        }
        text.append(NSAttributedString(string: session.statusText, attributes: [
            .font: statusFont,
            .foregroundColor: color
        ]))
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4
        text.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: text.length))
        return text
    }

    private static func cardBackground() -> UIBackgroundConfiguration {
        var background = UIBackgroundConfiguration.listGroupedCell()
        background.backgroundColor = ArcColor.surface
        background.cornerRadius = ArcRadius.card - 2
        background.strokeColor = ArcColor.border
        background.strokeWidth = ArcBorder.hairline
        return background
    }

    // MARK: - Deletion

    private func swipeActions(for indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard case .session(let id) = dataSource.itemIdentifier(for: indexPath) else { return nil }
        let delete = UIContextualAction(style: .destructive, title: String(localized: "Delete")) { [weak self] _, _, completion in
            self?.confirmDeletion(of: id, completion: completion)
        }
        delete.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [delete])
    }

    private func confirmDeletion(of id: ArcFast.ID, completion: @escaping (Bool) -> Void) {
        let alert = UIAlertController(
            title: String(localized: "Delete this fast?"),
            message: String(localized: "It will be removed from your history and stats."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel) { _ in
            completion(false)
        })
        alert.addAction(UIAlertAction(title: String(localized: "Delete"), style: .destructive) { [weak self] _ in
            self?.viewModel.deleteFast(id: id)
            completion(true)
        })
        present(alert, animated: true)
    }
}

// MARK: - UICollectionViewDelegate

extension ArcHistoryViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        if case .session = dataSource.itemIdentifier(for: indexPath) { return true }
        return false
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard case .session(let id) = dataSource.itemIdentifier(for: indexPath) else { return }
        viewModel.editFast(id: id)
    }
}
