import Foundation

struct Exercise: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    let equipment: [Equipment]
    let location: [TrainingLocation]
    let instructions: [String]
    let tips: String
    let commonMistakes: [String]
    let alternatives: [String] // exercise IDs
    let isCompound: Bool
    let difficulty: ExperienceLevel
    let contraindications: [String] // keywords like "joelho", "ombro", "lombar"

    func matches(_ query: String) -> Bool {
        let q = query.folding(options: .diacriticInsensitive, locale: .current).lowercased()
        guard !q.isEmpty else { return true }
        let hay = ([name, primaryMuscle.label] + secondaryMuscles.map { $0.label }).joined(separator: " ")
            .folding(options: .diacriticInsensitive, locale: .current).lowercased()
        return hay.contains(q)
    }
}
