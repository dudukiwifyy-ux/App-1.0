import SwiftUI

struct ReplaceExerciseSheet: View {
    let entry: ExerciseLogEntry
    let onSelect: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var candidates: [Exercise] {
        let sameMuscle = ExerciseCatalog.all.filter { $0.primaryMuscle.label == entry.muscleGroup && $0.id != entry.exerciseId }
        let filtered = query.isEmpty ? sameMuscle : sameMuscle.filter { $0.matches(query) }
        return filtered.isEmpty ? ExerciseCatalog.all.filter { $0.matches(query) && $0.id != entry.exerciseId } : filtered
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Escolha um exercício para substituir \(entry.name).")
                        .font(AppFont.caption()).foregroundColor(.appTextSecondary)
                        .listRowBackground(Color.appCard)
                }
                Section("Sugestões") {
                    ForEach(candidates) { ex in
                        Button {
                            onSelect(ex)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(ex.name).font(AppFont.bodyBold()).foregroundColor(.appText)
                                    Text("\(ex.primaryMuscle.label) • \(ex.equipment.map{$0.label}.prefix(2).joined(separator: ", "))")
                                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.right.circle").foregroundColor(.appAccent)
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(Color.appCard)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .searchable(text: $query, prompt: "Buscar exercício")
            .navigationTitle("Substituir exercício")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancelar") { dismiss() }.foregroundColor(.appTextSecondary) } }
        }
    }
}

struct WorkoutSummaryView: View {
    let payload: WorkoutSessionPayload
    let onClose: () -> Void

    private var totalSets: Int { payload.entries.flatMap{$0.sets}.filter{$0.completed}.count }
    private var totalReps: Int { payload.entries.flatMap{$0.sets}.filter{$0.completed}.reduce(0){$0+$1.reps} }
    private var volume: Double { payload.entries.flatMap{$0.sets}.filter{$0.completed}.reduce(0){$0 + Double($1.reps)*$1.weightKg} }
    private var completedExercises: Int { payload.entries.filter { $0.completed || $0.sets.contains(where: {$0.completed}) }.count }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 20)
                    ZStack {
                        Circle().fill(Color.appAccent.opacity(0.15)).frame(width: 110, height: 110)
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 52)).foregroundColor(.appAccent)
                    }
                    Text("Treino concluído!").font(.system(size: 32, weight: .bold, design: .rounded)).foregroundColor(.appText)
                    Text(payload.title).font(AppFont.body()).foregroundColor(.appTextSecondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        summaryStat("Exercícios", "\(completedExercises)")
                        summaryStat("Séries", "\(totalSets)")
                        summaryStat("Repetições", "\(totalReps)")
                        summaryStat("Volume", "\(Int(volume)) kg")
                        summaryStat("Duração", formatDuration(seconds: payload.durationSeconds))
                        summaryStat("Data", formatDate(payload.date))
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Detalhes do treino")
                        ForEach(payload.entries) { e in
                            let done = e.sets.filter{$0.completed}.count
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(e.name).font(AppFont.bodyBold()).foregroundColor(.appText)
                                    Text("\(e.muscleGroup) • \(done) série(s) concluída(s)")
                                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                                }
                                Spacer()
                                if e.completed || done > 0 {
                                    Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent)
                                } else if e.skipped {
                                    Text("Pulado").font(AppFont.small()).foregroundColor(.appTextSecondary)
                                }
                            }
                            .padding(12)
                            .background(Color.appSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .appCard()

                    Button("Voltar ao início", action: onClose).buttonStyle(PrimaryButtonStyle())
                }
                .padding(20)
                .padding(.bottom, 30)
            }
        }
    }

    private func summaryStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 6) {
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundColor(.appText)
            Text(label).font(AppFont.small()).foregroundColor(.appTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color.appCard)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
