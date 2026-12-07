import SwiftData
import SwiftUI

struct AddEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.modelContext) private var context
    @State private var calories = ""
    @State private var protein = ""
    @State private var saveFailed = false

    var body: some View {
        let kcal = parse(calories)
        let grams = parse(protein)
        let invalid = (!calories.isEmpty && kcal == nil) || (!protein.isEmpty && grams == nil)

        NavigationStack {
            Form {
                TextField("Calories, kcal", text: $calories).keyboardType(.decimalPad)
                TextField("Protein, g", text: $protein).keyboardType(.decimalPad)
                if invalid {
                    Text("Enter values between 0 and 99,999.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(kcal: kcal, grams: grams) }
                        .disabled(invalid || (kcal ?? 0) + (grams ?? 0) == 0)
                }
            }
            .alert("Could not save the entry", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            }
        }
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

    private func save(kcal: Double?, grams: Double?) {
        context.insert(Entry(kcal: kcal, proteinGrams: grams))
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            saveFailed = true
        }
    }
}
