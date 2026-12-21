import Foundation

/// What one logged entry contributes. Either number may be missing: an entry
/// can be "300 kcal" with no protein, or "25 g protein" with no calories.
protocol IntakeRecord {
    var date: Date { get }
    var kcal: Double? { get }
    var proteinGrams: Double? { get }
}

/// "Today" is the local calendar day — midnight to midnight in the person's
/// time zone, which is 23 or 25 hours long on the days the clocks change.
enum Day {
    static func interval(containing date: Date, calendar: Calendar = .current) -> DateInterval {
        // Every instant belongs to exactly one day in a Gregorian calendar.
        calendar.dateInterval(of: .day, for: date)!
    }

    /// The records that fall inside the day containing `day`. The end of the
    /// interval is the next midnight and belongs to tomorrow.
    static func records<R: IntakeRecord>(_ records: [R], on day: Date, calendar: Calendar = .current) -> [R] {
        let interval = interval(containing: day, calendar: calendar)
        return records.filter { $0.date >= interval.start && $0.date < interval.end }
    }
}

/// The day's two sums.
struct DayTotals: Equatable {
    var kcal: Double
    var proteinGrams: Double

    init(kcal: Double, proteinGrams: Double) {
        self.kcal = kcal
        self.proteinGrams = proteinGrams
    }

    /// Sums the records that fall inside the day containing `day`.
    init<R: IntakeRecord>(_ records: [R], on day: Date, calendar: Calendar = .current) {
        let values = Day.records(records, on: day, calendar: calendar).map {
            ProteryNutrients(kcal: $0.kcal ?? 0, protein: $0.proteinGrams ?? 0)
        }
        let totals = values.withUnsafeBufferPointer { protery_sum($0.baseAddress, $0.count) }
        self.init(kcal: totals.kcal, proteinGrams: totals.protein)
    }
}
