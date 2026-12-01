import Foundation

nonisolated struct ArcPreferences: Codable, Hashable {
    static let `default` = ArcPreferences(weightUnit: .kilograms, isWeightLogEnabled: false, hasCompletedOnboarding: false)

    var weightUnit: ArcWeightUnit
    var isWeightLogEnabled: Bool
    var hasCompletedOnboarding: Bool

    init(weightUnit: ArcWeightUnit, isWeightLogEnabled: Bool, hasCompletedOnboarding: Bool) {
        self.weightUnit = weightUnit
        self.isWeightLogEnabled = isWeightLogEnabled
        self.hasCompletedOnboarding = hasCompletedOnboarding
    }

    // Files written before onboarding existed have no flag. Having a file at all means the app
    // was already in use, so those users go straight to their data instead of the introduction.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weightUnit = try container.decode(ArcWeightUnit.self, forKey: .weightUnit)
        isWeightLogEnabled = try container.decode(Bool.self, forKey: .isWeightLogEnabled)
        hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? true
    }
}

nonisolated enum ArcWeightUnit: String, Codable, CaseIterable {
    case kilograms
    case pounds

    var unitMass: UnitMass {
        switch self {
        case .kilograms: .kilograms
        case .pounds: .pounds
        }
    }

    func value(fromKilograms kilograms: Double) -> Double {
        Measurement(value: kilograms, unit: UnitMass.kilograms).converted(to: unitMass).value
    }

    func kilograms(from value: Double) -> Double {
        Measurement(value: value, unit: unitMass).converted(to: .kilograms).value
    }
}
