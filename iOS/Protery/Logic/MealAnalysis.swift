struct MealAnalysis {
    let source: String
    let foodName: String
    let grams: Double
    let kcal: Double
    let protein: Double

    var isRecognized: Bool { !foodName.isEmpty }

    static func analyze(_ phrase: String, catalogPath: String) -> [MealAnalysis]? {
        guard let meal = protery_analyze_meal(catalogPath, phrase) else { return nil }
        defer { protery_free_meal(meal) }

        return (0..<protery_meal_count(meal)).map { index in
            let item = protery_meal_item(meal, index)
            return MealAnalysis(
                source: String(cString: item.text),
                foodName: String(cString: item.food_name),
                grams: item.grams,
                kcal: item.nutrients.kcal,
                protein: item.nutrients.protein
            )
        }
    }
}
