import Combine
import Foundation

final class ArcFastStore {
    @Published private(set) var fasts: [ArcFast] {
        didSet { storage.save(fasts, to: .fasts) }
    }

    @Published private(set) var schedule: ArcSchedule {
        didSet { storage.save(schedule, to: .schedule) }
    }

    @Published private(set) var weightEntries: [ArcWeightEntry] {
        didSet { storage.save(weightEntries, to: .weight) }
    }

    @Published private(set) var preferences: ArcPreferences {
        didSet { storage.save(preferences, to: .preferences) }
    }

    @Published private(set) var profile: ArcProfile {
        didSet { storage.save(profile, to: .profile) }
    }

    /// A small square JPEG chosen by the user. Kept beside the profile so the JSON stays light.
    @Published private(set) var profilePhoto: Data? {
        didSet { storage.saveData(profilePhoto, to: .profilePhoto) }
    }

    private let storage: ArcJSONStorage

    init(directory: URL) {
        storage = ArcJSONStorage(directory: directory)
        fasts = storage.load([ArcFast].self, from: .fasts) ?? []
        schedule = storage.load(ArcSchedule.self, from: .schedule) ?? .default
        weightEntries = storage.load([ArcWeightEntry].self, from: .weight) ?? []
        preferences = storage.load(ArcPreferences.self, from: .preferences) ?? .default
        // Installs from before the profile existed have no file; they simply start with an empty one.
        profile = storage.load(ArcProfile.self, from: .profile) ?? .empty
        profilePhoto = storage.loadData(from: .profilePhoto)
    }

    var activeFast: ArcFast? {
        fasts.last { $0.isActive }
    }

    // MARK: - Fasts

    @discardableResult
    func startFast(at date: Date = .now) -> ArcFast? {
        guard activeFast == nil else { return nil }
        let fast = ArcFast(startDate: date, protocolSnapshot: schedule.fastingProtocol)
        fasts = Self.chronological(fasts + [fast])
        return fast
    }

    @discardableResult
    func endActiveFast(at date: Date = .now) -> ArcFast? {
        guard var fast = activeFast else { return nil }
        fast.endDate = max(date, fast.startDate)
        updateFast(fast)
        return fast
    }

    /// Records a fast the user forgot to track. Only finished fasts can be added this way,
    /// so a manual entry can never become a second active fast.
    @discardableResult
    func addFinishedFast(_ fast: ArcFast) -> Bool {
        guard fast.endDate != nil, !fasts.contains(where: { $0.id == fast.id }) else { return false }
        fasts = Self.chronological(fasts + [fast])
        return true
    }

    func updateFast(_ fast: ArcFast) {
        guard let index = fasts.firstIndex(where: { $0.id == fast.id }) else { return }
        var updated = fasts
        updated[index] = fast
        fasts = Self.chronological(updated)
    }

    func deleteFast(id: ArcFast.ID) {
        fasts.removeAll { $0.id == id }
    }

    // MARK: - Schedule & preferences

    func updateSchedule(_ schedule: ArcSchedule) {
        self.schedule = schedule
    }

    func updatePreferences(_ preferences: ArcPreferences) {
        self.preferences = preferences
    }

    func updateProfile(_ profile: ArcProfile) {
        self.profile = profile
    }

    func updateProfilePhoto(_ photo: Data?) {
        guard photo != profilePhoto else { return }
        profilePhoto = photo
    }

    var needsOnboarding: Bool {
        !preferences.hasCompletedOnboarding && fasts.isEmpty
    }

    /// Applies everything the first launch collected in one go, so an unfinished setup never leaks
    /// into the saved data. Picking a schedule only shapes future fasts; it never starts one.
    func completeOnboarding(with result: ArcOnboardingResult) {
        var schedule = schedule
        schedule.fastingProtocol = result.fastingProtocol
        schedule.fastingStartTime = result.startTime
        self.schedule = schedule

        profile = result.profile
        if let entry = result.initialWeight {
            addWeightEntry(entry)
        }

        var preferences = preferences
        preferences.weightUnit = result.weightUnit
        preferences.isWeightLogEnabled = preferences.isWeightLogEnabled || result.enablesWeightLog
        preferences.hasCompletedOnboarding = true
        self.preferences = preferences
    }

    // MARK: - Weight

    func addWeightEntry(_ entry: ArcWeightEntry) {
        weightEntries = (weightEntries + [entry]).sorted { $0.date < $1.date }
    }

    func updateWeightEntry(_ entry: ArcWeightEntry) {
        guard let index = weightEntries.firstIndex(where: { $0.id == entry.id }) else { return }
        var updated = weightEntries
        updated[index] = entry
        weightEntries = updated.sorted { $0.date < $1.date }
    }

    func deleteWeightEntry(id: ArcWeightEntry.ID) {
        weightEntries.removeAll { $0.id == id }
    }

    // MARK: - Maintenance

    func flushPendingWrites() {
        storage.waitForPendingWrites()
    }

    private static func chronological(_ fasts: [ArcFast]) -> [ArcFast] {
        fasts.sorted { $0.startDate < $1.startDate }
    }
}
