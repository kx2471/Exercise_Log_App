import SwiftUI
import SwiftData

struct MuscleGroupPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let session: WorkoutSession

    @State private var selectedMuscleGroup: MuscleGroup?
    @State private var selectedExercises: Set<String> = []

    var body: some View {
        NavigationStack {
            Group {
                if let muscleGroup = selectedMuscleGroup {
                    ExerciseListView(
                        muscleGroup: muscleGroup,
                        selectedExercises: $selectedExercises,
                        onBack: { selectedMuscleGroup = nil }
                    )
                } else {
                    muscleGroupGrid
                }
            }
            .navigationTitle(selectedMuscleGroup == nil ? "부위 선택" : selectedMuscleGroup!.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                }
                if selectedMuscleGroup != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("추가") {
                            addSelectedExercises()
                            dismiss()
                        }
                        .fontWeight(.bold)
                        .disabled(selectedExercises.isEmpty)
                    }
                }
            }
        }
    }

    private var muscleGroupGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            ForEach(MuscleGroup.allCases) { group in
                Button {
                    selectedMuscleGroup = group
                    selectedExercises = []
                } label: {
                    VStack(spacing: 12) {
                        Image(systemName: group.icon)
                            .font(.system(size: 36))
                            .foregroundStyle(.blue)
                        Text(group.rawValue)
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .padding()
    }

    private func addSelectedExercises() {
        guard let muscleGroup = selectedMuscleGroup else { return }
        let currentOrder = session.exercises.count

        for (index, exerciseName) in selectedExercises.sorted().enumerated() {
            let exercise = ExerciseRecord(
                exerciseName: exerciseName,
                muscleGroup: muscleGroup.rawValue,
                order: currentOrder + index
            )
            let firstSet = SetRecord(setNumber: 1)
            exercise.sets.append(firstSet)
            session.exercises.append(exercise)
        }
        try? modelContext.save()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: WorkoutSession.self, ExerciseRecord.self, SetRecord.self, configurations: config)
    let session = WorkoutSession()
    container.mainContext.insert(session)

    return MuscleGroupPickerView(session: session)
        .modelContainer(container)
}

struct ExerciseListView: View {
    let muscleGroup: MuscleGroup
    @Binding var selectedExercises: Set<String>
    let onBack: () -> Void

    var body: some View {
        List {
            ForEach(muscleGroup.exercises, id: \.self) { exercise in
                Button {
                    if selectedExercises.contains(exercise) {
                        selectedExercises.remove(exercise)
                    } else {
                        selectedExercises.insert(exercise)
                    }
                } label: {
                    HStack {
                        Text(exercise)
                            .foregroundStyle(.primary)
                        Spacer()
                        if selectedExercises.contains(exercise) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.blue)
                        } else {
                            Image(systemName: "circle")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    onBack()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("부위")
                    }
                }
            }
        }
    }
}
