import Foundation

/// What the user tells Arcly about themselves. Every field is optional and only ever shown back
/// to them; nothing here changes the schedule or turns into advice.
nonisolated struct ArcProfile: Codable, Hashable {
    static let empty = ArcProfile()

    var name: String?
    var goal: ArcProfileGoal?
    var heightCentimeters: Double?
    var age: Int?
    /// A personal target, kept apart from the measurements. The starting weight is the first entry.
    var targetKilograms: Double?

    init(
        name: String? = nil,
        goal: ArcProfileGoal? = nil,
        heightCentimeters: Double? = nil,
        age: Int? = nil,
        targetKilograms: Double? = nil
    ) {
        self.name = name
        self.goal = goal
        self.heightCentimeters = heightCentimeters
        self.age = age
        self.targetKilograms = targetKilograms
    }

    // A goal written by a newer version would otherwise fail the whole file and lose the name with it.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        goal = (try? container.decodeIfPresent(ArcProfileGoal.self, forKey: .goal)) ?? nil
        heightCentimeters = try container.decodeIfPresent(Double.self, forKey: .heightCentimeters)
        age = try container.decodeIfPresent(Int.self, forKey: .age)
        targetKilograms = try container.decodeIfPresent(Double.self, forKey: .targetKilograms)
    }

    static let plausibleHeightCentimeters: ClosedRange<Double> = 50...272
    static let plausibleAge: ClosedRange<Int> = 10...120
}

nonisolated enum ArcProfileGoal: String, Codable, CaseIterable {
    case routine
    case weight

    var title: String {
        switch self {
        case .routine: String(localized: "Build a routine")
        case .weight: String(localized: "Keep an eye on weight")
        }
    }

    var subtitle: String {
        switch self {
        case .routine: String(localized: "Keep track of your session times")
        case .weight: String(localized: "Log your weight and see how it changes")
        }
    }

    var symbolName: String {
        switch self {
        case .routine: "sun.horizon"
        case .weight: "scalemass"
        }
    }
}
