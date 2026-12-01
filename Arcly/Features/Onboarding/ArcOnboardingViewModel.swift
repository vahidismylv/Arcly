import Combine
import Foundation

final class ArcOnboardingViewModel {
    typealias Step = ArcOnboardingDraft.Step

    enum Option: Hashable {
        case preset(ArcProtocol)
        case custom
    }

    struct OptionContent {
        let option: Option
        let title: String
        let subtitle: String
    }

    struct Example: Equatable {
        let title: String
        let fasting: String
        let eating: String
        let fastingShare: Double
    }

    struct State: Equatable {
        var step: Step
        /// Position among the setup steps of the current path; nil on the introduction pages.
        var setupIndex: Int?
        var setupCount: Int
        var canGoBack: Bool
        var laterTitle: String?
        var primaryTitle: String
        var canContinue: Bool
        var secondaryTitle: String?
        var footnote: String?
        var footnoteSymbol: String?

        var example: Example
        var selectedOption: Option
        var customHours: Int
        var startTime: Date
        var startMinutes: Int
        var fastingHours: Int
        var startTimeText: String
        var goalTimeText: String
        var startSummary: String

        var name: String
        var initial: String?
        var goal: ArcProfileGoal?

        var weightUnit: ArcWeightUnit
        var weightUnitSymbol: String
        var heightUnitSymbol: String
        var weightText: String
        var targetText: String
        var heightText: String
        var ageText: String
        var weightError: String?
        var targetError: String?
        var heightError: String?
        var ageError: String?
        var isBodyExpanded: Bool
    }

    let options: [OptionContent]
    let customHoursRange = ArcProtocol.customHoursRange
    let goals = ArcProfileGoal.allCases
    let weightUnits = ArcWeightUnit.allCases

    @Published private(set) var state: State

    var onFinish: (() -> Void)?

    private let store: ArcFastStore
    private let calendar: Calendar
    private let now: () -> Date
    // Nothing reaches the store before Done, so closing the app mid-way leaves the saved data untouched.
    private var draft: ArcOnboardingDraft
    private var step: Step = .welcome
    // The steps actually visited, so Back retraces the user's own way rather than the full list.
    private var history: [Step] = []
    // Kept separately so "Custom" stays selected even when its hours match a preset.
    private var selectedOption: Option
    private var customHours: Int
    private var isBodyExpanded = false
    private var isFinished = false

    init(store: ArcFastStore, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.store = store
        self.calendar = calendar
        self.now = now
        let current = store.schedule.fastingProtocol
        options = ArcProtocol.presets.map {
            OptionContent(option: .preset($0), title: $0.title, subtitle: Self.subtitle(for: $0))
        } + [
            OptionContent(
                option: .custom,
                title: String(localized: "Custom"),
                subtitle: String(localized: "Set your own length")
            )
        ]
        selectedOption = current.isPreset ? .preset(current) : .custom
        customHours = current.fastingHours
        draft = ArcOnboardingDraft(
            name: store.profile.name ?? "",
            goal: store.profile.goal,
            weightUnit: store.preferences.weightUnit,
            fastingProtocol: current,
            startTime: store.schedule.fastingStartTime
        )
        state = Self.placeholderState
        updateState()
    }

    // MARK: - Navigation

    func primaryAction() {
        switch step {
        case .welcome: go(to: .overview)
        case .overview: go(to: .name)
        case .startTime: finish()
        default:
            guard draft.canContinue(from: step), let next = draft.next(after: step) else { return }
            go(to: next)
        }
    }

    /// "I already know fasting" skips the rest of the introduction, not the setup.
    func secondaryAction() {
        guard step == .welcome else { return }
        go(to: .name)
    }

    /// "Later" leaves this step's answers empty and moves on; it never ends the setup.
    func later() {
        switch step {
        case .name:
            draft.name = ""
        case .goal:
            draft.goal = nil
        case .weight:
            draft.weightText = ""
            draft.weightEnteredAt = nil
            draft.targetText = ""
            draft.heightText = ""
            draft.ageText = ""
        default:
            return
        }
        guard let next = draft.next(after: step) else { return }
        go(to: next)
    }

