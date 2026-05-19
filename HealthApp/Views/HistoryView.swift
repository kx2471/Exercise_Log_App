import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted == true },
        sort: \WorkoutSession.date,
        order: .reverse
    ) private var completedSessions: [WorkoutSession]

    private static let weekCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Monday
        cal.minimumDaysInFirstWeek = 4
        cal.locale = Locale(identifier: "ko_KR")
        return cal
    }()

    private var weekGroups: [WeekGroup] {
        let calendar = Self.weekCalendar
        let grouped = Dictionary(grouping: completedSessions) { session -> Date in
            calendar.dateInterval(of: .weekOfYear, for: session.date)?.start ?? session.date
        }
        return grouped
            .map { WeekGroup(weekStart: $0.key, sessions: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.weekStart > $1.weekStart }
    }

    var body: some View {
        NavigationStack {
            Group {
                if completedSessions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 60))
                            .foregroundStyle(.secondary)
                        Text("아직 완료된 운동 기록이 없습니다")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    List {
                        ForEach(weekGroups) { week in
                            NavigationLink(destination: WeekDetailView(week: week)) {
                                WeekRowView(week: week)
                            }
                        }
                    }
                }
            }
            .navigationTitle("운동 기록")
        }
    }
}

struct WeekGroup: Identifiable {
    let weekStart: Date
    let sessions: [WorkoutSession]

    var id: Date { weekStart }

    var weekEnd: Date {
        Calendar.current.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
    }

    var title: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일"
        return "\(formatter.string(from: weekStart)) ~ \(formatter.string(from: weekEnd))"
    }

    var totalSets: Int {
        sessions.reduce(0) { $0 + $1.totalSets }
    }

    var muscleGroups: [String] {
        Array(Set(sessions.flatMap { $0.exercises.map(\.muscleGroup) })).sorted()
    }
}

struct WeekRowView: View {
    let week: WeekGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(week.title)
                .font(.headline)

            HStack(spacing: 6) {
                ForEach(week.muscleGroups, id: \.self) { group in
                    Text(group)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(.blue.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            Text("\(week.sessions.count)일 운동 · \(week.totalSets)세트")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Week Detail View (day list)

struct WeekDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let week: WeekGroup

    @State private var sessionToDelete: WorkoutSession?

    var body: some View {
        List {
            ForEach(week.sessions) { session in
                NavigationLink(destination: SessionDetailView(session: session)) {
                    DayRowView(session: session)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        sessionToDelete = session
                    } label: {
                        Label("삭제", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(week.title)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "이 날 기록을 삭제할까요?",
            isPresented: Binding(
                get: { sessionToDelete != nil },
                set: { if !$0 { sessionToDelete = nil } }
            ),
            titleVisibility: .visible,
            presenting: sessionToDelete
        ) { session in
            Button("삭제", role: .destructive) {
                modelContext.delete(session)
                try? modelContext.save()
                sessionToDelete = nil
            }
            Button("취소", role: .cancel) {}
        } message: { session in
            Text("\(session.dateString) 기록이 영구적으로 삭제됩니다.")
        }
    }
}

struct DayRowView: View {
    let session: WorkoutSession

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(session.dateString)
                .font(.headline)

            HStack(spacing: 6) {
                ForEach(Array(Set(session.exercises.map(\.muscleGroup))).sorted(), id: \.self) { group in
                    Text(group)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(.blue.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            Text("\(session.exercises.count)종목 · \(session.totalSets)세트")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Session Detail View (editable)

struct SessionDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: WorkoutSession

    @State private var exerciseToDelete: ExerciseRecord?

    var body: some View {
        List {
            ForEach(session.exercises.sorted(by: { $0.order < $1.order })) { exercise in
                EditableExerciseSection(exercise: exercise) {
                    exerciseToDelete = exercise
                }
            }
        }
        .navigationTitle(session.dateString)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "이 종목을 삭제할까요?",
            isPresented: Binding(
                get: { exerciseToDelete != nil },
                set: { if !$0 { exerciseToDelete = nil } }
            ),
            titleVisibility: .visible,
            presenting: exerciseToDelete
        ) { exercise in
            Button("삭제", role: .destructive) {
                modelContext.delete(exercise)
                try? modelContext.save()
                exerciseToDelete = nil
            }
            Button("취소", role: .cancel) {}
        } message: { exercise in
            Text("\(exercise.exerciseName) 종목과 모든 세트가 삭제됩니다.")
        }
    }
}

struct EditableExerciseSection: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var exercise: ExerciseRecord
    let onDelete: () -> Void

    var body: some View {
        DisclosureGroup {
            ForEach(exercise.sortedSets) { set in
                SetRowView(set: set)
            }
            .onDelete(perform: deleteSet)

            Button(action: addSet) {
                Label("세트 추가", systemImage: "plus")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }
        } label: {
            HStack {
                Text(exercise.muscleGroup)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.blue.opacity(0.15))
                    .clipShape(Capsule())
                Text(exercise.exerciseName)
                    .fontWeight(.semibold)
                Spacer()
                Text("\(exercise.sets.count)세트")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("\(exercise.exerciseName) 삭제")
            }
        }
    }

    private func addSet() {
        let newSetNumber = (exercise.sets.map(\.setNumber).max() ?? 0) + 1
        let lastSet = exercise.sortedSets.last
        let newSet = SetRecord(
            setNumber: newSetNumber,
            weight: lastSet?.weight ?? 0,
            reps: lastSet?.reps ?? 0
        )
        exercise.sets.append(newSet)
        try? modelContext.save()
    }

    private func deleteSet(at offsets: IndexSet) {
        let sorted = exercise.sortedSets
        for index in offsets {
            modelContext.delete(sorted[index])
        }
        try? modelContext.save()
    }
}

#Preview("기록 없음") {
    HistoryView()
        .modelContainer(for: [WorkoutSession.self, ExerciseRecord.self, SetRecord.self], inMemory: true)
}

#Preview("기록 있음") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: WorkoutSession.self, ExerciseRecord.self, SetRecord.self, configurations: config)

    let session = WorkoutSession(date: .now, isCompleted: true)
    let exercise1 = ExerciseRecord(exerciseName: "벤치프레스", muscleGroup: "가슴", order: 0)
    exercise1.sets = [
        SetRecord(setNumber: 1, weight: 60, reps: 12),
        SetRecord(setNumber: 2, weight: 70, reps: 10),
        SetRecord(setNumber: 3, weight: 80, reps: 8)
    ]
    let exercise2 = ExerciseRecord(exerciseName: "덤벨 플라이", muscleGroup: "가슴", order: 1)
    exercise2.sets = [
        SetRecord(setNumber: 1, weight: 14, reps: 15),
        SetRecord(setNumber: 2, weight: 16, reps: 12)
    ]
    session.exercises = [exercise1, exercise2]
    container.mainContext.insert(session)

    return HistoryView()
        .modelContainer(container)
}
