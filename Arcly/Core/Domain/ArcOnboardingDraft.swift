import Foundation

/// What the first launch writes when the user taps Done.
nonisolated struct ArcOnboardingResult: Equatable {
    let profile: ArcProfile
    let weightUnit: ArcWeightUnit
    let enablesWeightLog: Bool
    let initialWeight: ArcWeightEntry?
    let fastingProtocol: ArcProtocol
    let startTime: ArcTimeOfDay
}

/// A typed field's meaning: left empty, a usable value, or something that needs fixing.
nonisolated enum ArcFieldValue<Value: Equatable>: Equatable {
    case empty
    case valid(Value)
    case invalid

    var value: Value? {
        if case .valid(let value) = self { value } else { nil }
    }
}

/// Everything the first launch collects, kept apart from the saved data until the last step.
nonisolated struct ArcOnboardingDraft: Equatable {
    enum Step: Int, CaseIterable {
        case welcome
        case overview
        case name
        case goal
        case weight
        case rhythm
        case startTime

        var isIntroduction: Bool {
            self == .welcome || self == .overview
        }

        /// Steps about the user that can be left for later without leaving the setup.
        var isOptional: Bool {
            self == .name || self == .goal || self == .weight
        }
    }

    var name = ""
    var goal: ArcProfileGoal?
    var weightUnit: ArcWeightUnit
    var weightText = ""
    var weightEnteredAt: Date?
    var targetText = ""
    var heightText = ""
    var ageText = ""
    var fastingProtocol: ArcProtocol
    var startTime: ArcTimeOfDay

    /// The steps for the current answers. The weight step only exists for those who chose to follow weight.
    var path: [Step] {
        Step.allCases.filter { $0 != .weight || goal == .weight }
    }

    /// The setup part of the path, which the step indicator counts.
    var setupPath: [Step] {
        path.filter { !$0.isIntroduction }
    }

    func next(after step: Step) -> Step? {
        guard let index = path.firstIndex(of: step), index + 1 < path.count else { return nil }
        return path[index + 1]
    }

    // MARK: - Fields

    var heightUnit: UnitLength {
        weightUnit == .pounds ? .inches : .centimeters
    }

    var weight: ArcFieldValue<Double> {
        kilograms(from: weightText)
    }

    var target: ArcFieldValue<Double> {
        kilograms(from: targetText)
    }

    var height: ArcFieldValue<Double> {
        guard !Self.isBlank(heightText) else { return .empty }
        guard let value = ArcNumberParser.decimal(heightText) else { return .invalid }
        let centimeters = Measurement(value: value, unit: heightUnit).converted(to: .centimeters).value
        return ArcProfile.plausibleHeightCentimeters.contains(centimeters) ? .valid(centimeters) : .invalid
    }

    var age: ArcFieldValue<Int> {
        guard !Self.isBlank(ageText) else { return .empty }
        guard let age = ArcNumberParser.integer(ageText), ArcProfile.plausibleAge.contains(age) else { return .invalid }
        return .valid(age)
    }

    /// Empty optional fields never block; filled ones must make sense.
    func canContinue(from step: Step) -> Bool {
        guard step == .weight else { return true }
        return [weight == .invalid, target == .invalid, height == .invalid, age == .invalid].allSatisfy { !$0 }
    }

    // MARK: - Result

    /// Builds what gets saved. Answers from a step that is no longer on the path, such as weight after
    /// switching the goal back to routine, are left out rather than saved half-chosen.
    func result(basedOn profile: ArcProfile) -> ArcOnboardingResult {
        var profile = profile
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.name = trimmedName.isEmpty ? nil : trimmedName
        profile.goal = goal

        var initialWeight: ArcWeightEntry?
        let includesWeight = path.contains(.weight)
        if includesWeight {
            profile.targetKilograms = target.value
            profile.heightCentimeters = height.value
            profile.age = age.value
            if let kilograms = weight.value, let enteredAt = weightEnteredAt {
                initialWeight = ArcWeightEntry(date: enteredAt, kilograms: kilograms)
            }
        }

        return ArcOnboardingResult(
            profile: profile,
            weightUnit: weightUnit,
            enablesWeightLog: goal == .weight || initialWeight != nil,
            initialWeight: initialWeight,
            fastingProtocol: fastingProtocol,
            startTime: startTime
        )
    }

    private func kilograms(from text: String) -> ArcFieldValue<Double> {
        guard !Self.isBlank(text) else { return .empty }
        guard let value = ArcNumberParser.decimal(text) else { return .invalid }
        let kilograms = weightUnit.kilograms(from: value)
        return ArcWeightEntry.plausibleKilograms.contains(kilograms) ? .valid(kilograms) : .invalid
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
