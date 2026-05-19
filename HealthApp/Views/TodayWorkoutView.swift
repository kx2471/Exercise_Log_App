import SwiftUI
import SwiftData

struct TodayWorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<WorkoutSession> { session in
            session.isCompleted == false
        },
        sort: \WorkoutSession.date,
        order: .reverse
    ) private var activeSessions: [WorkoutSession]

    @State private var showMuscleGroupPicker = false
    @State private var currentSession: WorkoutSession?

    private var todaySession: WorkoutSession? {
        activeSessions.first { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let session = todaySession {
                    ActiveWorkoutView(session: session)
                } else {
                    StartWorkoutView(onStart: startNewSession)
                }
            }
            .navigationTitle("오늘의 운동")
        }
    }

    private func startNewSession() {
        let session = WorkoutSession()
        modelContext.insert(session)
        try? modelContext.save()
    }
}

#Preview("시작 화면") {
    TodayWorkoutView()
        .modelContainer(for: [WorkoutSession.self, ExerciseRecord.self, SetRecord.self], inMemory: true)
}

#Preview("운동 중") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: WorkoutSession.self, ExerciseRecord.self, SetRecord.self, configurations: config)

    let session = WorkoutSession()
    let exercise = ExerciseRecord(exerciseName: "벤치프레스", muscleGroup: "가슴", order: 0)
    let set1 = SetRecord(setNumber: 1, weight: 60, reps: 12)
    let set2 = SetRecord(setNumber: 2, weight: 70, reps: 10)
    let set3 = SetRecord(setNumber: 3, weight: 80, reps: 8)
    exercise.sets = [set1, set2, set3]
    session.exercises = [exercise]

    container.mainContext.insert(session)

    return TodayWorkoutView()
        .modelContainer(container)
}

// MARK: - Start Workout View
struct StartWorkoutView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 80))
                .foregroundStyle(.blue)

            Text("오늘도 화이팅! 💪")
                .font(.title2)
                .fontWeight(.semibold)

            Text("운동을 시작해볼까요?")
                .font(.body)
                .foregroundStyle(.secondary)

            Button(action: onStart) {
                Label("운동 시작", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 40)

            Spacer()
        }
    }
}

// MARK: - Active Workout View
struct ActiveWorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: WorkoutSession
    @State private var showMuscleGroupPicker = false
    @State private var showCompleteAlert = false
    @State private var exerciseToDelete: ExerciseRecord?

    var body: some View {
        List {
            if session.exercises.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Text("운동 부위를 선택해서\n운동을 추가하세요")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            }

            ForEach(session.exercises.sorted(by: { $0.order < $1.order })) { exercise in
                ExerciseSection(exercise: exercise) {
                    exerciseToDelete = exercise
                }
            }

            Section {
                Button(action: { showMuscleGroupPicker = true }) {
                    Label("운동 추가", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.blue)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("완료") {
                    showCompleteAlert = true
                }
                .fontWeight(.bold)
                .disabled(session.exercises.isEmpty)
            }
        }
        .sheet(isPresented: $showMuscleGroupPicker) {
            MuscleGroupPickerView(session: session)
        }
        .alert("운동 완료", isPresented: $showCompleteAlert) {
            Button("취소", role: .cancel) {}
            Button("완료하기") {
                session.isCompleted = true
                try? modelContext.save()
            }
        } message: {
            Text("오늘의 운동을 완료하시겠습니까?\n총 \(session.exercises.count)개 운동, \(session.totalSets)세트")
        }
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
                deleteExercise(exercise)
            }
            Button("취소", role: .cancel) {}
        } message: { exercise in
            Text("\(exercise.exerciseName)을(를) 오늘 운동에서 제거합니다.")
        }
    }

    private func deleteExercise(_ exercise: ExerciseRecord) {
        modelContext.delete(exercise)
        try? modelContext.save()
        exerciseToDelete = nil
    }
}

// MARK: - Exercise Section
struct ExerciseSection: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var exercise: ExerciseRecord
    let onDelete: () -> Void

    var body: some View {
        Section {
            ForEach(exercise.sortedSets) { set in
                SetRowView(set: set)
            }
            .onDelete(perform: deleteSet)

            Button(action: addSet) {
                Label("세트 추가", systemImage: "plus")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }
        } header: {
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
            let set = sorted[index]
            modelContext.delete(set)
        }
        try? modelContext.save()
    }
}

// MARK: - Set Row View
struct SetRowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var set: SetRecord
    @State private var weightText: String = ""
    @State private var repsText: String = ""

    var body: some View {
        HStack(spacing: 16) {
            Text("\(set.setNumber)세트")
                .font(.subheadline)
                .fontWeight(.medium)
                .frame(width: 50, alignment: .leading)

            HStack(spacing: 4) {
                TextField("0", text: $weightText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                    .onChange(of: weightText) { _, newValue in
                        set.weight = Double(newValue) ?? 0
                    }
                Text("kg")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 4) {
                TextField("0", text: $repsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 50)
                    .onChange(of: repsText) { _, newValue in
                        set.reps = Int(newValue) ?? 0
                    }
                Text("회")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .onAppear {
            weightText = set.weight > 0 ? String(format: "%.1g", set.weight) : ""
            repsText = set.reps > 0 ? "\(set.reps)" : ""
        }
    }
}
