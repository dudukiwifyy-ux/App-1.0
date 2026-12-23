import SwiftUI
import SwiftData

struct WeeklyPlanView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    var activePlan: SavedWorkoutPlan?
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var selectedDay: DayPlan? = nil
    @State private var sessionDay: DayPlan? = nil

    private var plan: WorkoutPlanPayload? { activePlan?.payload }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    if let plan {
                        weekStrip(plan: plan)
                        dayDetailSection(plan: plan)
                        planExplanation(plan: plan)
                    } else {
                        EmptyStateCard(icon: "calendar.badge.plus", title: "Nenhum plano ativo", message: "Gere seu plano personalizado com base no seu perfil.", buttonTitle: "Gerar plano") {
                            store.regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: modelContext, reason: "Plano gerado.")
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .appScreenBackground()
            .navigationTitle("Treinos")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink { ExerciseLibraryView() } label: {
                        Image(systemName: "books.vertical.fill").foregroundColor(.appAccent)
                    }
                    .accessibilityLabel("Biblioteca de exercícios")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.regeneratePlan(profile: profile, sessions: sessions, weights: weights, context: modelContext, reason: "Plano regenerado com base no seu perfil.")
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(.appAccent)
                    }
                    .accessibilityLabel("Gerar novo plano")
                }
            }
            .sheet(item: $sessionDay) { day in
                WorkoutSessionView(profile: profile, dayPlan: day)
            }
            .overlay {
                if store.isGeneratingPlan { LoadingOverlay(message: "Gerando seu plano personalizado...") }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Sua semana de treino").font(AppFont.body()).foregroundColor(.appTextSecondary)
            if let plan {
                Text(plan.splitName).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(.appText)
            }
        }
    }

    private func weekStrip(plan: WorkoutPlanPayload) -> some View {
        let todayWd = Calendar.current.component(.weekday, from: Date())
        let ordered = plan.days.sorted { order($0.weekdayIndex) < order($1.weekdayIndex) }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(ordered) { day in
                    let isToday = day.weekdayIndex == todayWd
                    let isSelected = (selectedDay?.weekdayIndex ?? todayWd) == day.weekdayIndex
                    Button {
                        withAnimation(.spring(response: 0.3)) { selectedDay = day }
                    } label: {
                        VStack(spacing: 8) {
                            Text(day.shortName).font(.system(size: 12, weight: .semibold))
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.appAccent : (day.isRest ? Color.appSurface : Color.appCardAlt))
                                    .frame(width: 42, height: 42)
                                if day.isRest {
                                    Image(systemName: "moon.fill").font(.system(size: 14)).foregroundColor(isSelected ? .white : .appTextSecondary)
                                } else {
                                    Text(shortMuscle(day)).font(.system(size: 11, weight: .bold)).foregroundColor(isSelected ? .white : .appText)
                                }
                            }
                            Circle().fill(isToday ? Color.appAccent : Color.clear).frame(width: 5, height: 5)
                        }
                        .foregroundColor(isSelected ? .appText : .appTextSecondary)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 8)
                        .background(isSelected ? Color.appAccent.opacity(0.08) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .onAppear { if selectedDay == nil { selectedDay = plan.days.first { $0.weekdayIndex == todayWd } ?? plan.days.first } }
    }

    private func dayDetailSection(plan: WorkoutPlanPayload) -> some View {
        let todayWd = Calendar.current.component(.weekday, from: Date())
        let day = selectedDay ?? plan.days.first { $0.weekdayIndex == todayWd } ?? plan.days.first!
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(day.isRest ? "Recuperação" : day.title).font(AppFont.title()).foregroundColor(.appText)
                    Text(day.focus).font(AppFont.body()).foregroundColor(.appTextSecondary)
                }
                Spacer()
                if !day.isRest {
                    TagLabel(text: "\(day.estimatedMinutes) min")
                }
            }

            if day.isRest {
                VStack(spacing: 14) {
                    Image(systemName: "bed.double.fill").font(.system(size: 34)).foregroundColor(.appAccent)
                    Text(day.rationale).font(AppFont.body()).foregroundColor(.appTextSecondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .appCard(padding: 24)
            } else {
                ForEach(day.exercises) { ex in
                    WorkoutExerciseRowCard(exercise: ex)
                }
                Button {
                    sessionDay = day
                } label: {
                    HStack { Image(systemName: "play.fill"); Text("Iniciar este treino") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)

                Text(day.rationale)
                    .font(AppFont.small()).foregroundColor(.appTextSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.appSurface)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private func planExplanation(plan: WorkoutPlanPayload) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Por que este plano funciona")
            Text(plan.explanation).font(AppFont.body()).foregroundColor(.appTextSecondary).lineSpacing(4)
        }
        .appCard()
    }

    private func shortMuscle(_ day: DayPlan) -> String {
        if day.isRest { return "Z" }
        let t = day.title.lowercased()
        if t.contains("push") { return "P" }
        if t.contains("pull") { return "PL" }
        if t.contains("legs") || t.contains("inferior") { return "L" }
        if t.contains("superior") { return "S" }
        if t.contains("full") { return "FB" }
        return String(day.title.prefix(1))
    }

    private func order(_ weekday: Int) -> Int { [2:0,3:1,4:2,5:3,6:4,7:5,1:6][weekday] ?? 9 }
}
