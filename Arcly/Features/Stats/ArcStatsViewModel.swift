import Combine
import Foundation

final class ArcStatsViewModel {
    enum Range: Int, CaseIterable {
        case week = 7
        case month = 30

        var title: String {
            switch self {
            case .week: String(localized: "7 days")
            case .month: String(localized: "30 days")
            }
        }
    }

    enum Weight: Equatable {
        /// Weight tracking is off; the card only offers to turn it on.
        case off
        case noEntries
        case entries(WeightSummary)
    }

    struct WeightSummary: Equatable {
        let latest: String
        let lastEntry: String
        let change: String?
        let target: String?
        let periodTitle: String
        let chart: ArcLineChartModel?
        let chartNote: String?
        let accessibilityValue: String
    }

    struct State: Equatable {
        var range: Range
        var sessionsValue: String
        var averageValue: String
        var averageAccessibilityValue: String
        var chart: ArcBarChartModel
        var chartCaption: String
        var chartAccessibilityValue: String
        var bestStreakValue: String
        var weight: Weight
    }

    @Published private(set) var state: State

    var onLogWeight: (() -> Void)?
    var onShowWeightEntries: (() -> Void)?

    private let store: ArcFastStore
    private let calculator: ArcStatsCalculator
    private let streaks: ArcStreakCalculator
    private let now: () -> Date
    private var range = Range.week
    private var cancellable: AnyCancellable?

    init(store: ArcFastStore, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.calculator = ArcStatsCalculator(calendar: calendar)
        self.streaks = ArcStreakCalculator(calendar: calendar)
        self.now = now
        state = Self.makeState(
            fasts: store.fasts,
            weightEntries: store.weightEntries,
            preferences: store.preferences,
            profile: store.profile,
            range: .week,
            calculator: calculator,
            streaks: streaks,
            now: now()
        )

        // @Published emits before the store's properties are assigned, so the emitted values are used directly.
        cancellable = Publishers.CombineLatest4(store.$fasts, store.$weightEntries, store.$preferences, store.$profile)
            .dropFirst()
            .sink { [weak self] fasts, weightEntries, preferences, profile in
                self?.update(fasts: fasts, weightEntries: weightEntries, preferences: preferences, profile: profile)
            }
    }

    func refresh() {
        update(fasts: store.fasts, weightEntries: store.weightEntries, preferences: store.preferences, profile: store.profile)
    }

    func selectRange(_ range: Range) {
        self.range = range
        refresh()
    }

    func logWeight() {
        onLogWeight?()
    }

    func showWeightEntries() {
        onShowWeightEntries?()
    }

    func enableWeightTracking() {
        var preferences = store.preferences
        preferences.isWeightLogEnabled = true
        store.updatePreferences(preferences)
    }

    // MARK: - State

    private func update(fasts: [ArcFast], weightEntries: [ArcWeightEntry], preferences: ArcPreferences, profile: ArcProfile) {
        let newState = Self.makeState(
            fasts: fasts,
            weightEntries: weightEntries,
            preferences: preferences,
            profile: profile,
            range: range,
            calculator: calculator,
            streaks: streaks,
            now: now()
        )
        if newState != state {
            state = newState
        }
    }

    private static func makeState(
        fasts: [ArcFast],
        weightEntries: [ArcWeightEntry],
        preferences: ArcPreferences,
        profile: ArcProfile,
        range: Range,
        calculator: ArcStatsCalculator,
        streaks: ArcStreakCalculator,
        now: Date
    ) -> State {
        let summary = calculator.periodSummary(for: fasts, days: range.rawValue, now: now)
        let days = calculator.dailyFasts(for: fasts, days: range.rawValue, now: now)
        let chart = chart(from: days, range: range)
        let bestStreak = streaks.bestStreak(in: fasts)

        return State(
            range: range,
            sessionsValue: summary.sessionCount.formatted(),
            averageValue: summary.averageDuration.map { ArcDurationFormatter.sessionLength($0) } ?? "—",
            averageAccessibilityValue: summary.averageDuration.map { ArcDurationFormatter.spoken($0) }
                ?? String(localized: "No finished fasts yet"),
            chart: chart,
            chartCaption: chartCaption(for: days, hasSharedGoal: chart.goalLine != nil),
            chartAccessibilityValue: chartSummary(for: days),
            bestStreakValue: String(localized: "\(bestStreak) days"),
            weight: preferences.isWeightLogEnabled
                ? weight(
                    from: calculator.weightTrend(for: weightEntries, days: range.rawValue, now: now),
                    unit: preferences.weightUnit,
                    target: profile.targetKilograms,
                    range: range,
                    now: now
                )
                : .off
        )
    }

    // MARK: - Chart

