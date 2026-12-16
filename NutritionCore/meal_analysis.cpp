#include "meal_analysis.h"
#include "nutrition.hpp"

#include <fstream>

struct ProteryMeal {
    std::vector<protery::MealItem> items;
};

ProteryMeal* protery_analyze_meal(const char* catalog_path, const char* phrase) {
    if (!catalog_path || !phrase) {
        return nullptr;
    }
    try {
        std::ifstream input(catalog_path);
        if (!input) {
            return nullptr;
        }
        const protery::KnowledgeGraph catalog(input);
        return new ProteryMeal{protery::analyzeMeal(catalog, phrase)};
    } catch (...) {
        // C++ exceptions cannot cross the Swift bridge.
        return nullptr;
    }
}

void protery_free_meal(ProteryMeal* meal) {
    delete meal;
}

size_t protery_meal_count(const ProteryMeal* meal) {
    return meal ? meal->items.size() : 0;
}

ProteryMealItem protery_meal_item(const ProteryMeal* meal, size_t index) {
    if (index >= protery_meal_count(meal)) {
        return {};
    }
    const auto& item = meal->items[index];
    return {item.text.c_str(), item.foodName.c_str(), item.grams, {item.nutrients.kcal, item.nutrients.protein}};
}
