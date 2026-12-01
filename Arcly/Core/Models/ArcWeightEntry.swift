import Foundation

nonisolated struct ArcWeightEntry: Codable, Hashable, Identifiable {
    // Wide enough for any adult, narrow enough to catch a slipped digit like "7255".
    static let plausibleKilograms: ClosedRange<Double> = 20...400

    let id: UUID
    var date: Date
    var kilograms: Double

    init(id: UUID = UUID(), date: Date, kilograms: Double) {
        self.id = id
        self.date = date
        self.kilograms = kilograms
    }
}
