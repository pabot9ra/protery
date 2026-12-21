import SwiftData
import SwiftUI

@main
struct ProteryApp: App {
    var body: some Scene {
        WindowGroup {
            TodayView()
        }
        .modelContainer(for: Entry.self)
    }
}
