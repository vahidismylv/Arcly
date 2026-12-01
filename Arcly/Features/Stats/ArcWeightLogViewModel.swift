import Combine
import Foundation

/// Adds a new weight entry or edits an existing one, including when it was measured.
final class ArcWeightLogViewModel {
    struct State: Equatable {
        var title: String
        var unitSymbol: String
        var placeholder: String
        var date: Date
        var maximumDate: Date
        var errorMessage: String?
        var canSave: Bool
        var canDelete: Bool
        var hasChanges: Bool
    }

    static let plausibleKilograms = ArcWeightEntry.plausibleKilograms

    static func rangeMessage(unit: ArcWeightUnit) -> String {
        let lower = ArcWeightFormatter.weight(kilograms: plausibleKilograms.lowerBound, unit: unit, fractionDigits: 0)
        let upper = ArcWeightFormatter.weight(kilograms: plausibleKilograms.upperBound, unit: unit, fractionDigits: 0)
        return String(localized: "Enter a weight between \(lower) and \(upper).")
    }

    @Published private(set) var state: State

    /// The text the field starts with when an entry is edited.
    let initialText: String

    var onFinish: (() -> Void)?

    private let store: ArcFastStore
    private let original: ArcWeightEntry?
    private let unit: ArcWeightUnit
    private let now: () -> Date
    private var text: String
    private var date: Date

    init(store: ArcFastStore, entry: ArcWeightEntry? = nil, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.original = entry
        self.now = now
        let unit = store.preferences.weightUnit
        self.unit = unit

        initialText = entry.map { ArcNumberParser.text(for: unit.value(fromKilograms: $0.kilograms)) } ?? ""
        text = initialText
        date = entry?.date ?? now()

        let latest = store.weightEntries.max { $0.date < $1.date }
        let placeholderValue = latest.map { unit.value(fromKilograms: $0.kilograms) } ?? 0
        state = State(
            title: entry == nil ? String(localized: "Log Weight") : String(localized: "Edit Entry"),
            unitSymbol: ArcWeightFormatter.symbol(for: unit),
            placeholder: placeholderValue.formatted(.number.precision(.fractionLength(1))),
            date: date,
            maximumDate: now(),
            canSave: false,
            canDelete: entry != nil,
            hasChanges: false
        )
        updateState()
    }

    func setText(_ text: String) {
        self.text = text
        updateState()
    }

    func setDate(_ date: Date) {
        self.date = min(date, now())
        updateState()
    }

    func save() {
        guard let kilograms = validKilograms() else { return }
        if var entry = original {
            entry.kilograms = kilograms
            entry.date = date
            store.updateWeightEntry(entry)
        } else {
            store.addWeightEntry(ArcWeightEntry(date: date, kilograms: kilograms))
        }
        onFinish?()
    }

    func delete() {
        guard let original else { return }
        store.deleteWeightEntry(id: original.id)
        onFinish?()
    }

    func cancel() {
        onFinish?()
    }

    // MARK: - State

    private func validKilograms() -> Double? {
        guard let value = ArcNumberParser.decimal(text) else { return nil }
        let kilograms = unit.kilograms(from: value)
        return Self.plausibleKilograms.contains(kilograms) ? kilograms : nil
    }

    private func updateState() {
        let isEmpty = text.trimmingCharacters(in: .whitespaces).isEmpty
        let kilograms = validKilograms()
        let hasChanges: Bool
        if let original {
            // The field shows one decimal, so a re-typed value that rounds the same is not an edit.
            let valueChanged = kilograms.map { abs($0 - original.kilograms) >= 0.01 } ?? true
            hasChanges = valueChanged || date != original.date
        } else {
            hasChanges = !isEmpty
        }

        state.date = date
        state.maximumDate = max(now(), date)
        state.errorMessage = isEmpty || kilograms != nil ? nil : Self.rangeMessage(unit: unit)
        state.canSave = kilograms != nil && hasChanges
        state.hasChanges = hasChanges
    }
}
