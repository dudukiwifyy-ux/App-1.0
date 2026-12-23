import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Query private var profiles: [UserProfile]
    @Query(filter: #Predicate<SavedWorkoutPlan> { $0.isActive == true }, sort: \SavedWorkoutPlan.createdAt, order: .reverse) private var activePlans: [SavedWorkoutPlan]

    private var profile: UserProfile? { profiles.first }
    private var activePlan: SavedWorkoutPlan? { activePlans.first }

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if let profile, profile.onboardingCompleted {
                    MainTabView(profile: profile, activePlan: activePlan)
                } else {
                    OnboardingView(existingProfile: profile)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: profile?.onboardingCompleted ?? false)

            if store.showBanner, let msg = store.bannerMessage {
                banner(msg)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .onAppear {
            store.bootstrapIfNeeded(profile: profile, plan: activePlan, context: modelContext)
        }
        .onChange(of: profile?.onboardingCompleted ?? false) { _, completed in
            if completed { store.bootstrapIfNeeded(profile: profile, plan: activePlan, context: modelContext) }
        }
    }

    private func banner(_ msg: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent)
            Text(msg).font(AppFont.caption()).foregroundColor(.appText).lineLimit(2)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.appCard)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
        .padding(.horizontal, 16)
    }
}

struct MainTabView: View {
    @Bindable var profile: UserProfile
    var activePlan: SavedWorkoutPlan?
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(profile: profile, activePlan: activePlan, selectedTab: $selectedTab)
                .tabItem { Label("Início", systemImage: "house.fill") }
                .tag(0)

            WeeklyPlanView(profile: profile, activePlan: activePlan)
                .tabItem { Label("Treinos", systemImage: "dumbbell.fill") }
                .tag(1)

            ProgressDashboardView(profile: profile)
                .tabItem { Label("Progresso", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(2)

            AssistantView(profile: profile, activePlan: activePlan)
                .tabItem { Label("Assistente", systemImage: "bubble.left.and.bubble.right.fill") }
                .tag(3)

            ProfileView(profile: profile)
                .tabItem { Label("Perfil", systemImage: "person.fill") }
                .tag(4)
        }
        .tint(.appAccent)
        .toolbarBackground(Color.appSurface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
