import SwiftData
import SwiftUI

struct AddEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.modelContext) private var context
    private let entry: Entry?
    private enum InputMode { case manual, phrase }

    @State private var mode = InputMode.manual
    @State private var phrase = ""
    @State private var analyzedPhrase = ""
    @State private var items: [MealAnalysis] = []
    @State private var analysisFailed = false
    @State private var foodName: String
    @State private var calories: String
    @State private var protein: String
    @State private var saveFailed = false

    init(entry: Entry? = nil) {
        self.entry = entry
        _foodName = State(initialValue: entry?.foodName ?? "")
        _calories = State(initialValue: Self.fieldValue(entry?.kcal))
        _protein = State(initialValue: Self.fieldValue(entry?.proteinGrams))
    }

    var body: some View {
        let kcal = calories == Self.fieldValue(entry?.kcal) ? entry?.kcal : parse(calories)
        let grams = protein == Self.fieldValue(entry?.proteinGrams) ? entry?.proteinGrams : parse(protein)
        let invalid = (!calories.isEmpty && kcal == nil) || (!protein.isEmpty && grams == nil)

        NavigationStack {
            Form {
                if entry == nil {
                    Picker("Input method", selection: $mode) {
                        Text("Manually").tag(InputMode.manual)
                        Text("By phrase").tag(InputMode.phrase)
                    }
                    .pickerStyle(.segmented)
                } else {
                    TextField("Food name", text: $foodName)
                }

                if mode == .manual {
                    TextField("Calories, kcal", text: $calories).keyboardType(.decimalPad)
                    TextField("Protein, g", text: $protein).keyboardType(.decimalPad)
                    if invalid {
                        Text("Enter values between 0 and 99,999.").foregroundStyle(.secondary)
                    }
                } else {
                    phraseSection
                }
            }
            .navigationTitle(entry == nil ? Text("Add entry") : Text("Edit entry"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let entry {
                            let name = foodName.trimmingCharacters(in: .whitespacesAndNewlines)
                            persist {
                                entry.foodName = name.isEmpty ? nil : name
                                entry.kcal = kcal
                                entry.proteinGrams = grams
                            }
                        } else if mode == .manual {
                            save([Entry(kcal: kcal, proteinGrams: grams)])
                        } else {
                            let date = Date.now
                            save(items.map {
                                Entry(date: date, kcal: $0.kcal, proteinGrams: $0.protein, foodName: $0.foodName)
                            })
                        }
                    }
                    .disabled(mode == .manual ? invalid || (kcal ?? 0) + (grams ?? 0) == 0 : !canSavePhrase)
                }
            }
            .alert("Could not save the entry", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var canSavePhrase: Bool {
        guard analyzedPhrase == phrase, !items.isEmpty,
              items.allSatisfy(\.isRecognized) else { return false }
        let kcal = items.reduce(0) { $0 + $1.kcal }
        let protein = items.reduce(0) { $0 + $1.protein }
        return kcal <= 99_999 && protein <= 99_999
    }

    @ViewBuilder
    private var phraseSection: some View {
        Section {
            TextField("Food phrase in Russian", text: $phrase, axis: .vertical)
            Button("Analyze phrase", action: analyzePhrase)
                .disabled(phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }

        if analyzedPhrase == phrase {
            if analysisFailed {
                Text("Could not analyze the phrase.").foregroundStyle(.secondary)
            } else if !items.isEmpty {
                Section("Preview") {
                    ForEach(items.indices, id: \.self) { index in
                        let item = items[index]
                        if item.isRecognized {
                            VStack(alignment: .leading, spacing: 4) {
                                LabeledContent {
                                    Text("\(item.grams.formatted(.number.precision(.fractionLength(0...1)))) g")
                                } label: {
                                    Text(verbatim: item.foodName)
                                }
                                HStack {
                                    Text("\(item.kcal.formatted(.number.precision(.fractionLength(0...1)))) kcal")
                                    Text("\(item.protein.formatted(.number.precision(.fractionLength(0...1)))) g protein")
                                }
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Unrecognized: \(item.source)").foregroundStyle(.secondary)
                        }
                    }
                }
                if !canSavePhrase {
                    Text("Check the products and quantities, then analyze again.").foregroundStyle(.secondary)
                }
            }
        }
    }

    private func analyzePhrase() {
        analyzedPhrase = phrase
        let parsed = Bundle.main.path(forResource: "foods", ofType: "txt")
            .flatMap { MealAnalysis.analyze(phrase, catalogPath: $0) }
        items = parsed ?? []
        analysisFailed = items.isEmpty
    }

    private static func fieldValue(_ value: Double?) -> String {
        value?.formatted(.number.grouping(.never).precision(.fractionLength(0...1))) ?? ""
    }

    private func parse(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: locale.decimalSeparator ?? ".", with: ".")
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, (parts.last?.count ?? 0) <= (parts.count == 2 ? 1 : 5),
              normalized.utf8.allSatisfy({ (48...57).contains($0) || $0 == 46 }),
              let value = Double(normalized), (0...99_999).contains(value) else { return nil }
        return value
    }

    private func save(_ entries: [Entry]) {
        persist { entries.forEach { context.insert($0) } }
    }

    private func persist(_ update: () -> Void) {
        update()
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            saveFailed = true
        }
    }
}
