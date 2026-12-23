import SwiftUI

struct ExerciseLibraryView: View {
    @State private var query = ""
    @State private var selectedMuscle: MuscleGroup? = nil
    @AppStorage("favorite_exercises") private var favoritesRaw: String = ""

    private var favorites: Set<String> {
        Set(favoritesRaw.split(separator: ",").map(String.init))
    }

    private var filtered: [Exercise] {
        ExerciseCatalog.filtered(query: query, group: selectedMuscle)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    searchBar
                    muscleFilter
                    if filtered.isEmpty {
                        EmptyStateCard(icon: "magnifyingglass", title: "Nenhum exercício encontrado", message: "Tente outro termo ou limpe os filtros.")
                    } else {
                        ForEach(filtered) { ex in
                            NavigationLink { ExerciseDetailView(exercise: ex) } label: {
                                exerciseRow(ex)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 30)
            }
            .appScreenBackground()
            .navigationTitle("Biblioteca")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundColor(.appTextSecondary)
            TextField("Buscar exercício ou músculo", text: $query)
                .textFieldStyle(.plain)
                .foregroundColor(.appText)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.appTextSecondary) }
            }
        }
        .padding(14)
        .background(Color.appCard)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var muscleFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { selectedMuscle = nil } label: { Text("Todos").chipStyle(selected: selectedMuscle == nil) }
                ForEach(MuscleGroup.allCases) { m in
                    Button { selectedMuscle = (selectedMuscle == m ? nil : m) } label: {
                        Text(m.label).chipStyle(selected: selectedMuscle == m)
                    }
                }
            }
        }
    }

    private func exerciseRow(_ ex: Exercise) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Color.appAccent.opacity(0.12)).frame(width: 52, height: 52)
                Image(systemName: ex.primaryMuscle.icon).foregroundColor(.appAccent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(ex.name).font(AppFont.bodyBold()).foregroundColor(.appText).lineLimit(2)
                Text("\(ex.primaryMuscle.label) • \(ex.equipment.map{$0.label}.prefix(2).joined(separator: ", "))")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary).lineLimit(1)
            }
            Spacer()
            Button { toggleFavorite(ex.id) } label: {
                Image(systemName: favorites.contains(ex.id) ? "heart.fill" : "heart")
                    .foregroundColor(favorites.contains(ex.id) ? .appAccent : .appTextSecondary)
            }
            .buttonStyle(.plain)
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(.appTextSecondary)
        }
        .appCard(padding: 14)
    }

    private func toggleFavorite(_ id: String) {
        var set = favorites
        if set.contains(id) { set.remove(id) } else { set.insert(id) }
        favoritesRaw = set.sorted().joined(separator: ",")
    }
}