    private static func chart(from days: [ArcDailyFast], range: Range) -> ArcBarChartModel {
        let hour: TimeInterval = 3600
        let bars = days.enumerated().map { index, day in
            ArcBarChartModel.Bar(
                value: (day.duration ?? 0) / hour,
                goal: day.targetDuration.map { $0 / hour },
                isGoalReached: day.reachedGoal,
                label: axisLabel(for: day.day, index: index, count: days.count, range: range)
            )
        }

        // A single dashed goal line is only honest when every fast in the period shared the same goal.
        let goals = Set(days.compactMap(\.targetDuration))
        let sharedGoal = goals.count == 1 ? goals.first : nil
        return ArcBarChartModel(
            bars: bars,
            goalLine: sharedGoal.map { $0 / hour },
            goalLabel: sharedGoal.map { ArcDurationFormatter.short($0) }
        )
    }

    // Seven bars have room for every weekday; thirty only for a date roughly once a week, ending on today.
    private static func axisLabel(for day: Date, index: Int, count: Int, range: Range) -> String? {
        switch range {
        case .week:
            return day.formatted(.dateTime.weekday(.narrow))
        case .month:
            return (count - 1 - index).isMultiple(of: 7) ? day.formatted(.dateTime.day()) : nil
        }
    }

    private static func chartCaption(for days: [ArcDailyFast], hasSharedGoal: Bool) -> String {
        guard days.contains(where: { $0.duration != nil }) else {
            return String(localized: "No finished fasts in this period yet.")
        }
        let rule = String(localized: "Each bar is the longest finished fast that started that day.")
        guard !hasSharedGoal else { return rule }
        return rule + " " + String(localized: "Marks show each fast's own goal.")
    }

    private static func chartSummary(for days: [ArcDailyFast]) -> String {
        let fastingDays = days.compactMap(\.duration)
        guard !fastingDays.isEmpty else { return String(localized: "No finished fasts in this period") }
        let average = fastingDays.reduce(0, +) / Double(fastingDays.count)
        let reached = days.filter(\.reachedGoal).count
        return String(localized: "Average \(ArcDurationFormatter.spoken(average)). Goal reached on \(reached) of \(fastingDays.count) days with a fast.")
    }

    // MARK: - Weight

    // Weight is reported neutrally: a change is a fact, not a success or a failure.
    static func weight(
        from trend: ArcWeightTrend,
        unit: ArcWeightUnit,
        target: Double?,
        range: Range,
        now: Date
    ) -> Weight {
        guard let latest = trend.latest else { return .noEntries }

        let latestText = ArcWeightFormatter.weight(kilograms: latest.kilograms, unit: unit)
        let lastEntry = String(localized: "Last entry · \(ArcDateFormatter.shortDay(latest.date))")
        let change = trend.change.map {
            String(localized: "\(ArcWeightFormatter.change(kilograms: $0, unit: unit)) over \(range.title)")
        }
        let targetText = target.map { target in
            let targetWeight = ArcWeightFormatter.weight(kilograms: target, unit: unit)
            let difference = abs(latest.kilograms - target)
            guard difference >= 0.05 else { return String(localized: "Target \(targetWeight) · reached") }
            let away = ArcWeightFormatter.weight(kilograms: difference, unit: unit)
            return String(localized: "Target \(targetWeight) · \(away) from your latest entry")
        }

        let chartNote: String? = switch trend.entries.count {
        case 0: String(localized: "No entries in the last \(range.title).")
        case 1: String(localized: "One entry in this period. Add another to see the line.")
        default: nil
        }

        return .entries(WeightSummary(
            latest: latestText,
            lastEntry: lastEntry,
            change: change,
            target: targetText,
            periodTitle: String(localized: "Last \(range.title)"),
            chart: trend.entries.isEmpty ? nil : weightChart(for: trend, unit: unit, target: target, now: now),
            chartNote: chartNote,
            accessibilityValue: [latestText, lastEntry, change, targetText, chartNote].compactMap { $0 }.joined(separator: ", ")
        ))
    }

    static func weightChart(for trend: ArcWeightTrend, unit: ArcWeightUnit, target: Double?, now: Date) -> ArcLineChartModel {
        let values = trend.entries.map { unit.value(fromKilograms: $0.kilograms) }
        var lower = values.min() ?? 0
        var upper = values.max() ?? 0

        // The target joins the scale only when it is close enough not to flatten the line into a strip.
        let targetValue = target.map { unit.value(fromKilograms: $0) }
        let reach = max(upper - lower, unit == .pounds ? 6 : 3)
        if let targetValue, targetValue >= lower - reach, targetValue <= upper + reach {
            lower = min(lower, targetValue)
            upper = max(upper, targetValue)
        }

        // A little headroom, and at least a visible band so one or two equal entries don't sit on an edge.
        let padding = max((upper - lower) * 0.15, unit == .pounds ? 1 : 0.5)
        lower -= padding
        upper += padding

        let format: (Double) -> String = {
            ArcWeightFormatter.weight(kilograms: unit.kilograms(from: $0), unit: unit)
        }
        return ArcLineChartModel(
            points: zip(trend.entries, values).map { ArcLineChartModel.Point(date: $0.date, value: $1) },
            dateRange: trend.periodStart...max(now, trend.periodStart),
            valueRange: lower...upper,
            target: targetValue,
            upperLabel: format(upper),
            lowerLabel: format(lower),
            startLabel: ArcDateFormatter.shortDay(trend.periodStart),
            endLabel: String(localized: "Today")
        )
    }
}
