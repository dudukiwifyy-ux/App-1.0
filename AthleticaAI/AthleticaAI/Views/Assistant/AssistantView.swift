import SwiftUI
import SwiftData

struct AssistantView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    var activePlan: SavedWorkoutPlan?
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @Query(sort: \BodyWeightEntry.date, order: .reverse) private var weights: [BodyWeightEntry]

    @State private var input = ""
    @FocusState private var focused: Bool

    private let suggestions = [
        "Como deixar meu treino de peito mais eficiente?",
        "Perdi o treino de ontem. O que faço hoje?",
        "Quero priorizar ombros",
        "Reorganize minha semana de treinos",
        "Estou em platô, o que ajustar?"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                contextBar
                messagesList
                if store.pendingActionDescription != nil { pendingActionBar }
                inputBar
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Assistente")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var contextBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles").foregroundColor(.appAccent)
            Text("Usando seu perfil, plano atual e histórico real")
                .font(AppFont.small()).foregroundColor(.appTextSecondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.appSurface)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Color.appBorder), alignment: .bottom)
    }

    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.assistantMessages.count <= 1 {
                        suggestionsView
                    }
                    ForEach(store.assistantMessages) { msg in
                        messageBubble(msg)
                            .id(msg.id)
                    }
                    if store.isAssistantThinking {
                        HStack(spacing: 10) {
                            ProgressView().tint(.appAccent)
                            Text("Analisando seus dados...")
                                .font(AppFont.caption()).foregroundColor(.appTextSecondary)
                        }
                        .padding(14)
                        .background(Color.appCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .id("thinking")
                    }
                }
                .padding(16)
                .padding(.bottom, 8)
            }
            .onChange(of: store.assistantMessages.count) { _, _ in
                withAnimation {
                    if let last = store.assistantMessages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .onChange(of: store.isAssistantThinking) { _, thinking in
                if thinking { withAnimation { proxy.scrollTo("thinking", anchor: .bottom) } }
            }
        }
    }

    private var suggestionsView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sugestões rápidas").font(AppFont.caption()).foregroundColor(.appTextSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { s in
                        Button { send(s) } label: {
                            Text(s).font(.system(size: 12, weight: .medium)).foregroundColor(.appText)
                                .padding(.horizontal, 12).padding(.vertical, 10)
                                .background(Color.appCard)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appBorder))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func messageBubble(_ msg: ChatMessage) -> some View {
        HStack {
            if msg.role == "user" { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 6) {
                Text(msg.content)
                    .font(AppFont.body())
                    .foregroundColor(.appText)
                    .textSelection(.enabled)
                Text(formatTime(msg.createdAt))
                    .font(.system(size: 10)).foregroundColor(.appTextSecondary)
            }
            .padding(14)
            .background(msg.role == "user" ? Color.appAccent.opacity(0.22) : Color.appCard)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(msg.role == "user" ? Color.appAccent.opacity(0.35) : Color.appBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            if msg.role != "user" { Spacer(minLength: 40) }
        }
    }

    private var pendingActionBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "wand.and.stars").foregroundColor(.appAccent)
            Text(store.pendingActionDescription ?? "Ajuste disponível")
                .font(AppFont.small()).foregroundColor(.appText)
                .lineLimit(2)
            Spacer()
            Button("Aplicar") {
                store.consumePendingAction(profile: profile, plan: activePlan, sessions: sessions, weights: weights, context: modelContext)
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(14)
        .background(Color.appSurface)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Color.appBorder), alignment: .top)
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Pergunte sobre seu treino...", text: $input, axis: .vertical)
                .textFieldStyle(.plain)
                .foregroundColor(.appText)
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .focused($focused)
            Button { send(input) } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .appTextSecondary : .appAccent)
            }
            .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isAssistantThinking)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.appSurface)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Color.appBorder), alignment: .top)
    }

    private func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        input = ""
        focused = false
        store.sendAssistantMessage(trimmed, profile: profile, plan: activePlan, sessions: sessions, weights: weights, context: modelContext)
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}
