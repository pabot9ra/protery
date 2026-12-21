import SwiftData
import SwiftUI

struct TodayView: View {
    private static let calorieGoal = 2_000
    private static let proteinGoal = 160

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Entry.date, order: .reverse) private var entries: [Entry]
    @State private var today = Date.now
    @State private var showsAddEntry = false
    @State private var editingEntry: Entry?
    @State private var deleteFailed = false

    var body: some View {
        let todaysEntries = Day.records(entries, on: today)
        let totals = DayTotals(entries, on: today)

        NavigationStack {
            List {
                VStack(spacing: 16) {
                    IntakeRing(
                        calories: ArcProgress(total: totals.kcal, goal: Double(Self.calorieGoal)),
                        protein: ArcProgress(total: totals.proteinGrams, goal: Double(Self.proteinGoal))
                    )
                    .frame(maxWidth: 320)
                    Text("Goal \(Self.calorieGoal.formatted(.number)) kcal · \(Self.proteinGoal.formatted(.number)) g")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)

                Section("Diary") {
                    if todaysEntries.isEmpty {
                        Text("Nothing logged today").foregroundStyle(.secondary)
                    }
                    ForEach(todaysEntries) { entry in
                        Button {
                            editingEntry = entry
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    if let foodName = entry.foodName { Text(verbatim: foodName) }
                                    Text(entry.date, format: .dateTime.hour().minute())
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let kcal = entry.kcal {
                                    Text("\(kcal.formatted(.number.precision(.fractionLength(0...1)))) kcal")
                                }
                                if let grams = entry.proteinGrams {
                                    Text("\(grams.formatted(.number.precision(.fractionLength(0...1)))) g protein")
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Edit entry")
                    }
                    .onDelete { offsets in
                        delete(offsets.map { todaysEntries[$0] })
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Today")
            .toolbar {
                Button("Add entry", systemImage: "plus") { showsAddEntry = true }
            }
            .sheet(isPresented: $showsAddEntry) { AddEntryView() }
            .sheet(item: $editingEntry) { AddEntryView(entry: $0) }
            .alert("Could not delete the entry", isPresented: $deleteFailed) {
                Button("OK", role: .cancel) {}
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = .now }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = .now }
        }
    }

    private func delete(_ entries: [Entry]) {
        entries.forEach { context.delete($0) }
        do {
            try context.save()
        } catch {
            context.rollback()
            deleteFailed = true
        }
    }
}
