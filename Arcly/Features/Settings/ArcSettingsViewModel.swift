import Combine
import Foundation
import UserNotifications

final class ArcSettingsViewModel {
    enum NotificationAccess: Equatable {
        case allowed
        case denied
        case notRequested
    }

    struct State: Equatable {
        var weightUnit: ArcWeightUnit
        var isWeightLogEnabled: Bool
        var notificationAccess: NotificationAccess
        var notificationTitle: String
        var notificationDetail: String
    }

    let weightUnits = ArcWeightUnit.allCases

    @Published private(set) var state: State

    var onOpenSystemSettings: (() -> Void)?
    var onOpenLanguageSettings: (() -> Void)?

    /// The language the app is showing now, named in that same language.
    let languageName: String = {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        let locale = Locale(identifier: code)
        let name = locale.localizedString(forLanguageCode: code) ?? code
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }()
    var onShowReminders: (() -> Void)?
    var onShowIntroduction: (() -> Void)?

    private let store: ArcFastStore
    private let reminderScheduler: ArcReminderScheduler
    private var cancellables = Set<AnyCancellable>()

    init(store: ArcFastStore, reminderScheduler: ArcReminderScheduler) {
        self.store = store
        self.reminderScheduler = reminderScheduler
        state = Self.makeState(preferences: store.preferences, access: .notRequested)

        // @Published emits before the store's properties are assigned, so the emitted values are used directly.
        store.$preferences
            .dropFirst()
            .sink { [weak self] preferences in
                guard let self else { return }
                state = Self.makeState(preferences: preferences, access: state.notificationAccess)
            }
            .store(in: &cancellables)
        refreshNotificationAccess()
    }

    func refreshNotificationAccess() {
        Task {
            let access = Self.access(for: await reminderScheduler.authorizationStatus())
            state = Self.makeState(preferences: store.preferences, access: access)
        }
    }

    func selectWeightUnit(_ unit: ArcWeightUnit) {
        var preferences = store.preferences
        preferences.weightUnit = unit
        store.updatePreferences(preferences)
    }

    func setWeightLogEnabled(_ isEnabled: Bool) {
        var preferences = store.preferences
        preferences.isWeightLogEnabled = isEnabled
        store.updatePreferences(preferences)
    }

    func showReminders() {
        onShowReminders?()
    }

    func showIntroduction() {
        onShowIntroduction?()
    }

    func openSystemSettings() {
        onOpenSystemSettings?()
    }

    func openLanguageSettings() {
        onOpenLanguageSettings?()
    }

    // MARK: - State

    private static func makeState(preferences: ArcPreferences, access: NotificationAccess) -> State {
        let title: String
        let detail: String
        switch access {
        case .allowed:
            title = String(localized: "Notifications are on")
            detail = String(localized: "Reminders follow the toggles in your schedule.")
        case .denied:
            title = String(localized: "Notifications are off")
            detail = String(localized: "Turn them on in Settings to get reminders about your fasts.")
        case .notRequested:
            title = String(localized: "Notifications not set up")
            detail = String(localized: "You'll be asked when you start your first fast.")
        }

        return State(
            weightUnit: preferences.weightUnit,
            isWeightLogEnabled: preferences.isWeightLogEnabled,
            notificationAccess: access,
            notificationTitle: title,
            notificationDetail: detail
        )
    }

    private static func access(for status: UNAuthorizationStatus) -> NotificationAccess {
        switch status {
        case .authorized, .provisional, .ephemeral: .allowed
        case .denied: .denied
        case .notDetermined: .notRequested
        @unknown default: .notRequested
        }
    }
}
