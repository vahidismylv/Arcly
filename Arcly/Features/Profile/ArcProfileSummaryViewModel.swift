import Combine
import Foundation

/// The Profile tab: a short personal summary. Editing happens on its own screen.
final class ArcProfileSummaryViewModel {
    struct Fact: Equatable {
        let title: String
        let value: String
    }

    struct Weight: Equatable {
        /// Nil while there are no entries yet.
        let initial: String?
        let current: String?
        let target: String?
        /// 0...1 for the bar; nil when there is nothing honest to draw.
        let progress: Double?
        let progressCaption: String?
        let accessibilityValue: String
    }

    struct State: Equatable {
        var isEmpty: Bool
        var name: String?
        var initial: String?
        var photo: Data?
        var facts: [Fact]
        var goal: String
        var weight: Weight?
    }

    @Published private(set) var state: State

    var onEditProfile: (() -> Void)?
    var onShowSettings: (() -> Void)?
    var onLogWeight: (() -> Void)?
    var onShowWeightEntries: (() -> Void)?
    var onShowSchedule: (() -> Void)?

    private var cancellables = Set<AnyCancellable>()

    init(store: ArcFastStore) {
        state = Self.makeState(
            profile: store.profile,
            preferences: store.preferences,
            entries: store.weightEntries,
            schedule: store.schedule
        )
        // @Published emits before the store's properties are assigned, so the emitted values are used directly.
        state.photo = store.profilePhoto
        Publishers.CombineLatest4(store.$profile, store.$preferences, store.$weightEntries, store.$schedule)
            .dropFirst()
            .sink { [weak self] profile, preferences, entries, schedule in
                guard let self else { return }
                var state = Self.makeState(profile: profile, preferences: preferences, entries: entries, schedule: schedule)
                state.photo = self.state.photo
                self.state = state
            }
            .store(in: &cancellables)
        store.$profilePhoto
            .dropFirst()
            .sink { [weak self] photo in self?.state.photo = photo }
            .store(in: &cancellables)
    }

    func editProfile() { onEditProfile?() }
    func showSettings() { onShowSettings?() }
    func logWeight() { onLogWeight?() }
    func showWeightEntries() { onShowWeightEntries?() }
    func showSchedule() { onShowSchedule?() }

    // MARK: - State

    static func makeState(
        profile: ArcProfile,
        preferences: ArcPreferences,
        entries: [ArcWeightEntry],
        schedule: ArcSchedule
    ) -> State {
        let unit = preferences.weightUnit
        var facts: [Fact] = []
        if let height = profile.heightCentimeters {
            facts.append(Fact(title: String(localized: "Height"), value: Self.height(height, unit: unit)))
        }
        if let age = profile.age {
            facts.append(Fact(title: String(localized: "Age"), value: String(localized: "\(age) years")))
        }
        facts.append(Fact(title: String(localized: "Schedule"), value: schedule.fastingProtocol.title))

        return State(
            isEmpty: profile == .empty,
            name: profile.name,
            initial: profile.name?.first.map { String($0).uppercased() },
            facts: facts,
            goal: profile.goal?.title ?? String(localized: "Not chosen"),
            weight: preferences.isWeightLogEnabled ? weight(entries: entries, target: profile.targetKilograms, unit: unit) : nil
        )
    }

    // Neutral on purpose: moving towards the target is described, never praised or scolded.
    static func weight(entries: [ArcWeightEntry], target: Double?, unit: ArcWeightUnit) -> Weight {
        let first = entries.min { $0.date < $1.date }
        let latest = entries.max { $0.date < $1.date }
        let format = { (kilograms: Double) in ArcWeightFormatter.weight(kilograms: kilograms, unit: unit) }

        var caption: String?
        let goalProgress = ArcWeightGoalProgress.make(entries: entries, target: target)
        if let goalProgress {
            if goalProgress.fraction == nil {
                caption = String(localized: "Your target matches your first entry.")
            } else if goalProgress.covered >= 0 {
                caption = String(localized: "\(format(goalProgress.covered)) of \(format(goalProgress.distance))")
            } else {
                caption = String(localized: "\(format(-goalProgress.covered)) away from the target since your first entry")
            }
        }

        let parts = [
            first.map { String(localized: "Starting \(format($0.kilograms))") },
            latest.map { String(localized: "Now \(format($0.kilograms))") },
            target.map { String(localized: "Target \(format($0))") },
            caption
        ]
        return Weight(
            initial: first.map { format($0.kilograms) },
            current: latest.map { format($0.kilograms) },
            target: target.map(format),
            progress: goalProgress?.fraction,
            progressCaption: caption,
            accessibilityValue: parts.compactMap { $0 }.joined(separator: ", ")
        )
    }

    private static func height(_ centimeters: Double, unit: ArcWeightUnit) -> String {
        let length = Measurement(value: centimeters, unit: UnitLength.centimeters)
            .converted(to: unit == .pounds ? .inches : .centimeters)
        return length.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}
