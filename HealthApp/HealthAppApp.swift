import SwiftUI
import SwiftData

@main
struct HealthAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [WorkoutSession.self, ExerciseRecord.self, SetRecord.self])
    }
}
