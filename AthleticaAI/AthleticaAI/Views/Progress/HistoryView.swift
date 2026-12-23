import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]
    @State private var selected: WorkoutSessionRecord? = nil

    var body: some View {
        Group {
            if sessions.isEmpty {
                ScrollView {
                    EmptyStateCard(icon: "clock.arrow.circlepath", title: "Sem histórico", message: "Quando você concluir treinos, eles aparecerão aqui com todos os detalhes.")
                        .padding(20)
                }
                .appScreenBackground()
            } else {
                List {
                    ForEach(sessions) { s in
                        Button { selected = s } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12).fill(Color.appAccent.opacity(0.12)).frame(width: 46, height: 46)
                                    Image(systemName: "dumbbell.fill").foregroundColor(.appAccent)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(s.title).font(AppFont.bodyBold()).foregroundColor(.appText)
                                    Text("\(formatDate(s.date)) • \(s.focus)")
                                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                                    Text("\(s.totalSets) séries • \(s.totalReps) reps • \(Int(s.totalVolumeKg)) kg")
                                        .font(.system(size: 11, weight: .medium)).foregroundColor(.appAccent.opacity(0.9))
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(formatDuration(seconds: s.durationSeconds)).font(AppFont.small()).foregroundColor(.appTextSecondary)
                                    Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(.appTextSecondary)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .listRowBackground(Color.appCard)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.appBackground)
            }
        }
        .navigationTitle("Histórico")
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $selected) { record in
            HistoryDetailView(record: record)
        }
    }
}

struct HistoryDetailView: View {
    let record: WorkoutSessionRecord
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(record.title).font(AppFont.title()).foregroundColor(.appText)
                        Text("\(formatDateTime(record.date)) • \(record.focus)")
                            .font(AppFont.body()).foregroundColor(.appTextSecondary)
                    }
                    .appCard()

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        miniStat("Duração", formatDuration(seconds: record.durationSeconds))
                        miniStat("Volume", "\(Int(record.totalVolumeKg)) kg")
                        miniStat("Séries", "\(record.totalSets)")
                        miniStat("Repetições", "\(record.totalReps)")
                    }

                    if let payload = record.payload {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Exercícios")
                            ForEach(payload.entries) { e in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(e.name).font(AppFont.bodyBold()).foregroundColor(.appText)
                                        Spacer()
                                        if e.completed { Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent) }
                                    }
                                    Text("\(e.muscleGroup) • \(e.sets.filter{$0.completed}.count)/\(e.sets.count) séries")
                                        .font(AppFont.small()).foregroundColor(.appTextSecondary)
                                    ForEach(e.sets.filter{$0.completed}) { s in
                                        Text("Série \(s.setIndex): \(formatDecimal(s.weightKg, digits: 1)) kg x \(s.reps)")
                                            .font(.system(size: 12)).foregroundColor(.appTextSecondary)
                                    }
                                    if !e.notes.isEmpty {
                                        Text("Nota: \(e.notes)").font(AppFont.small()).foregroundColor(.appTextSecondary)
                                    }
                                }
                                .padding(12)
                                .background(Color.appSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .appCard()
                    }
                }
                .padding(20)
            }
            .appScreenBackground()
            .navigationTitle("Detalhes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fechar") { dismiss() }.foregroundColor(.appAccent) } }
        }
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 6) {
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(.appText)
            Text(label).font(AppFont.small()).foregroundColor(.appTextSecondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(Color.appCard).overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder)).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
