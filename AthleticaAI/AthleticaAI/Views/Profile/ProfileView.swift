import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    profileHeader
                    stats
                    infoSection
                    actions
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .appScreenBackground()
            .navigationTitle("Perfil")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { SettingsView(profile: profile) } label: {
                        Image(systemName: "gearshape.fill").foregroundColor(.appAccent)
                    }
                }
            }
            .sheet(isPresented: $showEdit) {
                NavigationStack {
                    EditProfileView(profile: profile)
                }
            }
            .alert("Apagar todos os dados?", isPresented: $showDeleteConfirm) {
                Button("Apagar", role: .destructive) { deleteAllData() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Isso removerá seu perfil, histórico, plano e registros deste dispositivo.")
            }
        }
    }

    private var profileHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.appAccent.opacity(0.15)).frame(width: 72, height: 72)
                Text(String(profile.name.prefix(1)).uppercased())
                    .font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(profile.name).font(AppFont.title()).foregroundColor(.appText)
                Text("\(profile.age) anos • \(profile.heightCm) cm • \(formatDecimal(profile.weightKg, digits: 1)) kg")
                    .font(AppFont.caption()).foregroundColor(.appTextSecondary)
                Text(profile.goal.label).font(AppFont.small()).foregroundColor(.appAccent)
            }
            Spacer()
        }
        .appCard()
    }

    private var stats: some View {
        HStack(spacing: 12) {
            StatPill(icon: "dumbbell.fill", value: "\(sessions.filter{$0.completed}.count)", label: "Treinos")
            StatPill(icon: "flame.fill", value: "\(ProgressAnalyzer.currentStreak(sessions: sessions, plan: nil))", label: "Sequência")
            StatPill(icon: "chart.bar.fill", value: profile.experience.label, label: "Nível")
        }
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Seu perfil")
            infoRow("Objetivo", profile.goal.label)
            infoRow("Experiência", profile.experience.label)
            infoRow("Frequência", "\(profile.trainingDaysPerWeek) dias/semana")
            infoRow("Duração", "\(profile.sessionDurationMin) min")
            infoRow("Local", profile.location.label)
            infoRow("Divisão", profile.splitPreference.label)
            infoRow("Equipamentos", profile.equipment.isEmpty ? "Não informado" : profile.equipment.map{$0.label}.joined(separator: ", "))
            infoRow("Prioridades", profile.priorityMuscles.isEmpty ? "Nenhuma" : profile.priorityMuscles.map{$0.label}.joined(separator: ", "))
            infoRow("Limitações", profile.limitations.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Nenhuma" : profile.limitations)
        }
        .appCard()
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button { showEdit = true } label: {
                HStack { Image(systemName: "pencil"); Text("Editar perfil") }
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                store.regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: modelContext, reason: "Novo plano gerado.")
            } label: {
                HStack { Image(systemName: "arrow.triangle.2.circlepath"); Text("Gerar novo plano de treino") }
            }
            .buttonStyle(PrimaryButtonStyle(filled: false))

            Button(role: .destructive) { showDeleteConfirm = true } label: {
                HStack { Image(systemName: "trash"); Text("Apagar meus dados") }
                    .font(AppFont.bodyBold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
        }
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(k).font(AppFont.small()).foregroundColor(.appTextSecondary)
            Text(v).font(AppFont.body()).foregroundColor(.appText)
            Divider().overlay(Color.appBorder)
        }
    }

    private func deleteAllData() {
        // delete all user data models
        try? contextDeleteAll(WorkoutSessionRecord.self)
        try? contextDeleteAll(SavedWorkoutPlan.self)
        try? contextDeleteAll(BodyWeightEntry.self)
        try? contextDeleteAll(PersonalRecordEntry.self)
        try? contextDeleteAll(ChatMessageRecord.self)
        try? contextDeleteAll(UserProfile.self)
        try? modelContext.save()
        UserDefaults.standard.removeObject(forKey: "favorite_exercises")
        store.assistantMessages = []
    }

    private func contextDeleteAll<T: PersistentModel>(_ type: T.Type) {
        if let items = try? modelContext.fetch(FetchDescriptor<T>()) {
            for item in items { modelContext.delete(item) }
        }
    }
}
