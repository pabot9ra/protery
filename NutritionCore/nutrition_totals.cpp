#include "nutrition_totals.h"

ProteryNutrients protery_sum(const ProteryNutrients* items, size_t count) {
    ProteryNutrients total{};
    for (size_t i = 0; items && i < count; ++i) {
        total.kcal += items[i].kcal;
        total.protein += items[i].protein;
    }
    return total;
}
