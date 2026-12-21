#pragma once

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    double kcal;
    double protein;
} ProteryNutrients;

// A null pointer or an empty range yields zero totals.
ProteryNutrients protery_sum(const ProteryNutrients* items, size_t count);

#ifdef __cplusplus
}
#endif
