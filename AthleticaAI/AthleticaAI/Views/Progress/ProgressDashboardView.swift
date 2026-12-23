import SwiftUI
import SwiftData
import Charts

struct ProgressDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var selectedExerciseId: String = "supino_reto"
    @State private var showWeightSheet = false
    @State private var newWeight: Double = 70

    private var weekly: [WeeklyVolumePoint] { ProgressAnalyzer.weeklyVolume(sessions: sessions, weeks: 8) }
    private var prs: [PersonalRecordEntry] { ProgressAnalyzer.personalRecords(sessions: sessions) }
    private var streak: Int { ProgressAnalyzer.currentStreak(sessions: sessions, plan: nil) }
    private var weekVolume: Double { ProgressAnalyzer.totalVolumeThisWeek(sessions: sessions) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    summaryRow
                    goalCard
                    volumeChart
                    strengthChart
                    weightChart
                    prSection
                    historyLink
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .appScreenBackground()
            .navigationTitle("Progresso")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { newWeight = profile.weightKg; showWeightSheet = true } label: {
                        Image(systemName: "plus.circle.fill").foregroundColor(.appAccent)
                    }
                    .accessibilityLabel("Registrar peso")
                }
            }
            .sheet(isPresented: $showWeightSheet) { weightSheet }
        }
    }

    private var summaryRow: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatPill(icon: "flame.fill", value: "\(streak) dias", label: "Sequência")
            StatPill(icon: "dumbbell.fill", value: "\(sessions.filter{$0.completed}.count)", label: "Treinos concluídos")
            StatPill(icon: "scalemass.fill", value: "\(formatDecimal(weekVolume, digits: 0)) kg", label: "Volume da semana")
            StatPill(icon: "chart.bar.fill", value: "\(weekly.last?.sessions ?? 0)", label: "Sessões na semana")
        }
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Objetivo atual", subtitle: profile.goal.label)
            let targetSessions = max(profile.trainingDaysPerWeek, 1)
            let done = sessionsThisWeek()
            let progress = min(1, Double(done) / Double(targetSessions))
            HStack(spacing: 16) {
                ProgressRing(progress: progress, size: 72, line: 7, label: "\(Int(progress*100))%")
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(done) de \(targetSessions) treinos nesta semana")
                        .font(AppFont.bodyBold()).foregroundColor(.appText)
                    Text("Mantenha a consistência para evoluir em \(profile.goal.label.lowercased()).")
                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                }
            }
        }
        .appCard()
    }

    private var volumeChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Volume semanal", subtitle: "Últimas 8 semanas")
            if weekly.allSatisfy({ $0.volume == 0 }) {
                Text("Registre treinos para ver seu volume semanal aqui.")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary).padding(.vertical, 20)
            } else {
                Chart(weekly) { point in
                    BarMark(x: .value("Semana", point.label), y: .value("Volume", point.volume))
                        .foregroundStyle(Color.appAccent.gradient)
                        .cornerRadius(6)
                }
                .chartXAxis { AxisMarks(values: .automatic) { _ in AxisValueLabel().foregroundStyle(Color.appTextSecondary) } }
                .chartYAxis { AxisMarks { _ in AxisGridLine().foregroundStyle(Color.appBorder); AxisValueLabel().foregroundStyle(Color.appTextSecondary) } }
                .frame(height: 220)
            }
        }
        .appCard()
    }

    private var strengthChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Evolução de carga", subtitle: "Acompanhe sua força por exercício")
            Picker("Exercício", selection: $selectedExerciseId) {
                ForEach(strengthExerciseOptions(), id: \.id) { ex in
                    Text(ex.name).tag(ex.id)
                }
            }
            .pickerStyle(.menu)
            .tint(.appAccent)

            let points = ProgressAnalyzer.strengthPoints(for: selectedExerciseId, sessions: sessions)
            if points.isEmpty {
                Text("Sem dados para este exercício ainda. Registre cargas no treino.")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary).padding(.vertical, 20)
            } else {
                Chart(points) { p in
                    LineMark(x: .value("Data", p.date), y: .value("Carga", p.weightKg))
                        .foregroundStyle(Color.appAccent)
                        .interpolationMethod(.catmullRom)
                    PointMark(x: .value("Data", p.date), y: .value("Carga", p.weightKg))
                        .foregroundStyle(Color.appAccent)
                    AreaMark(x: .value("Data", p.date), y: .value("Carga", p.weightKg))
                        .foregroundStyle(Color.appAccent.opacity(0.12))
                        .interpolationMethod(.catmullRom)
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.day().month(.twoDigits), centered: true).foregroundStyle(Color.appTextSecondary) } }
                .chartYAxis { AxisMarks { _ in AxisGridLine().foregroundStyle(Color.appBorder); AxisValueLabel().foregroundStyle(Color.appTextSecondary) } }
                .frame(height: 220)
            }
        }
        .appCard()
    }

    private var weightChart: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionHeader(title: "Peso corporal", subtitle: "Histórico de registros")
                Spacer()
                Button("Registrar") { newWeight = profile.weightKg; showWeightSheet = true }
                    .font(AppFont.caption()).foregroundColor(.appAccent)
            }
            let data = weights.sorted { $0.date < $1.date }.suffix(20)
            if data.isEmpty {
                Text("Nenhum registro de peso ainda.")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary).padding(.vertical, 20)
            } else {
                Chart(Array(data)) { entry in
                    LineMark(x: .value("Data", entry.date), y: .value("Peso", entry.weightKg))
                        .foregroundStyle(Color.appAccent)
                        .interpolationMethod(.catmullRom)
                    PointMark(x: .value("Data", entry.date), y: .value("Peso", entry.weightKg))
                        .foregroundStyle(Color.white)
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.day().month(.twoDigits)).foregroundStyle(Color.appTextSecondary) } }
                .chartYAxis { AxisMarks { _ in AxisGridLine().foregroundStyle(Color.appBorder); AxisValueLabel().foregroundStyle(Color.appTextSecondary) } }
                .frame(height: 200)
            }
        }
        .appCard()
    }

    private var prSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Recordes pessoais", subtitle: "Melhor desempenho estimado (1RM)")
            if prs.isEmpty {
                Text("Seus recordes aparecerão aqui quando você registrar cargas nos treinos.")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary).padding(.vertical, 10)
            } else {
                ForEach(prs.prefix(6)) { pr in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(pr.exerciseName).font(AppFont.bodyBold()).foregroundColor(.appText)
                            Text("\(formatDate(pr.date)) • \(formatDecimal(pr.weightKg, digits: 1)) kg x \(pr.reps)")
                                .font(AppFont.small()).foregroundColor(.appTextSecondary)
                        }
                        Spacer()
                        Text("\(formatDecimal(pr.estimated1RM, digits: 1)) kg")
                            .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
                    }
                    .padding(.vertical, 6)
                    Divider().overlay(Color.appBorder)
                }
            }
        }
        .appCard()
    }

    private var historyLink: some View {
        NavigationLink { HistoryView() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Histórico de treinos").font(AppFont.section()).foregroundColor(.appText)
                    Text("Veja todos os treinos concluídos").font(AppFont.small()).foregroundColor(.appTextSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(.appAccent)
            }
            .appCard()
        }
    }

    private var weightSheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Registrar peso").font(AppFont.title()).foregroundColor(.appText)
                Text("\(formatDecimal(newWeight, digits: 1)) kg")
                    .font(.system(size: 40, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
                Slider(value: $newWeight, in: 35...180, step: 0.1).tint(.appAccent).padding(.horizontal)
                Button("Salvar") {
                    store.logWeight(newWeight, profile: profile, context: modelContext)
                    showWeightSheet = false
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal)
                Spacer()
            }
            .padding(20)
            .background(Color.appBackground.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancelar") { showWeightSheet = false }.foregroundColor(.appTextSecondary) } }
        }
        .presentationDetents([.medium])
    }

    private func sessionsThisWeek() -> Int {
        let cal = Calendar.current
        guard let interval = cal.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return sessions.filter { $0.completed && $0.date >= interval.start && $0.date < interval.end }.count
    }

    private func strengthExerciseOptions() -> [Exercise] {
        // Prefer exercises that appear in history, else show main compounds
        let ids = Set(sessions.flatMap { $0.payload?.entries.map{$0.exerciseId} ?? [] })
        let fromHistory = ExerciseCatalog.all.filter { ids.contains($0.id) }
        if !fromHistory.isEmpty { return fromHistory }
        return ExerciseCatalog.all.filter { ["supino_reto","agachamento_livre","remada_curvada","desenvolvimento_halteres","rosca_direta"].contains($0.id) }
    }
}
