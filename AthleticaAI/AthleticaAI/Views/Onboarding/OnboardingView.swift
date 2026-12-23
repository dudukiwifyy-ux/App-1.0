import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    var existingProfile: UserProfile?

    @State private var step = 0
    @State private var name = ""
    @State private var age = 25
    @State private var height = 170
    @State private var weight = 70.0
    @State private var sex: Sex = .preferNot
    @State private var goal: FitnessGoal = .hypertrophy
    @State private var experience: ExperienceLevel = .beginner
    @State private var daysPerWeek = 4
    @State private var duration = 60
    @State private var location: TrainingLocation = .gym
    @State private var equipment: Set<Equipment> = Set(Equipment.allCases)
    @State private var split: SplitPreference = .aiRecommended
    @State private var limitations = ""
    @State private var priority: Set<MuscleGroup> = []
    @State private var avoid = ""
    @State private var recoveryDay: Int = 1 // Sunday

    private let totalSteps = 7

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        stepContent
                    }
                    .padding(20)
                    .padding(.bottom, 120)
                }
                bottomBar
            }
        }
        .onAppear { loadExisting() }
    }

    private var topBar: some View {
        VStack(spacing: 14) {
            HStack {
                if step > 0 {
                    Button { withAnimation(.spring(response: 0.35)) { step -= 1 } } label: {
                        Image(systemName: "chevron.left").font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.appText).frame(width: 40, height: 40).background(Color.appCard).clipShape(Circle())
                    }
                } else {
                    Spacer().frame(width: 40, height: 40)
                }
                Spacer()
                Text("Athletica AI")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.appAccent)
                Spacer()
                Text("\(step + 1)/\(totalSteps)")
                    .font(AppFont.caption()).foregroundColor(.appTextSecondary)
                    .frame(width: 40)
            }
            ProgressView(value: Double(step + 1), total: Double(totalSteps))
                .tint(.appAccent)
                .background(Color.appBorder)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color.appBackground)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0: welcome
        case 1: basics
        case 2: goalStep
        case 3: experienceStep
        case 4: preferencesStep
        case 5: extrasStep
        default: summaryStep
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer().frame(height: 20)
            ZStack {
                Circle().fill(Color.appAccent.opacity(0.12)).frame(width: 120, height: 120)
                Image(systemName: "flame.fill").font(.system(size: 52)).foregroundColor(.appAccent)
            }
            .frame(maxWidth: .infinity)
            Text("Seu treino.").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundColor(.appText)
            Text("Sua evolução.").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
            Text("A Athletica AI cria treinos personalizados para o seu objetivo, nível e rotina — com acompanhamento inteligente em português.")
                .font(AppFont.body()).foregroundColor(.appTextSecondary).lineSpacing(4)
            VStack(spacing: 12) {
                featureRow(icon: "brain.head.profile", text: "Plano gerado com base no seu perfil")
                featureRow(icon: "chart.line.uptrend.xyaxis", text: "Acompanhamento de progresso e PRs")
                featureRow(icon: "bubble.left.fill", text: "Assistente de treino em português")
            }
            .padding(.top, 8)
        }
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundColor(.appAccent).frame(width: 24)
            Text(text).font(AppFont.body()).foregroundColor(.appText)
        }
    }

    private var basics: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Vamos conhecer você", "Essas informações ajudam a personalizar seu treino com segurança.")
            fieldLabel("Nome")
            TextField("Como você quer ser chamado?", text: $name)
                .textFieldStyle(.plain).foregroundColor(.appText)
                .padding(14).background(Color.appCard).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder)).clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 12) {
                numberCard(title: "Idade", value: "\(age) anos", minus: { age = max(13, age - 1) }, plus: { age = min(80, age + 1) })
                numberCard(title: "Altura", value: "\(height) cm", minus: { height = max(130, height - 1) }, plus: { height = min(220, height + 1) })
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack { fieldLabel("Peso"); Spacer(); Text("\(formatDecimal(weight, digits: 1)) kg").foregroundColor(.appAccent).font(AppFont.bodyBold()) }
                Slider(value: $weight, in: 35...180, step: 0.5).tint(.appAccent)
            }
            .appCard()
            fieldLabel("Sexo (opcional)")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Sex.allCases) { s in
                    Button { sex = s } label: {
                        Text(s.label).font(AppFont.caption()).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    .chipStyle(selected: sex == s)
                }
            }
            if age < 18 {
                infoBox("Por segurança, para menores de idade o plano terá volume moderado e sem prescrição agressiva. Procure orientação de um profissional de educação física.")
            }
        }
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Qual é o seu objetivo?", "Seu plano será montado com base na meta principal.")
            ForEach(FitnessGoal.allCases) { g in
                Button { goal = g } label: {
                    HStack(spacing: 14) {
                        Image(systemName: g.icon).foregroundColor(goal == g ? .appAccent : .appTextSecondary).frame(width: 28)
                        Text(g.label).font(AppFont.bodyBold()).foregroundColor(.appText)
                        Spacer()
                        if goal == g { Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent) }
                    }
                    .padding(16)
                    .background(goal == g ? Color.appAccent.opacity(0.10) : Color.appCard)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(goal == g ? Color.appAccent : Color.appBorder, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private var experienceStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Qual seu nível de treino?", "Isso define volume, intensidade e progressão.")
            ForEach(ExperienceLevel.allCases) { level in
                Button { experience = level } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(level.label).font(AppFont.section()).foregroundColor(.appText)
                            Spacer()
                            if experience == level { Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent) }
                        }
                        Text(level.description).font(AppFont.caption()).foregroundColor(.appTextSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(experience == level ? Color.appAccent.opacity(0.10) : Color.appCard)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(experience == level ? Color.appAccent : Color.appBorder, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private var preferencesStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Sua rotina de treino", "Ajuste frequência, duração e estrutura.")
            VStack(alignment: .leading, spacing: 10) {
                HStack { fieldLabel("Dias por semana"); Spacer(); Text("\(daysPerWeek) dias").foregroundColor(.appAccent).font(AppFont.bodyBold()) }
                Slider(value: Binding(get: { Double(daysPerWeek) }, set: { daysPerWeek = Int($0) }), in: 2...6, step: 1).tint(.appAccent)
            }.appCard()

            VStack(alignment: .leading, spacing: 10) {
                HStack { fieldLabel("Duração da sessão"); Spacer(); Text("\(duration) min").foregroundColor(.appAccent).font(AppFont.bodyBold()) }
                Slider(value: Binding(get: { Double(duration) }, set: { duration = Int($0) }), in: 30...120, step: 5).tint(.appAccent)
            }.appCard()

            fieldLabel("Onde você treina?")
            HStack(spacing: 10) {
                ForEach(TrainingLocation.allCases) { loc in
                    Button { location = loc; if loc == .home { equipment = [.dumbbells, .bodyweight, .bands, .bench, .kettlebell, .pullupBar] } } label: {
                        Text(loc.label).frame(maxWidth: .infinity).padding(.vertical, 14)
                    }.chipStyle(selected: location == loc)
                }
            }

            fieldLabel("Equipamentos disponíveis")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Equipment.allCases) { eq in
                    Button {
                        if equipment.contains(eq) { equipment.remove(eq) } else { equipment.insert(eq) }
                    } label: {
                        HStack { Text(eq.label).font(AppFont.small()); Spacer(); if equipment.contains(eq) { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)) } }
                            .frame(maxWidth: .infinity).padding(.horizontal, 12).padding(.vertical, 12)
                    }.chipStyle(selected: equipment.contains(eq))
                }
            }

            fieldLabel("Divisão preferida")
            ForEach(SplitPreference.allCases) { s in
                Button { split = s } label: {
                    HStack { Text(s.label).font(AppFont.body()).foregroundColor(.appText); Spacer(); if split == s { Image(systemName: "checkmark.circle.fill").foregroundColor(.appAccent) } }
                        .padding(14).background(split == s ? Color.appAccent.opacity(0.10) : Color.appCard)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(split == s ? Color.appAccent : Color.appBorder)).clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private var extrasStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Ajustes finais", "Opcional, mas ajuda muito na personalização.")
            fieldLabel("Músculos que quer priorizar")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(MuscleGroup.allCases) { m in
                    Button { if priority.contains(m) { priority.remove(m) } else { priority.insert(m) } } label: {
                        Text(m.label).font(AppFont.small()).frame(maxWidth: .infinity).padding(.vertical, 12)
                    }.chipStyle(selected: priority.contains(m))
                }
            }
            fieldLabel("Lesões ou limitações (opcional)")
            textArea("Ex.: dor no joelho, desconforto no ombro...", text: $limitations)
            fieldLabel("Exercícios que quer evitar (opcional)")
            textArea("Ex.: agachamento livre, levantamento terra...", text: $avoid)
            fieldLabel("Dia de descanso preferido")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                ForEach([(1,"Dom"),(2,"Seg"),(3,"Ter"),(4,"Qua"),(5,"Qui"),(6,"Sex"),(7,"Sáb")], id: \.0) { item in
                    Button { recoveryDay = item.0 } label: {
                        Text(item.1).font(AppFont.caption()).frame(maxWidth: .infinity).padding(.vertical, 10)
                    }.chipStyle(selected: recoveryDay == item.0)
                }
            }
            infoBox("A IA usa essas informações para montar um plano equilibrado. Em caso de dor persistente, procure orientação profissional.")
        }
    }

    private var summaryStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            header("Tudo pronto!", "Confira seu perfil antes de gerar o plano.")
            summaryCard
            VStack(spacing: 12) {
                summaryRow("Objetivo", goal.label)
                summaryRow("Nível", experience.label)
                summaryRow("Frequência", "\(daysPerWeek) dias/semana")
                summaryRow("Duração", "\(duration) min")
                summaryRow("Local", location.label)
                summaryRow("Divisão", split.label)
                summaryRow("Prioridades", priority.isEmpty ? "Nenhuma" : priority.map{$0.label}.sorted().joined(separator: ", "))
            }
            .appCard()
            infoBox("Ao continuar, a Athletica AI vai gerar sua semana de treinos personalizada.")
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Color.appAccent.opacity(0.15)).frame(width: 60, height: 60)
                Text(String((name.isEmpty ? "A" : name).prefix(1)).uppercased())
                    .font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? "Atleta" : name).font(AppFont.section()).foregroundColor(.appText)
                Text("\(age) anos • \(height) cm • \(formatDecimal(weight, digits: 1)) kg")
                    .font(AppFont.caption()).foregroundColor(.appTextSecondary)
            }
            Spacer()
        }
        .appCard()
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            Button(action: next) {
                Text(step == totalSteps - 1 ? "Gerar meu plano" : (step == 0 ? "Começar" : "Continuar"))
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!canContinue)
            .opacity(canContinue ? 1 : 0.5)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.appBackground.opacity(0.98))
    }

    private var canContinue: Bool {
        if step == 1 { return !name.trimmingCharacters(in: .whitespaces).isEmpty }
        if step == 4 { return !equipment.isEmpty }
        return true
    }

    private func next() {
        if step < totalSteps - 1 {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { step += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        let profile = existingProfile ?? UserProfile()
        profile.name = name.trimmingCharacters(in: .whitespaces)
        profile.age = age
        profile.heightCm = height
        profile.weightKg = weight
        profile.sex = sex
        profile.goal = goal
        profile.experience = experience
        profile.trainingDaysPerWeek = daysPerWeek
        profile.sessionDurationMin = duration
        profile.location = location
        profile.equipment = Array(equipment)
        profile.splitPreference = split
        profile.limitations = limitations
        profile.priorityMuscles = Array(priority)
        profile.avoidExercises = avoid
        profile.recoveryDaysRaw = [recoveryDay]
        profile.onboardingCompleted = true
        profile.updatedAt = Date()
        if existingProfile == nil { modelContext.insert(profile) }
        let initialWeight = BodyWeightEntry(date: Date(), weightKg: weight, note: "Peso inicial")
        modelContext.insert(initialWeight)
        try? modelContext.save()
        store.regeneratePlan(profile: profile, sessions: [], weights: [initialWeight], context: modelContext, reason: "Plano personalizado criado!")
        if store.assistantMessages.isEmpty {
            let first = profile.name.split(separator: " ").first.map(String.init) ?? "atleta"
            store.assistantMessages = [ChatMessage(role: "assistant", content: "Olá, \(first)! Sou seu assistente da Athletica AI. Posso ajustar seu treino, sugerir substituições, reorganizar sua semana e analisar seu progresso com base nos seus dados. Como posso ajudar hoje?")]
        }
    }

    private func loadExisting() {
        guard let p = existingProfile else { return }
        name = p.name; age = p.age; height = p.heightCm; weight = p.weightKg; sex = p.sex
        goal = p.goal; experience = p.experience; daysPerWeek = p.trainingDaysPerWeek; duration = p.sessionDurationMin
        location = p.location; equipment = Set(p.equipment); split = p.splitPreference
        limitations = p.limitations; priority = Set(p.priorityMuscles); avoid = p.avoidExercises
        recoveryDay = p.recoveryDaysRaw.first ?? 1
    }

    // MARK: - small helpers
    private func header(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(AppFont.title()).foregroundColor(.appText)
            Text(subtitle).font(AppFont.body()).foregroundColor(.appTextSecondary)
        }
    }
    private func fieldLabel(_ t: String) -> some View { Text(t).font(AppFont.bodyBold()).foregroundColor(.appText) }
    private func numberCard(title: String, value: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Text(title).font(AppFont.caption()).foregroundColor(.appTextSecondary)
            Text(value).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(.appText)
            HStack(spacing: 16) {
                Button(action: minus) { Image(systemName: "minus").frame(width: 34, height: 34).background(Color.appSurface).clipShape(Circle()) }
                Button(action: plus) { Image(systemName: "plus").frame(width: 34, height: 34).background(Color.appAccent.opacity(0.2)).clipShape(Circle()) }
            }.foregroundColor(.appText)
        }.frame(maxWidth: .infinity).appCard()
    }
    private func infoBox(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill").foregroundColor(.appAccent)
            Text(text).font(AppFont.small()).foregroundColor(.appTextSecondary).fixedSize(horizontal: false, vertical: true)
        }.padding(14).background(Color.appAccent.opacity(0.08)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appAccent.opacity(0.25))).clipShape(RoundedRectangle(cornerRadius: 14))
    }
    private func textArea(_ placeholder: String, text: Binding<String>) -> some View {
        ZStack(alignment: .topLeading) {
            if text.wrappedValue.isEmpty { Text(placeholder).foregroundColor(.appTextSecondary.opacity(0.6)).padding(.horizontal, 12).padding(.vertical, 14) }
            TextEditor(text: text).scrollContentBackground(.hidden).foregroundColor(.appText).frame(minHeight: 80).padding(8)
        }.background(Color.appCard).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder)).clipShape(RoundedRectangle(cornerRadius: 14))
    }
    private func summaryRow(_ k: String, _ v: String) -> some View {
        HStack { Text(k).font(AppFont.caption()).foregroundColor(.appTextSecondary); Spacer(); Text(v).font(AppFont.caption()).foregroundColor(.appText).multilineTextAlignment(.trailing) }
    }
}
