import Foundation
import SwiftData

@Model
final class Entry: IntakeRecord {
    var foodName: String?
    var date: Date
    var kcal: Double?
    var proteinGrams: Double?

    init(date: Date = .now, kcal: Double? = nil, proteinGrams: Double? = nil, foodName: String? = nil) {
        self.foodName = foodName
        self.date = date
        self.kcal = kcal
        self.proteinGrams = proteinGrams
    }
}
