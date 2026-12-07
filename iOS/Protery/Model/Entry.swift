import Foundation
import SwiftData

@Model
final class Entry: IntakeRecord {
    var date: Date
    var kcal: Double?
    var proteinGrams: Double?

    init(date: Date = .now, kcal: Double? = nil, proteinGrams: Double? = nil) {
        self.date = date
        self.kcal = kcal
        self.proteinGrams = proteinGrams
    }
}