    func back() {
        guard let previous = history.popLast() else { return }
        step = previous
        updateState()
    }

    private func go(to next: Step) {
        history.append(step)
        step = next
        updateState()
    }

    private func finish() {
        // A quick double tap on Done must not save the setup, and its weight entry, twice.
        guard !isFinished else { return }
        isFinished = true
        store.completeOnboarding(with: draft.result(basedOn: store.profile))
        onFinish?()
    }

    // MARK: - About you

    func setName(_ text: String) {
        draft.name = text
        updateState()
    }

    /// Picking the selected goal again clears it.
    func toggleGoal(_ goal: ArcProfileGoal) {
        draft.goal = draft.goal == goal ? nil : goal
        updateState()
    }

    func selectWeightUnit(_ unit: ArcWeightUnit) {
        guard unit != draft.weightUnit else { return }
        // Typed numbers follow the unit, so 74.2 kg doesn't silently become 74.2 lb.
        draft.weightText = Self.convertWeightText(draft.weightText, from: draft.weightUnit, to: unit)
        draft.targetText = Self.convertWeightText(draft.targetText, from: draft.weightUnit, to: unit)
        if let centimeters = draft.height.value {
            let newUnit: UnitLength = unit == .pounds ? .inches : .centimeters
            draft.heightText = ArcNumberParser.text(for: Measurement(value: centimeters, unit: UnitLength.centimeters).converted(to: newUnit).value)
        }
        draft.weightUnit = unit
        updateState()
    }

    func setWeightText(_ text: String) {
        draft.weightText = text
        // The entry is dated when the weight was actually typed, not when setup ends.
        draft.weightEnteredAt = draft.weight.value == nil ? nil : now()
        updateState()
    }

    func setTargetText(_ text: String) {
        draft.targetText = text
        updateState()
    }

    func setHeightText(_ text: String) {
        draft.heightText = text
        updateState()
    }

    func setAgeText(_ text: String) {
        draft.ageText = text
        updateState()
    }

    func toggleBodyDetails() {
        isBodyExpanded.toggle()
        updateState()
    }

    // MARK: - Schedule

    func select(_ option: Option) {
        selectedOption = option
        applyProtocol()
    }

    func setCustomHours(_ hours: Int) {
        customHours = ArcProtocol(fastingHours: hours).fastingHours
        applyProtocol()
    }

    func setStartMinutes(_ minutes: Int) {
        draft.startTime = ArcTimeOfDay(hour: minutes / 60 % 24, minute: minutes % 60)
        updateState()
    }

    func setStartTime(_ date: Date) {
        draft.startTime = ArcTimeOfDay(date: date, calendar: calendar)
        updateState()
    }

    private func applyProtocol() {
        draft.fastingProtocol = switch selectedOption {
        case .preset(let fastingProtocol): fastingProtocol
        case .custom: ArcProtocol(fastingHours: customHours)
        }
        updateState()
    }

    // MARK: - State

    static func example(for fastingProtocol: ArcProtocol) -> Example {
        Example(
            title: fastingProtocol.title,
            fasting: String(localized: "\(fastingProtocol.fastingHours) hours of fasting"),
            eating: String(localized: "\(fastingProtocol.eatingHours)-hour eating window"),
            fastingShare: Double(fastingProtocol.fastingHours) / 24
        )
    }

