#include "nutrition.hpp"

#include <algorithm>
#include <cmath>
#include <locale>
#include <sstream>
#include <stdexcept>

namespace protery {
namespace {

std::string normalize(std::string_view text) {
    const std::string_view uppercase = "АБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯЁ";
    const std::string_view lowercase = "абвгдежзийклмнопрстуфхцчшщъыьэюяе";
    std::string result;

    for (std::size_t i = 0; i < text.size(); ++i) {
        const char current = text[i];
        if (std::string_view(" \t\r\n").find(current) != std::string_view::npos) {
            if (!result.empty() && result.back() != ' ') {
                result += ' ';
            }
            continue;
        }

        // Русские буквы занимают два байта в UTF-8.
        if (i + 1 < text.size()) {
            const auto letter = text.substr(i, 2);
            const auto position = uppercase.find(letter);
            if (position != std::string_view::npos && position % 2 == 0) {
                result += lowercase.substr(position, 2);
                ++i;
                continue;
            }
            if (letter == "ё") {
                result += "е";
                ++i;
                continue;
            }
        }
        result += current;
    }
    if (!result.empty() && result.back() == ' ') {
        result.pop_back();
    }
    return result;
}

std::optional<double> number(std::string value) {
    std::replace(value.begin(), value.end(), ',', '.');
    std::istringstream input(value);
    input.imbue(std::locale::classic());

    double result;
    if (!(input >> result) || !input.eof() || !std::isfinite(result) || result < 0) {
        return std::nullopt;
    }
    return result;
}

std::vector<std::string> split(std::string_view text, std::string_view delimiter) {
    std::vector<std::string> parts;
    auto end = text.find(delimiter);
    while (end != std::string_view::npos) {
        parts.emplace_back(text.substr(0, end));
        text.remove_prefix(end + delimiter.size());
        end = text.find(delimiter);
    }
    parts.emplace_back(text);
    return parts;
}

enum class Unit {
    Grams,
    Kilograms,
    Pieces,
};

struct FoodQuery {
    std::string_view name;
    double amount;
    Unit unit;
};

struct Quantity {
    double amount;
    std::optional<Unit> unit;
    std::string_view remainder;
};

struct WrittenAmount {
    double value;
    std::size_t end;
};

WrittenAmount parseWrittenAmount(std::string_view text) {
    static const std::unordered_map<std::string_view, int> values{
        {"один", 1}, {"одна", 1}, {"одно", 1}, {"одну", 1}, {"два", 2}, {"две", 2},
        {"три", 3}, {"четыре", 4}, {"пять", 5}, {"шесть", 6}, {"семь", 7},
        {"восемь", 8}, {"девять", 9}, {"десять", 10}, {"одиннадцать", 11},
        {"двенадцать", 12}, {"тринадцать", 13}, {"четырнадцать", 14}, {"пятнадцать", 15},
        {"шестнадцать", 16}, {"семнадцать", 17}, {"восемнадцать", 18}, {"девятнадцать", 19},
        {"двадцать", 20}, {"тридцать", 30}, {"сорок", 40}, {"пятьдесят", 50},
        {"шестьдесят", 60}, {"семьдесят", 70}, {"восемьдесят", 80}, {"девяносто", 90},
        {"сто", 100}, {"двести", 200}, {"триста", 300}, {"четыреста", 400},
        {"пятьсот", 500}, {"шестьсот", 600}, {"семьсот", 700}, {"восемьсот", 800},
        {"девятьсот", 900},
    };

    auto end = text.find(' ');
    const auto firstWord = text.substr(0, end);
    if (firstWord == "полтора" || firstWord == "полторы") {
        return {1.5, std::min(end, text.size())};
    }

    // После сотен идут десятки или 1–19, после десятков — только 1–9.
    WrittenAmount amount{0, 0};
    int limit = 1000;
    std::size_t start = 0;
    while (start < text.size()) {
        const auto word = values.find(text.substr(start, end - start));
        if (word == values.end() || word->second >= limit) {
            break;
        }
        const int part = word->second;
        amount.value += part;
        amount.end = std::min(end, text.size());
        if (part < 20 || end == std::string_view::npos) {
            break;
        }
        limit = part >= 100 ? 100 : 10;
        start = end + 1;
        end = text.find(' ', start);
    }
    return amount;
}

std::optional<Unit> parseUnit(std::string_view unit) {
    if (unit == "г" || unit == "грамм" || unit == "грамма" || unit == "граммов" ||
        unit == "грам" || unit == "грама" || unit == "грамов") {
        return Unit::Grams;
    }
    if (unit == "кг" || unit == "килограмм" || unit == "килограмма" || unit == "килограммов" ||
        unit == "килограм" || unit == "килограма" || unit == "килограмов") {
        return Unit::Kilograms;
    }
    if (unit == "шт" || unit == "шт." || unit == "штука" || unit == "штуку" ||
        unit == "штуки" || unit == "штук") {
        return Unit::Pieces;
    }
    return std::nullopt;
}

std::optional<Quantity> parseQuantity(std::string_view text) {
    auto amountEnd = std::min(text.find_first_not_of("0123456789.,"), text.size());
    std::optional<double> amount;
    if (amountEnd == 0) {
        const auto written = parseWrittenAmount(text);
        amountEnd = written.end;
        amount = written.value;
    } else {
        amount = number(std::string(text.substr(0, amountEnd)));
    }
    if (!amount || *amount <= 0) {
        return std::nullopt;
    }
    if (amountEnd == text.size()) {
        return Quantity{*amount, std::nullopt, {}};
    }

    const bool separated = text[amountEnd] == ' ';
    const auto remainder = text.substr(amountEnd + (separated ? 1 : 0));
    const auto unitEnd = remainder.find(' ');
    if (const auto unit = parseUnit(remainder.substr(0, unitEnd))) {
        const auto afterUnit = unitEnd == remainder.npos ? std::string_view{} : remainder.substr(unitEnd + 1);
        return Quantity{*amount, unit, afterUnit};
    }
    if (separated) {
        return Quantity{*amount, std::nullopt, remainder};
    }
    return std::nullopt;
}

std::optional<FoodQuery> parseSuffix(const KnowledgeGraph& graph, std::string_view text) {
    std::optional<FoodQuery> similar;
    for (auto space = text.find(' '); space != text.npos; space = text.find(' ', space + 1)) {
        const auto quantity = parseQuantity(text.substr(space + 1));
        if (!quantity || !quantity->remainder.empty()) {
            continue;
        }
        const FoodQuery query{text.substr(0, space), quantity->amount, quantity->unit.value_or(Unit::Grams)};
        if (graph.find(query.name)) {
            return query;
        }
        if (!similar && graph.findSimilar(query.name)) {
            similar = query;
        }
    }
    return similar;
}

std::optional<double> weightInGrams(const FoodQuery& query, const Food& food) {
    switch (query.unit) {
        case Unit::Grams:
            return query.amount;
        case Unit::Kilograms:
            return query.amount * 1000;
        case Unit::Pieces:
            if (food.pieceGrams) {
                return query.amount * *food.pieceGrams;
            }
            return std::nullopt;
    }
    return std::nullopt;
}

std::vector<std::string_view> letters(std::string_view text) {
    std::vector<std::string_view> result;
    while (!text.empty()) {
        const auto byte = static_cast<unsigned char>(text.front());
        if (byte < 0x80) {
            result.push_back(text.substr(0, 1));
            text.remove_prefix(1);
        } else if ((byte == 0xD0 || byte == 0xD1) && text.size() >= 2 &&
                   (static_cast<unsigned char>(text[1]) & 0xC0) == 0x80) {
            result.push_back(text.substr(0, 2));
            text.remove_prefix(2);
        } else {
            return {};
        }
    }
    return result;
}

bool oneEdit(const std::vector<std::string_view>& first, const std::vector<std::string_view>& second) {
    if (first.size() > second.size()) {
        return oneEdit(second, first);
    }
    if (second.size() - first.size() > 1) {
        return false;
    }
    const auto [left, right] = std::mismatch(first.begin(), first.end(), second.begin());
    if (first.size() < second.size()) {
        return std::equal(left, first.end(), right + 1);
    }
    if (left == first.end() || std::equal(left + 1, first.end(), right + 1)) {
        return true;
    }
    return first.end() - left >= 2 && *left == *(right + 1) && *(left + 1) == *right &&
        std::equal(left + 2, first.end(), right + 2);
}

}

KnowledgeGraph::KnowledgeGraph(std::istream& input) {
    std::string line;
    std::size_t lineNumber = 0;
    while (std::getline(input, line)) {
        ++lineNumber;
        if (normalize(line).empty() || line.front() == '#') {
            continue;
        }

        const auto fields = split(line, "|");
        const auto location = "Строка " + std::to_string(lineNumber);
        if ((fields.size() != 5 && fields.size() != 6) || normalize(fields[0]).empty()) {
            throw std::runtime_error(location + ": ожидаются 5 или 6 полей, первое — название продукта");
        }

        const auto kcal = number(normalize(fields[2]));
        const auto protein = number(normalize(fields[3]));
        const auto portion = number(normalize(fields[4]));
        if (!kcal || !protein || !portion || *portion <= 0) {
            throw std::runtime_error(location + ": неверные пищевые значения или размер порции");
        }

        std::optional<double> pieceGrams;
        if (fields.size() == 6 && !normalize(fields[5]).empty()) {
            pieceGrams = number(normalize(fields[5]));
            if (!pieceGrams || *pieceGrams <= 0) {
                throw std::runtime_error(location + ": неверный вес одной штуки");
            }
        }

        auto names = split(fields[1], ";");
        names.push_back(fields[0]);
        for (const auto& name : names) {
            const auto key = normalize(name);
            if (!key.empty() && !foodByName_.emplace(key, foods_.size()).second) {
                throw std::runtime_error(location + ": повторяющееся название «" + key + "»");
            }
        }
        foods_.push_back({fields[0], {*kcal, *protein}, *portion, pieceGrams});
    }
    if (input.bad() || foods_.empty()) {
        throw std::runtime_error("Не удалось прочитать каталог продуктов");
    }
}

const Food* KnowledgeGraph::find(std::string_view name) const {
    const auto match = foodByName_.find(normalize(name));
    if (match == foodByName_.end()) {
        return nullptr;
    }
    return &foods_[match->second];
}

const Food* KnowledgeGraph::findSimilar(std::string_view name) const {
    auto key = normalize(name);
    if (key.rfind("с ", 0) == 0) {
        key.erase(0, std::string_view("с ").size());
    } else if (key.rfind("со ", 0) == 0) {
        key.erase(0, std::string_view("со ").size());
    }
    if (const auto* exact = find(key)) {
        return exact;
    }
    const auto query = letters(key);
    if (query.size() < 4) {
        return nullptr;
    }

    const Food* result = nullptr;
    for (const auto& [alias, index] : foodByName_) {
        const auto candidate = letters(alias);
        if (oneEdit(query, candidate)) {
            const auto* food = &foods_[index];
            if (result && result != food) {
                return nullptr;
            }
            result = food;
        }
    }
    return result;
}

std::vector<MealItem> analyzeMeal(const KnowledgeGraph& graph, std::string_view phrase) {
    std::vector<MealItem> items;
    for (const auto& text : split(normalize(phrase), " и ")) {
        if (text.empty()) {
            continue;
        }

        const auto* food = graph.find(text);
        std::optional<double> grams;
        if (food) {
            grams = food->portionGrams;
        } else {
            const auto quantity = parseQuantity(text);
            if (quantity && !quantity->remainder.empty()) {
                food = graph.findSimilar(quantity->remainder);
                if (food) {
                    const FoodQuery query{quantity->remainder, quantity->amount, quantity->unit.value_or(Unit::Pieces)};
                    grams = weightInGrams(query, *food);
                }
            }
            if (!food) {
                if (const auto query = parseSuffix(graph, text)) {
                    food = graph.findSimilar(query->name);
                    if (food) {
                        grams = weightInGrams(*query, *food);
                    }
                } else {
                    food = graph.findSimilar(text);
                    if (food) {
                        grams = food->portionGrams;
                    }
                }
            }
        }
        if (!grams || !std::isfinite(*grams) || *grams <= 0) {
            items.push_back({text, "", 0, {}});
            continue;
        }

        const double factor = *grams / 100;
        const Nutrients nutrients{food->per100.kcal * factor, food->per100.protein * factor};
        if (!std::isfinite(nutrients.kcal) || !std::isfinite(nutrients.protein)) {
            items.push_back({text, "", 0, {}});
            continue;
        }
        items.push_back({text, food->name, *grams, nutrients});
    }
    return items;
}

}
