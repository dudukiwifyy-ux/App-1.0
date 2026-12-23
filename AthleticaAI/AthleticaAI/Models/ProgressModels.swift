import Foundation
import SwiftData

@Model
final class BodyWeightEntry {
    var id: UUID
    var date: Date
    var weightKg: Double
    var note: String

    init(date: Date = Date(), weightKg: Double, note: String = "") {
        self.id = UUID()
        self.date = date
        self.weightKg = weightKg
        self.note = note
    }
}

@Model
final class PersonalRecordEntry {
    var id: UUID
    var exerciseId: String
    var exerciseName: String
    var weightKg: Double
    var reps: Int
    var date: Date
    var estimated1RM: Double

    init(exerciseId: String, exerciseName: String, weightKg: Double, reps: Int, date: Date = Date()) {
        self.id = UUID()
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.weightKg = weightKg
        self.reps = reps
        self.date = date
        // Epley formula
        self.estimated1RM = reps > 1 ? weightKg * (1.0 + Double(reps) / 30.0) : weightKg
    }
}

@Model
final class ChatMessageRecord {
    var id: UUID
    var role: String // "user" | "assistant" | "system"
    var content: String
    var createdAt: Date

    init(role: String, content: String, createdAt: Date = Date()) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

struct WeeklyVolumePoint: Identifiable {
    let id = UUID()
    let label: String
    let volume: Double
    let sessions: Int
}

struct StrengthPoint: Identifiable {
    let id = UUID()
    let date: Date
    let weightKg: Double
    let reps: Int
}
