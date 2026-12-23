import Foundation
import SwiftUI
import SwiftData
import Combine

@MainActor
final class AppStore: ObservableObject {
    @Published var isGeneratingPlan = false
    @Published var isAssistantThinking = false
    @Published var assistantMessages: [ChatMessage] = []
    @Published var bannerMessage: String? = nil
    @Published var showBanner = false

    func bootstrapIfNeeded(profile: UserProfile?, plan: SavedWorkoutPlan?, context: ModelContext) {
        guard let profile, profile.onboardingCompleted else { return }
        if plan == nil {
            regeneratePlan(profile: profile, sessions: fetchSessions(context: context), weights: fetchWeights(context: context), context: context, reason: "Plano inicial")
        }
        if assistantMessages.isEmpty {
            let name = profile.name.split(separator: " ").first.map(String.init) ?? "atleta"
            assistantMessages = [ChatMessage(role: "assistant", content: "Olá, \(name)! Sou seu assistente da Athletica AI. Posso ajustar seu treino, sugerir substituições, reorganizar sua semana e analisar seu progresso com base nos seus dados. Como posso ajudar hoje?")]
        }
    }

    func regeneratePlan(profile: UserProfile, sessions: [WorkoutSessionRecord], weights: [BodyWeightEntry], context: ModelContext, reason: String? = nil) {
        isGeneratingPlan = true
        // Run generation (fast, but keep UX smooth)
        let ctx = WorkoutGenerator.GenerationContext(profile: profile, recentSessions: sessions, weightHistory: weights)
        let payload = WorkoutGenerator.generatePlan(context: ctx)
        // deactivate old plans
        let descriptor = FetchDescriptor<SavedWorkoutPlan>(predicate: #Predicate { $0.isActive == true })
        if let existing = try? context.fetch(descriptor) {
            for p in existing { p.isActive = false }
        }
        let saved = SavedWorkoutPlan(payload: payload, isActive: true)
        context.insert(saved)
        try? context.save()
        isGeneratingPlan = false
        if let reason { notify(reason) }
    }

    func applyAssistantAction(_ action: AssistantAction, profile: UserProfile, plan: SavedWorkoutPlan?, sessions: [WorkoutSessionRecord], weights: [BodyWeightEntry], context: ModelContext) {
        switch action {
        case .none:
            break
        case .regeneratePlan, .reorganizeWeek, .missedWorkout:
            regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: context, reason: "Plano atualizado com sucesso.")
        case .replaceExercise:
            // regeneration gives a fresh balanced plan; for a targeted replace we regenerate too
            regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: context, reason: "Plano atualizado. Você também pode substituir exercícios direto na tela do treino.")
        case .prioritizeMuscle(let muscle):
            if !profile.priorityMuscles.contains(muscle) {
                profile.priorityMuscles.append(muscle)
                profile.updatedAt = Date()
                try? context.save()
            }
            regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: context, reason: "Prioridade aplicada: \(muscle.label).")
        case .updateGoal(let goal):
            profile.goal = goal
            profile.updatedAt = Date()
            try? context.save()
            regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: context, reason: "Objetivo atualizado para \(goal.label).")
        }
    }

    func sendAssistantMessage(_ text: String, profile: UserProfile?, plan: SavedWorkoutPlan?, sessions: [WorkoutSessionRecord], weights: [BodyWeightEntry], context: ModelContext) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        assistantMessages.append(ChatMessage(role: "user", content: trimmed))
        isAssistantThinking = true
        let payload = plan?.payload
        Task {
            let reply = await AIService.shared.reply(to: trimmed, profile: profile, plan: payload, sessions: sessions)
            await MainActor.run {
                self.assistantMessages.append(ChatMessage(role: "assistant", content: reply.message))
                self.isAssistantThinking = false
                // store action hint as a message metadata? simpler: auto-apply certain actions when explicit
                // We'll expose pending action via lastAction; but simpler to handle in view.
                self.pendingAction = reply.action
            }
        }
    }

    @Published var pendingAction: AssistantAction = .none

    var pendingActionDescription: String? {
        switch pendingAction {
        case .none: return nil
        case .regeneratePlan: return "Posso gerar um novo plano personalizado agora."
        case .replaceExercise(let name): return "Posso atualizar seu plano para facilitar a substituição de \(name)."
        case .prioritizeMuscle(let m): return "Aplicar prioridade para \(m.label) e regenerar o plano."
        case .updateGoal(let g): return "Atualizar objetivo para \(g.label) e regenerar o plano."
        case .missedWorkout: return "Reorganizar a semana após a falta no treino."
        case .reorganizeWeek: return "Reorganizar sua semana de treinos."
        }
    }

    func consumePendingAction(profile: UserProfile?, plan: SavedWorkoutPlan?, sessions: [WorkoutSessionRecord], weights: [BodyWeightEntry], context: ModelContext) {
        guard let profile else { pendingAction = .none; return }
        let action = pendingAction
        pendingAction = .none
        applyAssistantAction(action, profile: profile, plan: plan, sessions: sessions, weights: weights, context: context)
    }

    func saveSession(payload: WorkoutSessionPayload, profile: UserProfile?, context: ModelContext) {
        let record = WorkoutSessionRecord(payload: payload, completed: true)
        context.insert(record)
        // Update PRs
        for entry in payload.entries {
            for set in entry.sets where set.completed && set.weightKg > 0 {
                let pr = PersonalRecordEntry(exerciseId: entry.exerciseId, exerciseName: entry.name, weightKg: set.weightKg, reps: set.reps, date: payload.date)
                context.insert(pr)
            }
        }
        // Update body weight reference? no, only when user logs
        // Save a weight snapshot occasionally
        if let profile {
            // update profile weight history only if different day? keep simple
            profile.updatedAt = Date()
        }
        try? context.save()
        notify("Treino concluído e salvo no histórico.")
    }

    func logWeight(_ kg: Double, profile: UserProfile?, context: ModelContext) {
        let entry = BodyWeightEntry(date: Date(), weightKg: kg)
        context.insert(entry)
        if let profile { profile.weightKg = kg; profile.updatedAt = Date() }
        try? context.save()
        notify("Peso atualizado.")
    }

    func notify(_ message: String) {
        bannerMessage = message
        showBanner = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            if self?.bannerMessage == message { self?.showBanner = false }
        }
    }

    func fetchSessions(context: ModelContext) -> [WorkoutSessionRecord] {
        (try? context.fetch(FetchDescriptor<WorkoutSessionRecord>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
    }
    func fetchWeights(context: ModelContext) -> [BodyWeightEntry] {
        (try? context.fetch(FetchDescriptor<BodyWeightEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
    }
}
