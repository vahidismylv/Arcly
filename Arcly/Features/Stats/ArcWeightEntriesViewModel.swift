import Combine
import Foundation

/// Every weight entry, newest first, with the change since the entry before it.
final class ArcWeightEntriesViewModel {
    struct Row: Hashable {
        let id: ArcWeightEntry.ID
        let weight: String
        let date: String
        let change: String?
        let accessibilityLabel: String
    }

    @Published private(set) var rows: [Row]

    var onAdd: (() -> Void)?
    var onEdit: ((ArcWeightEntry) -> Void)?

    private let store: ArcFastStore
    private var cancellable: AnyCancellable?

    init(store: ArcFastStore) {
        self.store = store
        rows = Self.makeRows(entries: store.weightEntries, unit: store.preferences.weightUnit)

        // @Published emits before the store's properties are assigned, so the emitted values are used directly.
        cancellable = Publishers.CombineLatest(store.$weightEntries, store.$preferences)
            .dropFirst()
            .sink { [weak self] entries, preferences in
                self?.rows = Self.makeRows(entries: entries, unit: preferences.weightUnit)
            }
    }

    func add() {
        onAdd?()
    }

    func edit(id: ArcWeightEntry.ID) {
        guard let entry = store.weightEntries.first(where: { $0.id == id }) else { return }
        onEdit?(entry)
    }

    func delete(id: ArcWeightEntry.ID) {
        store.deleteWeightEntry(id: id)
    }

    static func makeRows(entries: [ArcWeightEntry], unit: ArcWeightUnit) -> [Row] {
        let chronological = entries.sorted { $0.date < $1.date }
        let rows = chronological.enumerated().map { index, entry in
            let weight = ArcWeightFormatter.weight(kilograms: entry.kilograms, unit: unit)
            let date = entry.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year().hour().minute())
            let change = index > 0
                ? ArcWeightFormatter.change(kilograms: entry.kilograms - chronological[index - 1].kilograms, unit: unit)
                : nil
            let label = [weight, date, change.map { String(localized: "\($0) since the previous entry") }]
                .compactMap { $0 }
                .joined(separator: ", ")
            return Row(id: entry.id, weight: weight, date: date, change: change, accessibilityLabel: label)
        }
        return rows.reversed()
    }
}
