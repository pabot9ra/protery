import SwiftUI

struct TodayView: View {
    private static let calorieGoal = 2_000
    private static let proteinGoal = 160
    private let sampleCalories = 1_380.0
    private let sampleProtein = 112.0

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            IntakeRing(
                calories: ArcProgress(total: sampleCalories, goal: Double(Self.calorieGoal)),
                protein: ArcProgress(total: sampleProtein, goal: Double(Self.proteinGoal))
            )
            .frame(maxWidth: 340)
            .padding(.horizontal, 24)
            Text("Goal \(Self.calorieGoal.formatted(.number)) kcal · \(Self.proteinGoal.formatted(.number)) g")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
    }
}
