import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    var activePlan: SavedWorkoutPlan?
    @Binding var selectedTab: Int
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var sessionDay: DayPlan? = nil

    private var plan: WorkoutPlanPayload? { activePlan?.payload }
    private var today: DayPlan? {
        let wd = Calendar.current.component(.weekday, from: Date())
        return plan?.days.first { $0.weekdayIndex == wd }
    }
    private var completion: (done: Int, planned: Int) { ProgressAnalyzer.weeklyCompletion(sessions: sessions, plan: plan) }
    private var streak: Int { ProgressAnalyzer.currentStreak(sessions: sessions, plan: plan) }
    private var weekVolume: Double { ProgressAnalyzer.totalVolumeThisWeek(sessions: sessions) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    todayCard
                    statsRow
                    weeklyProgress
                    quickActions
                    recentHistory
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .appScreenBackground()
            .navigationBarHidden(true)
            .sheet(item: $sessionDay) { day in
                WorkoutSessionView(profile: profile, dayPlan: day)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(greeting())
                    .font(AppFont.caption()).foregroundColor(.appTextSecondary)
                Text(profile.name.split(separator: " ").first.map(String.init) ?? "Atleta")
                    .font(AppFont.hero()).foregroundColor(.appText)
                HStack(spacing: 8) {
                    Image(systemName: profile.goal.icon).foregroundColor(.appAccent)
                    Text(profile.goal.label).font(AppFont.caption()).foregroundColor(.appTextSecondary)
                }
                .padding(.top, 2)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text("Sequência")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary)
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill").foregroundColor(.appAccent)
                    Text("\(streak)").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(.appText)
                }
                Text(streak == 1 ? "dia" : "dias").font(AppFont.small()).foregroundColor(.appTextSecondary)
            }
            .padding(14)
            .background(Color.appCard)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.top, 8)
    }

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Treino de hoje").font(AppFont.caption()).foregroundColor(.appTextSecondary)
                    Text(today?.isRest == false ? (today?.title ?? "Treino") : "Descanso e recuperação")
                        .font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(.appText)
                }
                Spacer()
                if let today, !today.isRest {
                    ProgressRing(progress: todayProgress(), size: 58, line: 6, label: "\(Int(todayProgress() * 100))%")
                } else {
                    Image(systemName: "moon.zzz.fill").font(.system(size: 28)).foregroundColor(.appAccent)
                }
            }

            if let today, !today.isRest {
                Text(today.focus).font(AppFont.body()).foregroundColor(.appTextSecondary)
                HStack(spacing: 10) {
                    TagLabel(text: "\(today.exercises.count) exercícios")
                    TagLabel(text: "\(today.estimatedMinutes) min", color: .white.opacity(0.85))
                    TagLabel(text: "\(today.exercises.reduce(0){$0+$1.sets}) séries")
                }
                Button {
                    sessionDay = today
                } label: {
                    HStack { Image(systemName: "play.fill"); Text("Iniciar treino de hoje") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
            } else {
                Text("Aproveite para recuperar bem: sono, hidratação e mobilidade leve contam muito para sua evolução.")
                    .font(AppFont.body()).foregroundColor(.appTextSecondary)
                if let next = nextTrainingDay() {
                    Button { selectedTab = 1 } label: {
                        HStack { Image(systemName: "calendar"); Text("Próximo treino: \(next.shortName) • \(next.title)") }
                    }
                    .buttonStyle(PrimaryButtonStyle(filled: false))
                }
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Color.appCard, Color.appAccentDark.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatPill(icon: "checkmark.circle.fill", value: "\(completion.done)/\(max(completion.planned,0))", label: "Semana")
            StatPill(icon: "scalemass.fill", value: "\(formatDecimal(weekVolume, digits: 0)) kg", label: "Volume")
            StatPill(icon: "figure.strengthtraining.traditional", value: "\(sessions.filter{$0.completed}.count)", label: "Treinos")
        }
    }

    private var weeklyProgress: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Progresso da semana", subtitle: "Consistência é o que gera resultado")
            let planned = max(completion.planned, 1)
            let progress = Double(completion.done) / Double(planned)
            HStack(spacing: 16) {
                ProgressRing(progress: progress, size: 78, line: 8, label: "\(Int(min(1, progress)*100))%")
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(completion.done) de \(completion.planned) treinos concluídos")
                        .font(AppFont.bodyBold()).foregroundColor(.appText)
                    Text(weekMessage(progress: progress))
                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                }
                Spacer()
            }
        }
        .appCard()
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Acesso rápido")
            HStack(spacing: 12) {
                quickButton(icon: "calendar", title: "Semana", color: .appAccent) { selectedTab = 1 }
                quickButton(icon: "clock.arrow.circlepath", title: "Histórico", color: .white) { selectedTab = 2 }
                quickButton(icon: "sparkles", title: "Assistente", color: .appAccent) { selectedTab = 3 }
            }
        }
    }

    private func quickButton(icon: String, title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundColor(color)
                Text(title).font(AppFont.caption()).foregroundColor(.appText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.appCard)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var recentHistory: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Últimos treinos", subtitle: sessions.isEmpty ? "Seus treinos concluídos aparecerão aqui" : "Seu histórico recente",
                          action: "Ver todos", onAction: { selectedTab = 2 })

            if sessions.isEmpty {
                EmptyStateCard(icon: "dumbbell.fill", title: "Nenhum treino ainda", message: "Quando você concluir um treino, ele aparecerá aqui com volume e duração.")
            } else {
                ForEach(sessions.prefix(3)) { s in
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12).fill(Color.appAccent.opacity(0.12)).frame(width: 42, height: 42)
                            Image(systemName: "checkmark.seal.fill").foregroundColor(.appAccent)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(s.title).font(AppFont.bodyBold()).foregroundColor(.appText)
                            Text("\(formatDate(s.date)) • \(s.totalSets) séries • \(Int(s.totalVolumeKg)) kg")
                                .font(AppFont.small()).foregroundColor(.appTextSecondary)
                        }
                        Spacer()
                        Text(formatDuration(seconds: s.durationSeconds))
                            .font(AppFont.small()).foregroundColor(.appTextSecondary)
                    }
                    .appCard(padding: 14)
                }
            }
        }
    }

    // MARK: - helpers
    private func greeting() -> String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Bom dia" }
        if h < 18 { return "Boa tarde" }
        return "Boa noite"
    }
    private func todayProgress() -> Double {
        guard let today, !today.isRest else { return 0 }
        let cal = Calendar.current
        let done = sessions.contains { $0.completed && cal.isDate($0.date, inSameDayAs: Date()) && $0.title == today.title }
        return done ? 1.0 : 0.0
    }
    private func nextTrainingDay() -> DayPlan? {
        guard let plan else { return nil }
        let wd = Calendar.current.component(.weekday, from: Date())
        let ordered = plan.days.sorted { order($0.weekdayIndex) < order($1.weekdayIndex) }
        let todayOrder = order(wd)
        return ordered.first { !$0.isRest && order($0.weekdayIndex) > todayOrder } ?? ordered.first { !$0.isRest }
    }
    private func order(_ weekday: Int) -> Int { [2:0,3:1,4:2,5:3,6:4,7:5,1:6][weekday] ?? 9 }
    private func weekMessage(progress: Double) -> String {
        if progress >= 1 { return "Semana concluída. Excelente consistência!" }
        if progress >= 0.5 { return "Você está no caminho certo. Continue firme." }
        if progress > 0 { return "Bom começo. Um treino de cada vez." }
        return "Sua semana começa agora. Bora treinar!" }
}

func formatDuration(seconds: Int) -> String {
    let m = seconds / 60
    let h = m / 60
    let rem = m % 60
    if h > 0 { return "\(h)h \(rem)min" }
    return "\(max(1,m)) min"
}
