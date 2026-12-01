import Combine
import Foundation

/// Edits a draft of the profile; nothing reaches the store until Save.
final class ArcProfileViewModel {
    struct State: Equatable {
        var name: String
        var goal: ArcProfileGoal?
        var heightText: String
        var ageText: String
        var targetText: String
        var heightUnit: String
        var weightUnit: String
        var showsTarget: Bool
        var heightError: String?
        var ageError: String?
        var targetError: String?
        var startingWeight: String?
        var photo: Data?
        /// Every filled field makes sense, so Done can apply the draft.
        var isValid: Bool
        var hasChanges: Bool
    }

    let goals = ArcProfileGoal.allCases

    @Published private(set) var state: State

    var onFinish: (() -> Void)?

    private let store: ArcFastStore
    private let original: ArcProfile
    private let weightUnit: ArcWeightUnit
    private let heightUnit: UnitLength
    private var name: String
    private var goal: ArcProfileGoal?
    private var heightText: String
    private var ageText: String
    private var targetText: String
    private let originalPhoto: Data?
    private var photo: Data?

    init(store: ArcFastStore) {
        self.store = store
        original = store.profile
        originalPhoto = store.profilePhoto
        photo = store.profilePhoto
        let weightUnit = store.preferences.weightUnit
        // Height follows the weight unit: metric users get centimetres, imperial users inches.
        let heightUnit: UnitLength = weightUnit == .pounds ? .inches : .centimeters
        self.weightUnit = weightUnit
        self.heightUnit = heightUnit

        name = original.name ?? ""
        goal = original.goal
        heightText = original.heightCentimeters.map {
            ArcNumberParser.text(for: Measurement(value: $0, unit: UnitLength.centimeters).converted(to: heightUnit).value)
        } ?? ""
        ageText = original.age.map(String.init) ?? ""
        targetText = original.targetKilograms.map { ArcNumberParser.text(for: weightUnit.value(fromKilograms: $0)) } ?? ""
        state = State(
            name: "", goal: nil, heightText: "", ageText: "", targetText: "",
            heightUnit: "", weightUnit: "", showsTarget: false, isValid: true, hasChanges: false
        )
        updateState()
    }

    // MARK: - Input

    func setName(_ text: String) {
        name = text
        updateState()
    }

    /// Picking the selected goal again clears it, so the choice can always be undone.
    func toggleGoal(_ goal: ArcProfileGoal) {
        self.goal = self.goal == goal ? nil : goal
        updateState()
    }

    func setHeightText(_ text: String) {
        heightText = text
        updateState()
    }

    func setAgeText(_ text: String) {
        ageText = text
        updateState()
    }

    func setTargetText(_ text: String) {
        targetText = text
        updateState()
    }

    /// The photo is part of the draft too, so leaving without Done keeps the old one. Nil removes it.
    func setPhoto(_ data: Data?) {
        photo = data
        updateState()
    }

    /// Applies the draft. Nothing typed here is saved before this, and an invalid field keeps the screen open.
    func save() {
        guard let profile = draft().profile else { return }
        guard state.hasChanges else {
            onFinish?()
            return
        }
        store.updateProfile(profile)
        store.updateProfilePhoto(photo)
        // Choosing to follow weight is a clear request to see it in Progress.
        if profile.goal == .weight, !store.preferences.isWeightLogEnabled {
            var preferences = store.preferences
            preferences.isWeightLogEnabled = true
            store.updatePreferences(preferences)
        }
        onFinish?()
    }

    func discard() {
        onFinish?()
    }

    // MARK: - Draft

    private struct Draft {
        var profile: ArcProfile?
        var heightError: String?
        var ageError: String?
        var targetError: String?
    }

