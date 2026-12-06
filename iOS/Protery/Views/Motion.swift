import SwiftUI

/// Every animation curve in the app. A literal duration in a view is a bug:
/// it drifts from the rest and forgets Reduce Motion.
enum Motion {
    /// The ring filling or emptying. Slow enough to be watched — it is the
    /// thing people open the app to see move — and settling without bounce,
    /// because an arc that overshoots its goal reads as "over".
    static let fill = Animation.smooth(duration: 0.9)
    /// How long the first fill waits after launch, so it is not over before
    /// the system's launch zoom has finished revealing the screen.
    static let afterLaunch: Duration = .milliseconds(350)
}

/// `withAnimation`, unless the person has Reduce Motion on. Animate the
/// mutation, not a view, when one change moves several views.
@MainActor
func withMotion(_ animation: Animation, _ body: () -> Void) {
    if UIAccessibility.isReduceMotionEnabled {
        body()
    } else {
        withAnimation(animation, body)
    }
}

extension View {
    /// Applies `animation` unless the person has Reduce Motion on.
    func motion<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }
}

private struct MotionModifier<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation
    let value: V

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}
