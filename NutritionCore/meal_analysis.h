#pragma once

#include "nutrition_totals.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ProteryMeal ProteryMeal;

typedef struct {
    const char* text;
    const char* food_name;
    double grams;
    ProteryNutrients nutrients;
} ProteryMealItem;

ProteryMeal* protery_analyze_meal(const char* catalog_path, const char* phrase);
void protery_free_meal(ProteryMeal* meal);
size_t protery_meal_count(const ProteryMeal* meal);
// The returned strings belong to the meal and remain valid until it is freed.
ProteryMealItem protery_meal_item(const ProteryMeal* meal, size_t index);

#ifdef __cplusplus
}
#endif
