import SwiftUI
import SwiftData

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var name: String = ""
    @State private var age: Int = 25
    @State private var height: Int = 170
    @State private var weight: Double = 70
    @State private var sex: Sex = .preferNot
    @State private var goal: FitnessGoal = .hypertrophy
    @State private var experience: ExperienceLevel = .beginner
    @State private var days: Int = 4
    @State private var duration: Int = 60
    @State private var location: TrainingLocation = .gym
    @State private var equipment: Set<Equipment> = []
    @State private var split: SplitPreference = .aiRecommended
    @State private var limitations: String = ""
    @State private var avoid: String = ""
    @State private var priority: Set<MuscleGroup> = []

    var body: some View {
        Form {
            Section("Informações pessoais") {
                TextField("Nome", text: $name)
                Stepper("Idade: \(age) anos", value: $age, in: 13...80)
                Stepper("Altura: \(height) cm", value: $height, in: 130...220)
                HStack { Text("Peso"); Spacer(); TextField("kg", value: $weight, format: .number.locale(Locale(identifier: "pt_BR"))).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80) }
                Picker("Sexo", selection: $sex) { ForEach(Sex.allCases) { s in Text(s.label).tag(s) } }
            }
            Section("Objetivo e nível") {
                Picker("Objetivo", selection: $goal) { ForEach(FitnessGoal.allCases) { g in Text(g.label).tag(g) } }
                Picker("Nível", selection: $experience) { ForEach(ExperienceLevel.allCases) { e in Text(e.label).tag(e) } }
            }
            Section("Rotina") {
                Stepper("Dias por semana: \(days)", value: $days, in: 2...6)
                Stepper("Duração: \(duration) min", value: $duration, in: 30...120, step: 5)
                Picker("Local", selection: $location) { ForEach(TrainingLocation.allCases) { l in Text(l.label).tag(l) } }
                Picker("Divisão", selection: $split) { ForEach(SplitPreference.allCases) { s in Text(s.label).tag(s) } }
            }
            Section("Equipamentos") {
                ForEach(Equipment.allCases) { eq in
                    Toggle(eq.label, isOn: Binding(get: { equipment.contains(eq) }, set: { v in if v { equipment.insert(eq) } else { equipment.remove(eq) } }))
                }
            }
            Section("Prioridades e restrições") {
                ForEach(MuscleGroup.allCases) { m in
                    Toggle(m.label, isOn: Binding(get: { priority.contains(m) }, set: { v in if v { priority.insert(m) } else { priority.remove(m) } }))
                }
                TextField("Limitações / lesões (opcional)", text: $limitations, axis: .vertical).lineLimit(2...4)
                TextField("Exercícios a evitar (opcional)", text: $avoid, axis: .vertical).lineLimit(2...4)
            }
            Section {
                Button("Salvar e regenerar plano") { save(regenerate: true) }
                    .foregroundColor(.appAccent)
                Button("Salvar sem regenerar") { save(regenerate: false) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBackground)
        .navigationTitle("Editar perfil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Cancelar") { dismiss() }.foregroundColor(.appTextSecondary) }
        }
        .onAppear { load() }
    }

    private func load() {
        name = profile.name; age = profile.age; height = profile.heightCm; weight = profile.weightKg
        sex = profile.sex; goal = profile.goal; experience = profile.experience; days = profile.trainingDaysPerWeek
        duration = profile.sessionDurationMin; location = profile.location; equipment = Set(profile.equipment)
        split = profile.splitPreference; limitations = profile.limitations; avoid = profile.avoidExercises
        priority = Set(profile.priorityMuscles)
    }

    private func save(regenerate: Bool) {
        profile.name = name.trimmingCharacters(in: .whitespaces)
        profile.age = age; profile.heightCm = height; profile.weightKg = weight
        profile.sex = sex; profile.goal = goal; profile.experience = experience
        profile.trainingDaysPerWeek = days; profile.sessionDurationMin = duration
        profile.location = location; profile.equipment = Array(equipment)
        profile.splitPreference = split; profile.limitations = limitations
        profile.avoidExercises = avoid; profile.priorityMuscles = Array(priority)
        profile.updatedAt = Date()
        try? modelContext.save()
        if regenerate {
            store.regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: modelContext, reason: "Perfil atualizado e plano regenerado.")
        } else {
            store.notify("Perfil atualizado.")
        }
        dismiss()
    }
}
