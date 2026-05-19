import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayWorkoutView()
                .tabItem {
                    Image(systemName: "figure.strengthtraining.traditional")
                    Text("오늘의 운동")
                }
                .tag(0)

            HistoryView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("기록")
                }
                .tag(1)

            RecommendationView()
                .tabItem {
                    Image(systemName: "star.fill")
                    Text("추천")
                }
                .tag(2)
        }
        .tint(.blue)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [WorkoutSession.self, ExerciseRecord.self, SetRecord.self], inMemory: true)
}
