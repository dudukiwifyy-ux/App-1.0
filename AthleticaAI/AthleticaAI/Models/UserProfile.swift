import Foundation
import SwiftData

enum Sex: String, Codable, CaseIterable, Identifiable {
    case male, female, other, preferNot
    var id: String { rawValue }
    var label: String {
        switch self {
        case .male: return "Masculino"
        case .female: return "Feminino"
        case .other: return "Outro"
        case .preferNot: return "Prefiro não informar"
        }
    }
}

enum FitnessGoal: String, Codable, CaseIterable, Identifiable {
    case hypertrophy, fatLoss, strength, endurance, generalFitness, athletic, weightGain, maintenance
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hypertrophy: return "Hipertrofia muscular"
        case .fatLoss: return "Emagrecimento"
        case .strength: return "Força"
        case .endurance: return "Resistência muscular"
        case .generalFitness: return "Condicionamento geral"
        case .athletic: return "Performance atlética"
        case .weightGain: return "Ganho de peso"
        case .maintenance: return "Manutenção do peso"
        }
    }
    var icon: String {
        switch self {
        case .hypertrophy: return "figure.strengthtraining.traditional"
        case .fatLoss: return "flame.fill"
        case .strength: return "bolt.fill"
        case .endurance: return "timer"
        case .generalFitness: return "heart.fill"
        case .athletic: return "figure.run"
        case .weightGain: return "plus.circle.fill"
        case .maintenance: return "equal.circle.fill"
        }
    }
}

enum ExperienceLevel: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate, advanced
    var id: String { rawValue }
    var label: String {
        switch self {
        case .beginner: return "Iniciante"
        case .intermediate: return "Intermediário"
        case .advanced: return "Avançado"
        }
    }
    var description: String {
        switch self {
        case .beginner: return "Até 1 ano de treino consistente"
        case .intermediate: return "1 a 3 anos de treino"
        case .advanced: return "Mais de 3 anos de treino"
        }
    }
}

enum TrainingLocation: String, Codable, CaseIterable, Identifiable {
    case gym, home
    var id: String { rawValue }
    var label: String {
        switch self {
        case .gym: return "Academia"
        case .home: return "Em casa"
        }
    }
}

