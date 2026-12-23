import Foundation
import SwiftData

struct PlannedExercise: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var exerciseId: String
    var name: String
    var muscleGroup: String
    var secondaryMuscles: [String]
    var sets: Int
    var repsMin: Int
    var repsMax: Int
    var restSeconds: Int
    var rir: Int
    var suggestedLoadKg: Double?
    var instructions: String
    var tips: String
    var alternatives: [String]
    var order: Int

    var repsLabel: String { repsMin == repsMax ? "\(repsMin)" : "\(repsMin)-\(repsMax)" }
    var restLabel: String {
        if restSeconds >= 60 { let m = restSeconds / 60; let s = restSeconds % 60; return s == 0 ? "\(m) min" : "\(m) min \(s) s" }
        return "\(restSeconds) s"
    }
}

struct DayPlan: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var weekdayIndex: Int // 1=Dom ... 7=Sáb (Calendar.current)
    var shortName: String
    var title: String
    var focus: String
    var isRest: Bool
    var estimatedMinutes: Int
    var exercises: [PlannedExercise]
    var rationale: String
}

struct WorkoutPlanPayload: Codable {
    var createdAt: Date
    var goalRaw: String
    var splitName: String
    var explanation: String
    var days: [DayPlan]
}

@Model
final class SavedWorkoutPlan {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    var isActive: Bool
    var payloadData: Data

    init(payload: WorkoutPlanPayload, isActive: Bool = true) {
        self.id = UUID()
        self.createdAt = Date()
        self.updatedAt = Date()
        self.isActive = isActive
        self.payloadData = (try? JSONEncoder().encode(payload)) ?? Data()
    }

    var payload: WorkoutPlanPayload? {
        get { try? JSONDecoder().decode(WorkoutPlanPayload.self, from: payloadData) }
        set { if let newValue { payloadData = (try? JSONEncoder().encode(newValue)) ?? payloadData; updatedAt = Date() } }
    }
}

struct SetLog: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var setIndex: Int
    var reps: Int
    var weightKg: Double
    var completed: Bool
    var rir: Int?
}

struct ExerciseLogEntry: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var exerciseId: String
    var name: String
    var muscleGroup: String
    var targetSets: Int
    var targetReps: String
    var suggestedLoadKg: Double?
    var sets: [SetLog]
    var completed: Bool
    var skipped: Bool
    var notes: String
}

struct WorkoutSessionPayload: Codable {
    var date: Date
    var title: String
    var focus: String
    var plannedMinutes: Int
    var durationSeconds: Int
    var entries: [ExerciseLogEntry]
    var notes: String
}

@Model
final class WorkoutSessionRecord {
    var id: UUID
    var date: Date
    var title: String
    var focus: String
    var durationSeconds: Int
    var completed: Bool
    var totalVolumeKg: Double
    var totalSets: Int
    var totalReps: Int
    var payloadData: Data

    init(payload: WorkoutSessionPayload, completed: Bool) {
        self.id = UUID()
        self.date = payload.date
        self.title = payload.title
        self.focus = payload.focus
        self.durationSeconds = payload.durationSeconds
        self.completed = completed
        let allSets = payload.entries.flatMap { $0.sets }.filter { $0.completed }
        self.totalVolumeKg = allSets.reduce(0) { $0 + (Double($1.reps) * $1.weightKg) }
        self.totalSets = allSets.count
        self.totalReps = allSets.reduce(0) { $0 + $1.reps }
        self.payloadData = (try? JSONEncoder().encode(payload)) ?? Data()
    }

    var payload: WorkoutSessionPayload? {
        try? JSONDecoder().decode(WorkoutSessionPayload.self, from: payloadData)
    }
}
