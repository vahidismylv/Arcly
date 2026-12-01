import Foundation

nonisolated enum ArcNumberParser {
    /// Reads what the user typed. Weights and heights never need grouping, so both "72,5" and "72.5"
    /// mean the same thing whatever the locale, and "1,234" is rejected rather than read as 1234.
    static func decimal(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !trimmed.isEmpty, trimmed.filter({ $0 == "." }).count <= 1,
              trimmed.allSatisfy({ $0.isNumber || $0 == "." }) else { return nil }
        return Double(trimmed)
    }

    static func integer(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.allSatisfy(\.isNumber) else { return nil }
        return Int(trimmed)
    }

    /// The text a field starts with, without a trailing ".0".
    static func text(for value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never).locale(locale))
    }
}
