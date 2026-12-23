import SwiftUI
import SwiftData
import Combine

struct WorkoutSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var store: AppStore
    @Bindable var profile: UserProfile
    let dayPlan: DayPlan

    @State private var entries: [ExerciseLogEntry] = []
    @State private var expanded: Set<UUID> = []
    @State private var startedAt = Date()
    @State private var elapsedSeconds = 0
    @State private var timerRunning = true
    @State private var tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var restRemaining = 0
    @State private var restTotal = 0
    @State private var restRunning = false
    @State private var showReplaceFor: ExerciseLogEntry? = nil
    @State private var showFinishConfirm = false
    @State private var showSummary = false
    @State private var finishedPayload: WorkoutSessionPayload? = nil
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        sessionHeader
                        if restRunning || restRemaining > 0 { restTimerCard }
                        ForEach($entries) { $entry in
                            exerciseCard(entry: $entry)
                        }
                        finishButton
                    }
                    .padding(20)
                    .padding(.bottom, 40)
                }
                .appScreenBackground()
            }
            .navigationTitle("Treino do dia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fechar") { dismiss() }.foregroundColor(.appTextSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { timerRunning.toggle() } label: {
                        Image(systemName: timerRunning ? "pause.circle" : "play.circle").foregroundColor(.appAccent)
                    }
                }
            }
            .onAppear { setup() }
            .onReceive(tick) { _ in
                if timerRunning { elapsedSeconds += 1 }
                if restRunning && restRemaining > 0 {
                    restRemaining -= 1
                    if restRemaining == 0 { restRunning = false }
                }
            }
            .sheet(item: $showReplaceFor) { entry in
                ReplaceExerciseSheet(entry: entry) { newExercise in
                    replace(entryId: entry.id, with: newExercise)
                }
            }
            .alert("Concluir treino?", isPresented: $showFinishConfirm) {
                Button("Concluir", role: .destructive) { finishWorkout() }
                Button("Continuar treinando", role: .cancel) {}
            } message: {
                Text("Seu treino será salvo no histórico com as séries registradas.")
            }
            .sheet(isPresented: $showSummary) {
                if let finishedPayload { WorkoutSummaryView(payload: finishedPayload) { dismiss() } }
            }
        }
    }

    private var sessionHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(dayPlan.title).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(.appText)
                    Text(dayPlan.focus).font(AppFont.body()).foregroundColor(.appTextSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(formatClock(elapsedSeconds))
                        .font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(.appAccent)
                    Text("duração").font(AppFont.small()).foregroundColor(.appTextSecondary)
                }
            }
            HStack(spacing: 10) {
                TagLabel(text: "\(completedSetsCount())/\(totalSetsCount()) séries")
                TagLabel(text: "\(dayPlan.estimatedMinutes) min estimados", color: .white.opacity(0.85))
                TagLabel(text: profile.goal.label)
            }
            ProgressView(value: sessionProgress())
                .tint(.appAccent)
        }
        .appCard()
    }

    private var restTimerCard: some View {
        HStack(spacing: 16) {
            ProgressRing(progress: restTotal == 0 ? 0 : Double(restRemaining) / Double(restTotal), size: 58, line: 6, label: "\(restRemaining)s")
            VStack(alignment: .leading, spacing: 4) {
                Text("Descanso").font(AppFont.bodyBold()).foregroundColor(.appText)
                Text(restRunning ? "Respire e prepare-se para a próxima série." : "Descanso pausado.")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary)
            }
            Spacer()
            Button { restRunning.toggle() } label: {
                Image(systemName: restRunning ? "pause.fill" : "play.fill")
                    .foregroundColor(.appText).frame(width: 38, height: 38).background(Color.appSurface).clipShape(Circle())
            }
            Button { restRemaining += 15; restTotal = max(restTotal, restRemaining) } label: {
                Text("+15s").font(AppFont.small()).foregroundColor(.appAccent)
            }
        }
        .appCard()
    }

    private func exerciseCard(entry: Binding<ExerciseLogEntry>) -> some View {
        let item = entry.wrappedValue
        let isExpanded = expanded.contains(item.id)
        return VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                    if isExpanded { expanded.remove(item.id) } else { expanded.insert(item.id) }
                }
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(item.completed ? Color.appAccent.opacity(0.2) : Color.appSurface).frame(width: 44, height: 44)
                        Image(systemName: item.completed ? "checkmark.circle.fill" : (item.skipped ? "forward.fill" : "dumbbell.fill"))
                            .foregroundColor(item.completed ? .appAccent : .appTextSecondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name).font(AppFont.bodyBold()).foregroundColor(.appText).multilineTextAlignment(.leading)
                        let rest = dayPlan.exercises.first(where: { $0.exerciseId == item.exerciseId })?.restLabel ?? "—"
                        let rir = dayPlan.exercises.first(where: { $0.exerciseId == item.exerciseId })?.rir
                        let rirText = rir.map { " • RIR \($0)" } ?? ""
                        Text("\(item.muscleGroup) • \(item.targetSets) x \(item.targetReps) • \(rest)\(rirText)")
                            .font(AppFont.small()).foregroundColor(.appTextSecondary).multilineTextAlignment(.leading)
                        if let load = item.suggestedLoadKg, load > 0 {
                            Text("Carga sugerida: \(formatDecimal(load, digits: 1)) kg")
                                .font(.system(size: 11, weight: .semibold)).foregroundColor(.appAccent)
                        }
                    }
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down").foregroundColor(.appTextSecondary)
                }
            }

            if isExpanded {
                if let catalog = ExerciseCatalog.byId(item.exerciseId) {
                    Text(catalog.instructions.joined(separator: " "))
                        .font(AppFont.small()).foregroundColor(.appTextSecondary).lineSpacing(3)
                    Text("Dica: \(catalog.tips)")
                        .font(AppFont.small()).foregroundColor(.appAccent.opacity(0.9))
                }

                VStack(spacing: 10) {
                    HStack {
                        Text("Série").font(AppFont.small()).foregroundColor(.appTextSecondary).frame(width: 44, alignment: .leading)
                        Text("Carga (kg)").font(AppFont.small()).foregroundColor(.appTextSecondary).frame(maxWidth: .infinity)
                        Text("Reps").font(AppFont.small()).foregroundColor(.appTextSecondary).frame(width: 60)
                        Text("OK").font(AppFont.small()).foregroundColor(.appTextSecondary).frame(width: 40)
                    }
                    ForEach(entry.sets.indices, id: \.self) { idx in
                        setRow(entry: entry, idx: idx)
                    }
                }
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                HStack(spacing: 10) {
                    actionButton("Adicionar série", icon: "plus") {
                        let next = (entry.wrappedValue.sets.last?.setIndex ?? 0) + 1
                        entry.wrappedValue.sets.append(SetLog(setIndex: next, reps: 0, weightKg: entry.wrappedValue.suggestedLoadKg ?? 0, completed: false, rir: nil))
                    }
                    actionButton("Descanso", icon: "timer") {
                        startRest(seconds: restFor(exerciseId: item.exerciseId))
                    }
                }
                HStack(spacing: 10) {
                    actionButton("Substituir", icon: "arrow.triangle.2.circlepath") { showReplaceFor = item }
                    actionButton(item.skipped ? "Desfazer pular" : "Pular", icon: "forward.fill") {
                        entry.wrappedValue.skipped.toggle()
                        if entry.wrappedValue.skipped { entry.wrappedValue.completed = false }
                    }
                }

                TextField("Observação do exercício (opcional)", text: entry.notes)
                    .textFieldStyle(.plain)
                    .font(AppFont.small())
                    .foregroundColor(.appText)
                    .padding(12)
                    .background(Color.appSurface)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appBorder))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Button {
                    entry.wrappedValue.completed.toggle()
                    if entry.wrappedValue.completed { entry.wrappedValue.skipped = false }
                } label: {
                    HStack {
                        Image(systemName: entry.wrappedValue.completed ? "checkmark.circle.fill" : "circle")
                        Text(entry.wrappedValue.completed ? "Exercício concluído" : "Marcar exercício como concluído")
                    }
                    .font(AppFont.bodyBold())
                    .foregroundColor(entry.wrappedValue.completed ? .appAccent : .appText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(entry.wrappedValue.completed ? Color.appAccent.opacity(0.12) : Color.appSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .appCard()
    }

    private func setRow(entry: Binding<ExerciseLogEntry>, idx: Int) -> some View {
        let binding = entry.sets[idx]
        return HStack(spacing: 10) {
            Text("\(binding.setIndex.wrappedValue)")
                .font(AppFont.bodyBold()).foregroundColor(.appTextSecondary)
                .frame(width: 44, alignment: .leading)
            TextField("0", value: binding.weightKg, format: .number.locale(Locale(identifier: "pt_BR")))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .padding(.vertical, 10)
                .background(Color.appCard)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appBorder))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .foregroundColor(.appText)
            TextField("0", value: binding.reps, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .frame(width: 60)
                .padding(.vertical, 10)
                .background(Color.appCard)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appBorder))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .foregroundColor(.appText)
            Button {
                binding.completed.wrappedValue.toggle()
                if binding.completed.wrappedValue {
                    startRest(seconds: restFor(exerciseId: entry.wrappedValue.exerciseId))
                    maybeCompleteExercise(entry: entry)
                }
            } label: {
                Image(systemName: binding.completed.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(binding.completed.wrappedValue ? .appAccent : .appTextSecondary)
                    .frame(width: 40)
            }
        }
    }

    private func actionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) { Image(systemName: icon); Text(title) }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.appText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.appSurface)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.appBorder))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private var finishButton: some View {
        VStack(spacing: 10) {
            Button { showFinishConfirm = true } label: {
                HStack { Image(systemName: "flag.checkered"); Text("Finalizar treino") }
            }
            .buttonStyle(PrimaryButtonStyle())
            Text("Você pode finalizar mesmo se não concluiu todas as séries.")
                .font(AppFont.small()).foregroundColor(.appTextSecondary)
        }
        .padding(.top, 8)
    }

    // MARK: - Logic
    private func setup() {
        guard entries.isEmpty else { return }
        entries = dayPlan.exercises.map { ex in
            let sets = (1...max(1, ex.sets)).map { i in
                SetLog(setIndex: i, reps: ex.repsMin, weightKg: ex.suggestedLoadKg ?? 0, completed: false, rir: ex.rir)
            }
            return ExerciseLogEntry(exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, targetSets: ex.sets, targetReps: ex.repsLabel, suggestedLoadKg: ex.suggestedLoadKg, sets: sets, completed: false, skipped: false, notes: "")
        }
        if let first = entries.first { expanded.insert(first.id) }
    }

    private func startRest(seconds: Int) {
        restTotal = seconds
        restRemaining = seconds
        restRunning = true
    }

    private func restFor(exerciseId: String) -> Int {
        dayPlan.exercises.first { $0.exerciseId == exerciseId }?.restSeconds ?? 75
    }

    private func maybeCompleteExercise(entry: Binding<ExerciseLogEntry>) {
        if entry.wrappedValue.sets.allSatisfy({ $0.completed }) { entry.wrappedValue.completed = true }
    }

    private func replace(entryId: UUID, with exercise: Exercise) {
        guard let idx = entries.firstIndex(where: { $0.id == entryId }) else { return }
        let old = entries[idx]
        let prescription = WorkoutGeneratorPrescriptionAdapter.prescription(for: profile, exercise: exercise)
        let sets = (1...max(1, old.targetSets)).map { i in SetLog(setIndex: i, reps: prescription.repsMin, weightKg: old.suggestedLoadKg ?? 0, completed: false, rir: prescription.rir) }
        var updated = ExerciseLogEntry(exerciseId: exercise.id, name: exercise.name, muscleGroup: exercise.primaryMuscle.label, targetSets: old.targetSets, targetReps: "\(prescription.repsMin)-\(prescription.repsMax)", suggestedLoadKg: old.suggestedLoadKg, sets: sets, completed: false, skipped: false, notes: old.notes)
        updated.id = old.id
        entries[idx] = updated
    }

    private func finishWorkout() {
        timerRunning = false
        let payload = WorkoutSessionPayload(date: Date(), title: dayPlan.title, focus: dayPlan.focus, plannedMinutes: dayPlan.estimatedMinutes, durationSeconds: elapsedSeconds, entries: entries, notes: notes)
        store.saveSession(payload: payload, profile: profile, context: modelContext)
        finishedPayload = payload
        showSummary = true
    }

    private func completedSetsCount() -> Int { entries.flatMap { $0.sets }.filter { $0.completed }.count }
    private func totalSetsCount() -> Int { entries.flatMap { $0.sets }.count }
    private func sessionProgress() -> Double { let t = totalSetsCount(); return t == 0 ? 0 : Double(completedSetsCount()) / Double(t) }
    private func formatClock(_ s: Int) -> String { String(format: "%02d:%02d", s/60, s%60) }
}

// Small adapter to reuse generator logic for replacements
enum WorkoutGeneratorPrescriptionAdapter {
    static func prescription(for profile: UserProfile, exercise: Exercise) -> (repsMin: Int, repsMax: Int, rir: Int) {
        let isMinor = profile.isMinor
        if isMinor { return (10, 15, 3) }
        switch profile.goal {
        case .strength: return exercise.isCompound ? (3, 6, 2) : (6, 10, 2)
        case .hypertrophy: return exercise.isCompound ? (6, 10, 2) : (8, 12, 1)
        case .endurance: return (12, 20, 2)
        case .fatLoss: return exercise.isCompound ? (8, 12, 2) : (12, 15, 2)
        case .athletic: return exercise.isCompound ? (4, 8, 2) : (8, 12, 2)
        case .weightGain: return exercise.isCompound ? (6, 10, 2) : (10, 15, 2)
        case .generalFitness, .maintenance: return exercise.isCompound ? (8, 12, 2) : (10, 15, 2)
        }
    }
}
