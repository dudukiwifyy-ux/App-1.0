import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    @AppStorage("favorite_exercises") private var favoritesRaw: String = ""

    private var isFavorite: Bool { favoritesRaw.split(separator: ",").map(String.init).contains(exercise.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero
                infoChips
                instructionsSection
                tipsSection
                mistakesSection
                alternativesSection
            }
            .padding(20)
            .padding(.bottom, 30)
        }
        .appScreenBackground()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { toggleFavorite() } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart").foregroundColor(.appAccent)
                }
            }
        }
    }

    private var alternativeExercises: [Exercise] {
        exercise.alternatives.compactMap { (id: String) -> Exercise? in ExerciseCatalog.byId(id) }
    }

    private var instructionsSection: some View {
        section("Execução", icon: "list.number") {
            ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { item in
                instructionRow(number: item.offset + 1, text: item.element)
            }
        }
    }

    private func instructionRow(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.appAccent)
                .frame(width: 24, height: 24)
                .background(Color.appAccent.opacity(0.12))
                .clipShape(Circle())
            Text(text)
                .font(AppFont.body())
                .foregroundColor(.appTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var tipsSection: some View {
        section("Técnica recomendada", icon: "checkmark.seal.fill") {
            Text(exercise.tips)
                .font(AppFont.body())
                .foregroundColor(.appTextSecondary)
                .lineSpacing(4)
        }
    }

    private var mistakesSection: some View {
        section("Erros comuns", icon: "exclamationmark.triangle.fill") {
            ForEach(exercise.commonMistakes, id: \.self) { mistake in
                mistakeRow(mistake)
            }
        }
    }

    private func mistakeRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(Color.appAccent.opacity(0.8))
                .font(.system(size: 13))
            Text(text)
                .font(AppFont.body())
                .foregroundColor(.appTextSecondary)
        }
    }

    private var alternativesSection: some View {
        section("Alternativas", icon: "arrow.triangle.2.circlepath") {
            if alternativeExercises.isEmpty {
                Text("Sem alternativas cadastradas.")
                    .font(AppFont.body())
                    .foregroundColor(.appTextSecondary)
            } else {
                ForEach(alternativeExercises) { alt in
                    NavigationLink {
                        ExerciseDetailView(exercise: alt)
                    } label: {
                        alternativeRow(alt)
                    }
                }
            }
        }
    }

    private func alternativeRow(_ alt: Exercise) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(alt.name).font(AppFont.bodyBold()).foregroundColor(.appText)
                Text(alt.primaryMuscle.label).font(AppFont.small()).foregroundColor(.appTextSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(.appTextSecondary)
        }
        .padding(12)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var hero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(LinearGradient(colors: [Color.appCard, Color.appAccentDark.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 180)
            VStack(spacing: 12) {
                Image(systemName: exercise.primaryMuscle.icon)
                    .font(.system(size: 46))
                    .foregroundColor(.appAccent)
                Text(exercise.name)
                    .font(AppFont.title()).foregroundColor(.appText).multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
    }

    private var infoChips: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    TagLabel(text: exercise.primaryMuscle.label)
                    ForEach(exercise.secondaryMuscles) { m in TagLabel(text: m.label, color: .white.opacity(0.85)) }
                    TagLabel(text: exercise.isCompound ? "Composto" : "Isolador", color: .appWarning)
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "wrench.and.screwdriver.fill").foregroundColor(.appTextSecondary).font(.system(size: 12))
                Text(exercise.equipment.map { $0.label }.joined(separator: ", "))
                    .font(AppFont.small()).foregroundColor(.appTextSecondary)
            }
        }
    }

    private func section<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundColor(.appAccent)
                Text(title).font(AppFont.section()).foregroundColor(.appText)
            }
            content()
        }
        .appCard()
    }

    private func toggleFavorite() {
        var set = Set(favoritesRaw.split(separator: ",").map(String.init))
        if set.contains(exercise.id) { set.remove(exercise.id) } else { set.insert(exercise.id) }
        favoritesRaw = set.sorted().joined(separator: ",")
    }
}
