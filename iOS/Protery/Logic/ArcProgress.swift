import Foundation

/// One half of the ring: how far it is filled, how far the red overflow has
/// gone on top of it, and what is left to say in the middle.
///
/// The arc fills from the bottom to the top at 100% of the goal. Past the goal
/// it does not grow — a second, red arc starts from the bottom again over the
/// full one, so twice the goal is a fully red half and "over" is visible at a
/// glance. Beyond twice the goal the red half simply stays full.
struct ArcProgress: Equatable {
    /// 0...1 — the coloured arc.
    let fill: Double
    /// 0...1 — the red arc drawn over the full one.
    let overflow: Double
    /// Goal minus total, rounded to a whole number the way it is shown.
    /// Negative when over.
    let remaining: Int

    /// A goal of zero or less means there is no goal yet: nothing is drawn and
    /// nothing is "over".
    init(total: Double, goal: Double) {
        guard goal > 0 else {
            fill = 0
            overflow = 0
            remaining = 0
            return
        }
        let ratio = max(total, 0) / goal
        fill = min(ratio, 1)
        overflow = min(max(ratio - 1, 0), 1)
        remaining = Int((goal - max(total, 0)).rounded())
    }

    /// Decided on the rounded number, so the ring never says "+0 over".
    var isOver: Bool { remaining < 0 }
}