    // An empty field clears its value; anything else must be a plausible number.
    private func draft() -> Draft {
        var result = Draft()
        var profile = ArcProfile()

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.name = trimmedName.isEmpty ? nil : trimmedName
        profile.goal = goal

        if !heightText.trimmingCharacters(in: .whitespaces).isEmpty {
            let centimeters = ArcNumberParser.decimal(heightText).map {
                Measurement(value: $0, unit: heightUnit).converted(to: .centimeters).value
            }
            if let centimeters, ArcProfile.plausibleHeightCentimeters.contains(centimeters) {
                profile.heightCentimeters = centimeters
            } else {
                result.heightError = Self.heightRangeMessage(unit: heightUnit)
            }
        }

        if !ageText.trimmingCharacters(in: .whitespaces).isEmpty {
            if let age = ArcNumberParser.integer(ageText), ArcProfile.plausibleAge.contains(age) {
                profile.age = age
            } else {
                result.ageError = String(localized: "Enter an age between \(ArcProfile.plausibleAge.lowerBound) and \(ArcProfile.plausibleAge.upperBound).")
            }
        }

        if !targetText.trimmingCharacters(in: .whitespaces).isEmpty {
            let kilograms = ArcNumberParser.decimal(targetText).map { weightUnit.kilograms(from: $0) }
            if let kilograms, ArcWeightLogViewModel.plausibleKilograms.contains(kilograms) {
                profile.targetKilograms = kilograms
            } else {
                result.targetError = ArcWeightLogViewModel.rangeMessage(unit: weightUnit)
            }
        }

        let isValid = result.heightError == nil && result.ageError == nil && result.targetError == nil
        result.profile = isValid ? profile : nil
        return result
    }

    private func updateState() {
        let draft = draft()
        let startingWeight = store.weightEntries.min { $0.date < $1.date }.map {
            String(localized: "Starting weight \(ArcWeightFormatter.weight(kilograms: $0.kilograms, unit: weightUnit)) · first entry, \(ArcDateFormatter.shortDay($0.date))")
        }
        let hasChanges = (draft.profile.map { !Self.isSame($0, original) } ?? true) || photo != originalPhoto

        state = State(
            name: name,
            goal: goal,
            heightText: heightText,
            ageText: ageText,
            targetText: targetText,
            heightUnit: MeasurementFormatter.shortSymbol(for: heightUnit),
            weightUnit: ArcWeightFormatter.symbol(for: weightUnit),
            showsTarget: store.preferences.isWeightLogEnabled || goal == .weight || original.targetKilograms != nil,
            heightError: draft.heightError,
            ageError: draft.ageError,
            targetError: draft.targetError,
            startingWeight: startingWeight,
            photo: photo,
            isValid: draft.profile != nil,
            hasChanges: hasChanges
        )
    }

    // Values shown with one decimal come back with rounding; tiny differences are not real edits.
    private static func isSame(_ lhs: ArcProfile, _ rhs: ArcProfile) -> Bool {
        lhs.name == rhs.name
            && lhs.goal == rhs.goal
            && lhs.age == rhs.age
            && isClose(lhs.heightCentimeters, rhs.heightCentimeters, tolerance: 0.2)
            && isClose(lhs.targetKilograms, rhs.targetKilograms, tolerance: 0.05)
    }

    private static func isClose(_ lhs: Double?, _ rhs: Double?, tolerance: Double) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): true
        case let (lhs?, rhs?): abs(lhs - rhs) < tolerance
        default: false
        }
    }

    static func heightRangeMessage(unit heightUnit: UnitLength) -> String {
        let range = ArcProfile.plausibleHeightCentimeters
        let style = Measurement<UnitLength>.FormatStyle(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
        let lower = Measurement(value: range.lowerBound, unit: UnitLength.centimeters).converted(to: heightUnit).formatted(style)
        let upper = Measurement(value: range.upperBound, unit: UnitLength.centimeters).converted(to: heightUnit).formatted(style)
        return String(localized: "Enter a height between \(lower) and \(upper).")
    }
}

extension MeasurementFormatter {
    static func shortSymbol(for unit: Unit) -> String {
        let formatter = MeasurementFormatter()
        formatter.unitStyle = .short
        return formatter.string(from: unit)
    }
}
