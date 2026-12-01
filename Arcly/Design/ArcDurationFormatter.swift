import Foundation

enum ArcDurationFormatter {
    private static let shortFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.zeroFormattingBehavior = .dropAll
        return formatter
    }()

    private static let spokenFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .full
        formatter.zeroFormattingBehavior = .dropAll
        return formatter
    }()

    /// "12:30" and ":05", so the seconds can be set smaller than the hours. Hours are not capped at 24.
    static func clockParts(_ interval: TimeInterval) -> (hoursAndMinutes: String, seconds: String) {
        let total = max(0, Int(interval))
        return (
            String(format: "%02d:%02d", total / 3600, total / 60 % 60),
            String(format: ":%02d", total % 60)
        )
    }

    /// "4h 12m". Countdowns round up so the last minute never reads as "0m".
    static func short(_ interval: TimeInterval, roundingUp: Bool = false) -> String {
        let minutes = (max(0, interval) / 60).rounded(roundingUp ? .up : .down)
        return shortFormatter.string(from: minutes * 60) ?? ""
    }

    /// A finished session's length. Anything under a minute reads "<1m" rather than a misleading "0m";
    /// the stored duration itself is never rounded.
    static func sessionLength(_ interval: TimeInterval) -> String {
        interval > 0 && interval < 60 ? String(localized: "<1m") : short(interval)
    }

    /// "12 hours, 30 minutes" for VoiceOver.
    static func spoken(_ interval: TimeInterval) -> String {
        let minutes = (max(0, interval) / 60).rounded(.down)
        return spokenFormatter.string(from: max(minutes, 1) * 60) ?? ""
    }
}
