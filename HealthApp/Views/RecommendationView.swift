import SwiftUI
import SwiftData

struct RecommendationView: View {
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted == true },
        sort: \WorkoutSession.date,
        order: .reverse
    ) private var completedSessions: [WorkoutSession]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    recommendationCard
                    recentHistoryCard
                }
                .padding()
            }
            .navigationTitle("오늘의 추천")
        }
    }

    private var recommendation: WorkoutRecommendation {
        WorkoutRecommendation.generate(from: completedSessions)
    }

    private var recommendationCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "star.fill")
                .font(.system(size: 40))
                .foregroundStyle(.yellow)

            Text("오늘 추천 운동")
                .font(.title2)
                .fontWeight(.bold)

            if recommendation.recommendedGroups.isEmpty {
                Text("운동 기록을 쌓으면\n맞춤 추천을 받을 수 있어요!")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(recommendation.recommendedGroups, id: \.self) { group in
                        HStack {
                            Image(systemName: group.icon)
                                .frame(width: 30)
                            Text(group.rawValue)
                                .font(.headline)
                            Spacer()
                            Text(recommendation.reason(for: group))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }

            if let lastWorkout = completedSessions.first {
                Text("마지막 운동: \(lastWorkout.dateString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }

    private var recentHistoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("최근 7일 운동 현황")
                .font(.headline)

            let last7Days = recentMuscleGroupDays()

            if last7Days.isEmpty {
                Text("최근 7일간 운동 기록이 없습니다")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                ForEach(MuscleGroup.allCases) { group in
                    let daysSince = daysSinceLastWorked(group)
                    HStack {
                        Image(systemName: group.icon)
                            .frame(width: 24)
                            .foregroundStyle(.blue)
                        Text(group.rawValue)
                            .font(.subheadline)
                        Spacer()
                        if let days = daysSince {
                            Text(days == 0 ? "오늘" : "\(days)일 전")
                                .font(.caption)
                                .foregroundStyle(days >= 4 ? .red : .secondary)
                        } else {
                            Text("기록 없음")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }

    private func recentMuscleGroupDays() -> [String: Int] {
        var result: [String: Int] = [:]
        let calendar = Calendar.current

        for session in completedSessions {
            let days = calendar.dateComponents([.day], from: session.date, to: .now).day ?? 0
            if days > 7 { break }

            for exercise in session.exercises {
                if result[exercise.muscleGroup] == nil || (result[exercise.muscleGroup] ?? 0) > days {
                    result[exercise.muscleGroup] = days
                }
            }
        }
        return result
    }

    private func daysSinceLastWorked(_ group: MuscleGroup) -> Int? {
        let calendar = Calendar.current
        for session in completedSessions {
            if session.exercises.contains(where: { $0.muscleGroup == group.rawValue }) {
                return calendar.dateComponents([.day], from: session.date, to: .now).day
            }
        }
        return nil
    }
}

#Preview("기록 없음") {
    RecommendationView()
        .modelContainer(for: [WorkoutSession.self, ExerciseRecord.self, SetRecord.self], inMemory: true)
}

#Preview("추천 있음") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: WorkoutSession.self, ExerciseRecord.self, SetRecord.self, configurations: config)

    // 3일 전 가슴 운동
    let session1 = WorkoutSession(date: Calendar.current.date(byAdding: .day, value: -3, to: .now)!, isCompleted: true)
    let ex1 = ExerciseRecord(exerciseName: "벤치프레스", muscleGroup: "가슴", order: 0)
    ex1.sets = [SetRecord(setNumber: 1, weight: 80, reps: 10)]
    session1.exercises = [ex1]

    // 1일 전 등 운동
    let session2 = WorkoutSession(date: Calendar.current.date(byAdding: .day, value: -1, to: .now)!, isCompleted: true)
    let ex2 = ExerciseRecord(exerciseName: "데드리프트", muscleGroup: "등", order: 0)
    ex2.sets = [SetRecord(setNumber: 1, weight: 100, reps: 8)]
    session2.exercises = [ex2]

    container.mainContext.insert(session1)
    container.mainContext.insert(session2)

    return RecommendationView()
        .modelContainer(container)
}

// MARK: - Recommendation Engine
struct WorkoutRecommendation {
    let recommendedGroups: [MuscleGroup]
    private let reasons: [MuscleGroup: String]

    func reason(for group: MuscleGroup) -> String {
        reasons[group] ?? ""
    }

    static func generate(from sessions: [WorkoutSession]) -> WorkoutRecommendation {
        guard !sessions.isEmpty else {
            return WorkoutRecommendation(
                recommendedGroups: [.chest, .back, .legs],
                reasons: [
                    .chest: "시작해보세요!",
                    .back: "시작해보세요!",
                    .legs: "시작해보세요!"
                ]
            )
        }

        let calendar = Calendar.current
        var lastWorkedDays: [MuscleGroup: Int] = [:]

        // Calculate days since each muscle group was last worked
        for session in sessions {
            let days = calendar.dateComponents([.day], from: session.date, to: .now).day ?? 0
            for exercise in session.exercises {
                if let group = MuscleGroup.allCases.first(where: { $0.rawValue == exercise.muscleGroup }) {
                    if lastWorkedDays[group] == nil {
                        lastWorkedDays[group] = days
                    }
                }
            }
        }

        var recommendations: [(MuscleGroup, String, Int)] = []

        for group in MuscleGroup.allCases {
            if let days = lastWorkedDays[group] {
                if days >= 4 {
                    recommendations.append((group, "\(days)일 쉬었어요", days))
                } else if days >= 2 {
                    recommendations.append((group, "회복 완료", days))
                }
                // days < 2: recently worked, skip
            } else {
                // Never worked this muscle group
                recommendations.append((group, "아직 안 해봤어요", 100))
            }
        }

        // Sort by priority: longest rest first
        recommendations.sort { $0.2 > $1.2 }

        // Pick top 3
        let top = Array(recommendations.prefix(3))

        return WorkoutRecommendation(
            recommendedGroups: top.map(\.0),
            reasons: Dictionary(uniqueKeysWithValues: top.map { ($0.0, $0.1) })
        )
    }
}
