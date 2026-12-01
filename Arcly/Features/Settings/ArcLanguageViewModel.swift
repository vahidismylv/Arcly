import Foundation

/// Chooses the app's own language. iOS reads the choice when the app launches, so a change
/// shows up the next time Arcly is opened.
final class ArcLanguageViewModel {
    struct Option: Equatable {
        /// Nil follows the iPhone's language.
        let code: String?
        let title: String
        let subtitle: String?
    }

    private static let languagesKey = "AppleLanguages"

    let options: [Option]
    private(set) var selectedCode: String?
    /// The language the app is showing right now, to tell whether a restart is still needed.
    private let runningCode: String

    var onRestartNeeded: (() -> Void)?

    private let defaults: UserDefaults
    private let domain: String

    init(defaults: UserDefaults = .standard, bundle: Bundle = .main) {
        self.defaults = defaults
        domain = bundle.bundleIdentifier ?? ""
        runningCode = bundle.preferredLocalizations.first ?? "en"

        let codes = bundle.localizations.filter { $0 != "Base" }.sorted()
        var options = [Option(code: nil, title: String(localized: "iPhone language"), subtitle: nil)]
        for code in codes {
            // Each language is named in itself, with its name in the current language underneath.
            let ownName = Locale(identifier: code).localizedString(forLanguageCode: code) ?? code
            let own = ownName.prefix(1).uppercased() + ownName.dropFirst()
            let currentName = Locale.current.localizedString(forLanguageCode: code)
            let current = currentName.map { $0.prefix(1).uppercased() + $0.dropFirst() }
            options.append(Option(code: code, title: own, subtitle: current == own ? nil : current))
        }
        self.options = options

        // Only a value the app stored itself counts; the global list is the iPhone's own.
        let stored = defaults.persistentDomain(forName: domain)?[Self.languagesKey] as? [String]
        selectedCode = stored?.first.flatMap { stored in codes.first { stored.hasPrefix($0) } }
    }

    func select(_ option: Option) {
        guard option.code != selectedCode else { return }
        selectedCode = option.code
        if let code = option.code {
            defaults.set([code], forKey: Self.languagesKey)
        } else {
            defaults.removeObject(forKey: Self.languagesKey)
        }
        let target = option.code ?? Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? runningCode
        if !runningCode.hasPrefix(target) && !target.hasPrefix(runningCode) {
            onRestartNeeded?()
        }
    }
}