    private func updateState() {
        let fastingProtocol = draft.fastingProtocol
        let today = now()
        let startDate = draft.startTime.date(on: today, calendar: calendar) ?? today
        let goalDate = startDate.addingTimeInterval(fastingProtocol.fastingDuration)
        let goalText = ArcDateFormatter.time(goalDate)
        let goalTimeText = calendar.isDate(goalDate, inSameDayAs: startDate)
            ? goalText
            : String(localized: "\(goalText) · next day")

        let setupPath = draft.setupPath
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let weightRange = ArcWeightLogViewModel.rangeMessage(unit: draft.weightUnit)

        var state = State(
            step: step,
            setupIndex: setupPath.firstIndex(of: step),
            setupCount: setupPath.count,
            canGoBack: !history.isEmpty,
            laterTitle: step.isOptional ? String(localized: "Later") : nil,
            primaryTitle: String(localized: "Continue"),
            canContinue: draft.canContinue(from: step),
            example: Self.example(for: fastingProtocol),
            selectedOption: selectedOption,
            customHours: customHours,
            startTime: startDate,
            startMinutes: draft.startTime.minutesSinceMidnight,
            fastingHours: fastingProtocol.fastingHours,
            startTimeText: ArcDateFormatter.time(startDate),
            goalTimeText: goalTimeText,
            startSummary: String(localized: "\(fastingProtocol.title) · \(fastingProtocol.fastingHours) hours of fasting from \(ArcDateFormatter.time(startDate))"),
            name: draft.name,
            initial: trimmedName.first.map { String($0).uppercased() },
            goal: draft.goal,
            weightUnit: draft.weightUnit,
            weightUnitSymbol: ArcWeightFormatter.symbol(for: draft.weightUnit),
            heightUnitSymbol: MeasurementFormatter.shortSymbol(for: draft.heightUnit),
            weightText: draft.weightText,
            targetText: draft.targetText,
            heightText: draft.heightText,
            ageText: draft.ageText,
            weightError: draft.weight == .invalid ? weightRange : nil,
            targetError: draft.target == .invalid ? weightRange : nil,
            heightError: draft.height == .invalid ? ArcProfileViewModel.heightRangeMessage(unit: draft.heightUnit) : nil,
            ageError: draft.age == .invalid
                ? String(localized: "Enter an age between \(ArcProfile.plausibleAge.lowerBound) and \(ArcProfile.plausibleAge.upperBound).")
                : nil,
            // A typed or invalid value stays visible, so the user can see what blocks Continue.
            isBodyExpanded: isBodyExpanded || draft.height == .invalid || draft.age == .invalid
        )

        switch step {
        case .welcome:
            state.primaryTitle = String(localized: "Get started")
            state.secondaryTitle = String(localized: "I already know fasting")
        case .overview, .goal, .rhythm:
            break
        case .name:
            state.footnote = String(localized: "Your data stays on this device.")
            state.footnoteSymbol = "lock"
        case .weight:
            state.primaryTitle = String(localized: "Save and continue")
            state.footnote = String(localized: "You can change this later in your profile.")
            state.footnoteSymbol = "info.circle"
        case .startTime:
            state.primaryTitle = String(localized: "Done")
            state.footnote = String(localized: "The timer starts manually.")
        }
        self.state = state
    }

    private static let placeholderState = State(
        step: .welcome, setupCount: 0, canGoBack: false, primaryTitle: "", canContinue: false,
        example: Example(title: "", fasting: "", eating: "", fastingShare: 0),
        selectedOption: .custom, customHours: 16, startTime: .distantPast, startMinutes: 0, fastingHours: 16,
        startTimeText: "", goalTimeText: "", startSummary: "",
        name: "", weightUnit: .kilograms, weightUnitSymbol: "", heightUnitSymbol: "",
        weightText: "", targetText: "", heightText: "", ageText: "", isBodyExpanded: false
    )

    private static func convertWeightText(_ text: String, from: ArcWeightUnit, to: ArcWeightUnit) -> String {
        guard let value = ArcNumberParser.decimal(text) else { return text }
        return ArcNumberParser.text(for: to.value(fromKilograms: from.kilograms(from: value)))
    }

    private static func subtitle(for fastingProtocol: ArcProtocol) -> String {
        String(localized: "\(fastingProtocol.fastingHours)h fasting · \(fastingProtocol.eatingHours)h eating")
    }
}
