import SwiftUI

/// The ring: calories on the left half, protein on the right. Each half fills
/// from the bottom up and meets the other at the top at 100% of its goal; past
/// the goal a red arc runs over it from the bottom again.
struct IntakeRing: View {
    let calories: ArcProgress
    let protein: ArcProgress

    /// The first fill runs from empty once the screen is visible.
    @State private var revealed = false

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let lineWidth = side * 0.1
            ZStack {
                half(.left, calories, color: Palette.calories, lineWidth: lineWidth)
                half(.right, protein, color: Palette.protein, lineWidth: lineWidth)
                HStack(spacing: 0) {
                    RemainingColumn(kind: .calories, progress: calories)
                    RemainingColumn(kind: .protein, progress: protein)
                }
                .padding(.horizontal, lineWidth * 1.4)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .task {
            try? await Task.sleep(for: Motion.afterLaunch)
            withMotion(Motion.fill) { revealed = true }
        }
    }

    private func half(_ side: HalfArc.Side, _ progress: ArcProgress, color: Color, lineWidth: CGFloat) -> some View {
        let arc = HalfArc(side: side)
        return ZStack {
            arc.stroke(color.opacity(0.18), lineWidth: lineWidth)
            arc.trim(from: 0, to: revealed ? progress.fill : 0)
                .stroke(color, lineWidth: lineWidth)
            arc.trim(from: 0, to: revealed ? progress.overflow : 0)
                .stroke(Palette.over, lineWidth: lineWidth)
        }
        .padding(lineWidth / 2)
        .motion(Motion.fill, value: progress)
    }
}

/// Half a circle, from the bottom up one side to the top.
struct HalfArc: Shape {
    enum Side { case left, right }
    let side: Side

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                    radius: min(rect.width, rect.height) / 2,
                    startAngle: .degrees(90),
                    endAngle: .degrees(side == .left ? 270 : -90),
                    clockwise: side == .right)
        return path
    }
}

/// What is left of one goal, or how far past it.
private struct RemainingColumn: View {
    enum Kind { case calories, protein }
    let kind: Kind
    let progress: ArcProgress

    var body: some View {
        VStack(spacing: 2) {
            Text(verbatim: number)
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(progress.isOver ? Palette.over : .primary)
            label
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(progress.isOver ? Palette.over : .secondary)
        }
        .lineLimit(2)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var number: String {
        progress.isOver
            ? (-progress.remaining).formatted(.number.sign(strategy: .always()))
            : progress.remaining.formatted(.number)
    }

    private var label: Text {
        switch (kind, progress.isOver) {
        case (.calories, false): Text("kcal left")
        case (.calories, true): Text("kcal over")
        case (.protein, false): Text("g protein left")
        case (.protein, true): Text("g protein over")
        }
    }

    private var accessibilityText: Text {
        let amount = abs(progress.remaining)
        switch (kind, progress.isOver) {
        case (.calories, false): return Text("Calories left: \(amount)")
        case (.calories, true): return Text("Calories over: \(amount)")
        case (.protein, false): return Text("Protein left, grams: \(amount)")
        case (.protein, true): return Text("Protein over, grams: \(amount)")
        }
    }
}
