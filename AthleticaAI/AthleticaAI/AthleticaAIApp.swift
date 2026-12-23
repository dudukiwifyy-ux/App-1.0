import SwiftUI
import SwiftData

@main
struct AthleticaAIApp: App {
    @StateObject private var store = AppStore()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            SavedWorkoutPlan.self,
            WorkoutSessionRecord.self,
            BodyWeightEntry.self,
            PersonalRecordEntry.self,
            ChatMessageRecord.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Fallback to in-memory to keep app usable
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(.appAccent)
        }
        .modelContainer(sharedModelContainer)
    }
}