enum SplitPreference: String, Codable, CaseIterable, Identifiable {
    case pushPullLegs, upperLower, fullBody, aiRecommended
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pushPullLegs: return "Push/Pull/Legs"
        case .upperLower: return "Superior/Inferior"
        case .fullBody: return "Full Body"
        case .aiRecommended: return "Recomendado pela IA"
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable {
    case barbell, dumbbells, machines, cables, kettlebell, bodyweight, pullupBar, bands, bench
    var id: String { rawValue }
    var label: String {
        switch self {
        case .barbell: return "Barra e anilhas"
        case .dumbbells: return "Halteres"
        case .machines: return "Máquinas"
        case .cables: return "Cabos e polias"
        case .kettlebell: return "Kettlebell"
        case .bodyweight: return "Peso corporal"
        case .pullupBar: return "Barra fixa"
        case .bands: return "Elásticos"
        case .bench: return "Banco"
        }
    }
}

enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest, back, shoulders, biceps, triceps, quadriceps, hamstrings, glutes, calves, abs, forearms
    var id: String { rawValue }
    var label: String {
        switch self {
        case .chest: return "Peito"
        case .back: return "Costas"
        case .shoulders: return "Ombros"
        case .biceps: return "Bíceps"
        case .triceps: return "Tríceps"
        case .quadriceps: return "Quadríceps"
        case .hamstrings: return "Posteriores"
        case .glutes: return "Glúteos"
        case .calves: return "Panturrilhas"
        case .abs: return "Abdômen"
        case .forearms: return "Antebraços"
        }
    }
    var icon: String {
        switch self {
        case .chest: return "figure.strengthtraining.traditional"
        case .back: return "figure.rower"
        case .shoulders: return "figure.boxing"
        case .biceps: return "arm.flex"
        case .triceps: return "arm.flex"
        case .quadriceps: return "figure.step.training"
        case .hamstrings: return "figure.walk"
        case .glutes: return "figure.cooldown"
        case .calves: return "figure.run"
        case .abs: return "circle.grid.cross"
        case .forearms: return "hand.raised.fill"
        }
    }
}

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var age: Int
    var heightCm: Int
    var weightKg: Double
    var sexRaw: String
    var goalRaw: String
    var experienceRaw: String
    var trainingDaysPerWeek: Int
    var sessionDurationMin: Int
    var locationRaw: String
    var equipmentRaw: [String]
    var splitPreferenceRaw: String
    var limitations: String
    var priorityMusclesRaw: [String]
    var avoidExercises: String
    var favoriteExerciseTypes: String
    var recoveryDaysRaw: [Int]
    var onboardingCompleted: Bool
    var createdAt: Date
    var updatedAt: Date

    init(name: String = "", age: Int = 25, heightCm: Int = 170, weightKg: Double = 70, sex: Sex = .preferNot,
         goal: FitnessGoal = .hypertrophy, experience: ExperienceLevel = .beginner, trainingDaysPerWeek: Int = 4,
         sessionDurationMin: Int = 60, location: TrainingLocation = .gym, equipment: [Equipment] = Equipment.allCases,
         splitPreference: SplitPreference = .aiRecommended, limitations: String = "", priorityMuscles: [MuscleGroup] = [],
         avoidExercises: String = "", favoriteExerciseTypes: String = "", recoveryDays: [Int] = [1], onboardingCompleted: Bool = false) {
        self.id = UUID()
        self.name = name
        self.age = age
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.sexRaw = sex.rawValue
        self.goalRaw = goal.rawValue
        self.experienceRaw = experience.rawValue
        self.trainingDaysPerWeek = trainingDaysPerWeek
        self.sessionDurationMin = sessionDurationMin
        self.locationRaw = location.rawValue
        self.equipmentRaw = equipment.map { $0.rawValue }
        self.splitPreferenceRaw = splitPreference.rawValue
        self.limitations = limitations
        self.priorityMusclesRaw = priorityMuscles.map { $0.rawValue }
        self.avoidExercises = avoidExercises
        self.favoriteExerciseTypes = favoriteExerciseTypes
        self.recoveryDaysRaw = recoveryDays
        self.onboardingCompleted = onboardingCompleted
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var sex: Sex { get { Sex(rawValue: sexRaw) ?? .preferNot } set { sexRaw = newValue.rawValue } }
    var goal: FitnessGoal { get { FitnessGoal(rawValue: goalRaw) ?? .hypertrophy } set { goalRaw = newValue.rawValue } }
    var experience: ExperienceLevel { get { ExperienceLevel(rawValue: experienceRaw) ?? .beginner } set { experienceRaw = newValue.rawValue } }
    var location: TrainingLocation { get { TrainingLocation(rawValue: locationRaw) ?? .gym } set { locationRaw = newValue.rawValue } }
    var splitPreference: SplitPreference { get { SplitPreference(rawValue: splitPreferenceRaw) ?? .aiRecommended } set { splitPreferenceRaw = newValue.rawValue } }
    var equipment: [Equipment] { get { equipmentRaw.compactMap { Equipment(rawValue: $0) } } set { equipmentRaw = newValue.map { $0.rawValue } } }
    var priorityMuscles: [MuscleGroup] { get { priorityMusclesRaw.compactMap { MuscleGroup(rawValue: $0) } } set { priorityMusclesRaw = newValue.map { $0.rawValue } } }

    var bmi: Double {
        let h = Double(heightCm) / 100.0
        guard h > 0 else { return 0 }
        return weightKg / (h * h)
    }

    var isMinor: Bool { age < 18 }
}
