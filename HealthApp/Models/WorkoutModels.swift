import Foundation
import SwiftData

@Model
final class WorkoutSession {
    var date: Date
    var isCompleted: Bool
    @Relationship(deleteRule: .cascade) var exercises: [ExerciseRecord]

    init(date: Date = .now, isCompleted: Bool = false, exercises: [ExerciseRecord] = []) {
        self.date = date
        self.isCompleted = isCompleted
        self.exercises = exercises
    }

    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy년 M월 d일 (E)"
        formatter.locale = Locale(identifier: "ko_KR")
        return formatter.string(from: date)
    }

    var muscleGroupsSummary: String {
        let groups = Set(exercises.map { $0.muscleGroup })
        return groups.joined(separator: ", ")
    }

    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }
}

@Model
final class ExerciseRecord {
    var exerciseName: String
    var muscleGroup: String
    var order: Int
    @Relationship(deleteRule: .cascade) var sets: [SetRecord]
    var session: WorkoutSession?

    init(exerciseName: String, muscleGroup: String, order: Int = 0, sets: [SetRecord] = []) {
        self.exerciseName = exerciseName
        self.muscleGroup = muscleGroup
        self.order = order
        self.sets = sets
    }

    var sortedSets: [SetRecord] {
        sets.sorted { $0.setNumber < $1.setNumber }
    }
}

@Model
final class SetRecord {
    var setNumber: Int
    var weight: Double
    var reps: Int
    var exercise: ExerciseRecord?

    init(setNumber: Int, weight: Double = 0, reps: Int = 0) {
        self.setNumber = setNumber
        self.weight = weight
        self.reps = reps
    }
}
