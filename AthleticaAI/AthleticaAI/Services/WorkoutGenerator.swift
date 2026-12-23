import Foundation

struct WorkoutGenerator {
    struct GenerationContext {
        let profile: UserProfile
        let recentSessions: [WorkoutSessionRecord]
        let weightHistory: [BodyWeightEntry]
    }

    static func generatePlan(context: GenerationContext) -> WorkoutPlanPayload {
        let p = context.profile
        let split = resolveSplit(profile: p)
        let days = buildWeek(split: split, profile: p, recent: context.recentSessions)
        let explanation = buildExplanation(profile: p, split: split)
        return WorkoutPlanPayload(createdAt: Date(), goalRaw: p.goal.rawValue, splitName: split.name, explanation: explanation, days: days)
    }

    // MARK: - Split
    private struct SplitTemplate { let name: String; let dayFocuses: [DayFocus] }
    private struct DayFocus { let title: String; let focus: String; let muscles: [MuscleGroup] }

    private static func resolveSplit(profile: UserProfile) -> SplitTemplate {
        let days = max(2, min(6, profile.trainingDaysPerWeek))
        let pref = profile.splitPreference
        switch pref {
        case .fullBody:
            return fullBody(days: days)
        case .upperLower:
            return upperLower(days: days)
        case .pushPullLegs:
            return ppl(days: days)
        case .aiRecommended:
            if days <= 3 { return fullBody(days: days) }
            if days == 4 { return upperLower(days: days) }
            return ppl(days: days)
        }
    }

    private static func fullBody(days: Int) -> SplitTemplate {
        let focus = DayFocus(title: "Full Body", focus: "Corpo inteiro", muscles: MuscleGroup.allCases)
        let names = ["Full Body A", "Full Body B", "Full Body C", "Full Body D", "Full Body E", "Full Body F"]
        return SplitTemplate(name: "Full Body", dayFocuses: (0..<days).map { DayFocus(title: names[$0], focus: "Corpo inteiro", muscles: focus.muscles) })
    }

    private static func upperLower(days: Int) -> SplitTemplate {
        let upper = DayFocus(title: "Superior", focus: "Peito, costas, ombros e braços", muscles: [.chest, .back, .shoulders, .biceps, .triceps, .forearms])
        let lower = DayFocus(title: "Inferior", focus: "Pernas e glúteos", muscles: [.quadriceps, .hamstrings, .glutes, .calves, .abs])
        var arr: [DayFocus] = []
        for i in 0..<days { arr.append(i % 2 == 0 ? upper : lower) }
        // make titles unique
        var u = 0, l = 0
        arr = arr.map { f in
            var x = f
            if f.title == "Superior" { u += 1; x = DayFocus(title: "Superior \(letter(u))", focus: f.focus, muscles: f.muscles) }
            else { l += 1; x = DayFocus(title: "Inferior \(letter(l))", focus: f.focus, muscles: f.muscles) }
            return x
        }
        return SplitTemplate(name: "Superior/Inferior", dayFocuses: arr)
    }

    private static func ppl(days: Int) -> SplitTemplate {
        let push = DayFocus(title: "Push", focus: "Peito, ombros e tríceps", muscles: [.chest, .shoulders, .triceps])
        let pull = DayFocus(title: "Pull", focus: "Costas e bíceps", muscles: [.back, .biceps, .forearms])
        let legs = DayFocus(title: "Legs", focus: "Pernas, glúteos e core", muscles: [.quadriceps, .hamstrings, .glutes, .calves, .abs])
        let base = [push, pull, legs]
        let arr = (0..<days).map { base[$0 % 3] }
        var c = [String:Int]()
        let labeled = arr.map { f -> DayFocus in
            c[f.title, default: 0] += 1
            let n = c[f.title]!
            let suffix = days > 3 ? " \(letter(n))" : ""
            return DayFocus(title: f.title + suffix, focus: f.focus, muscles: f.muscles)
        }
        return SplitTemplate(name: "Push/Pull/Legs", dayFocuses: labeled)
    }

    private static func letter(_ n: Int) -> String { ["A","B","C","D","E","F"][max(0, min(5, n-1))] }

    // MARK: - Week build
    private static func buildWeek(split: SplitTemplate, profile: UserProfile, recent: [WorkoutSessionRecord]) -> [DayPlan] {
        let weekdays = trainingWeekdays(count: split.dayFocuses.count, recovery: profile.recoveryDaysRaw)
        let short = ["Dom","Seg","Ter","Qua","Qui","Sex","Sáb"]
        var plans: [DayPlan] = []
        var focusIndex = 0
        for day in 1...7 {
            let name = short[day-1]
            if let idx = weekdays.firstIndex(of: day), focusIndex < split.dayFocuses.count {
                let focus = split.dayFocuses[focusIndex]
                focusIndex += 1
                let exs = buildExercises(for: focus, profile: profile, recent: recent)
                let est = estimateMinutes(exercises: exs, profile: profile)
                let rationale = dayRationale(focus: focus, profile: profile)
                plans.append(DayPlan(weekdayIndex: day, shortName: name, title: focus.title, focus: focus.focus, isRest: false, estimatedMinutes: est, exercises: exs, rationale: rationale))
            } else {
                plans.append(DayPlan(weekdayIndex: day, shortName: name, title: "Descanso", focus: "Recuperação", isRest: true, estimatedMinutes: 0, exercises: [], rationale: "Dia reservado para recuperação muscular, sono de qualidade e alimentação adequada."))
            }
        }
        return plans
    }

    private static func trainingWeekdays(count: Int, recovery: [Int]) -> [Int] {
        // Prefer Mon-Sat pattern, avoid Sunday (1) as default rest and respect recoveryDaysRaw
        let preferred = [2,3,4,5,6,7,1] // Seg..Sáb, Dom
        let recoverySet = Set(recovery)
        var available = preferred.filter { !recoverySet.contains($0) }
        if available.count < count {
            // relax: allow recovery days except keep at least one rest day if possible
            available = preferred
        }
        // spread out: pick evenly
        if available.isEmpty { return [] }
        var picked: [Int] = []
        let step = Double(available.count) / Double(max(1, count))
        for i in 0..<count {
            let idx = min(available.count - 1, Int(round(Double(i) * step)))
            picked.append(available[idx])
        }
        // dedupe while preserving order, fill gaps
        var seen = Set<Int>()
        var unique: [Int] = []
        for d in picked { if !seen.contains(d) { unique.append(d); seen.insert(d) } }
        for d in available where unique.count < count {
            if !seen.contains(d) { unique.append(d); seen.insert(d) }
        }
        return Array(unique.prefix(count)).sorted { order($0) < order($1) }
    }

    private static func order(_ weekday: Int) -> Int {
        // Monday-first ordering for scheduling
        let map = [2:0,3:1,4:2,5:3,6:4,7:5,1:6]
        return map[weekday] ?? 9
    }

    // MARK: - Exercise selection
    private static func buildExercises(for focus: DayFocus, profile: UserProfile, recent: [WorkoutSessionRecord]) -> [PlannedExercise] {
        let goal = profile.goal
        let exp = profile.experience
        let isMinor = profile.isMinor
        let avoidTokens = profile.avoidExercises.lowercased().split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let limitationTokens = profile.limitations.lowercased().split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }

        let allowed = ExerciseCatalog.all.filter { ex in
            let eqOk = ex.equipment.contains(where: { profile.equipment.contains($0) }) || ex.equipment.contains(.bodyweight)
            let locOk = ex.location.contains(profile.location)
            let notAvoided = !avoidTokens.contains(where: { ex.name.lowercased().contains($0) || ex.id.lowercased().contains($0) })
            let notContra = limitationTokens.isEmpty || !ex.contraindications.contains(where: { c in limitationTokens.contains(where: { $0.contains(c) || c.contains($0) }) })
            let diffOk = ex.difficulty == .beginner || (exp != .beginner)
            return eqOk && locOk && notAvoided && notContra && diffOk
        }

        let perMuscle = setsPerMuscle(goal: goal, exp: exp, isMinor: isMinor)
        let prio = Set(profile.priorityMuscles)
        var selected: [PlannedExercise] = []
        var order = 1
        let muscles = focus.muscles
        // prioritize compounds first
        for muscle in muscles {
            let pool = allowed.filter { $0.primaryMuscle == muscle }
            if pool.isEmpty { continue }
            let compounds = pool.filter { $0.isCompound }
            let isolations = pool.filter { !$0.isCompound }
            var picks: [Exercise] = []
            if let c = compounds.first { picks.append(c) }
            if let i = isolations.first { picks.append(i) }
            // extra volume for priority muscles
            if prio.contains(muscle), picks.count < 3, let extra = (compounds + isolations).first(where: { !picks.contains($0) }) {
                picks.append(extra)
            }
            // for full body keep it compact (1 per muscle)
            let maxPerMuscle = muscles.count > 5 ? 1 : (prio.contains(muscle) ? min(3, picks.count) : min(2, picks.count))
            picks = Array(picks.prefix(maxPerMuscle))

            for ex in picks {
                let sets = adjustedSets(base: perMuscle, isCompound: ex.isCompound, isPriority: prio.contains(muscle), isMinor: isMinor, totalMuscles: muscles.count)
                let (repsMin, repsMax, rest, rir) = prescription(goal: goal, exp: exp, isCompound: ex.isCompound, isMinor: isMinor)
                let suggested = suggestedLoad(for: ex.id, recent: recent, goal: goal)
                let altNames = ex.alternatives.compactMap { ExerciseCatalog.byId($0)?.name }
                let sec = ex.secondaryMuscles.map { $0.label }
                selected.append(PlannedExercise(
                    exerciseId: ex.id, name: ex.name, muscleGroup: ex.primaryMuscle.label, secondaryMuscles: sec,
                    sets: sets, repsMin: repsMin, repsMax: repsMax, restSeconds: rest, rir: rir,
                    suggestedLoadKg: suggested, instructions: ex.instructions.joined(separator: " "),
                    tips: ex.tips, alternatives: Array(altNames.prefix(2)), order: order
                ))
                order += 1
            }
        }
        // Limit total exercises based on session duration
        let maxExercises = max(4, min(10, profile.sessionDurationMin / 6))
        if selected.count > maxExercises { selected = Array(selected.prefix(maxExercises)) }
        // re-number
        for i in selected.indices { selected[i].order = i + 1 }
        return selected
    }

    private static func setsPerMuscle(goal: FitnessGoal, exp: ExperienceLevel, isMinor: Bool) -> Int {
        if isMinor { return 2 }
        switch (goal, exp) {
        case (.strength, .beginner): return 3
        case (.strength, _): return 4
        case (.hypertrophy, .beginner): return 3
        case (.hypertrophy, .intermediate): return 4
        case (.hypertrophy, .advanced): return 4
        case (.endurance, _): return 3
        case (.fatLoss, _): return 3
        case (.athletic, _): return 3
        default: return 3
        }
    }

    private static func adjustedSets(base: Int, isCompound: Bool, isPriority: Bool, isMinor: Bool, totalMuscles: Int) -> Int {
        var s = base
        if !isCompound { s = max(2, s - 1) }
        if isPriority { s += 1 }
        if isMinor { s = min(s, 3) }
        if totalMuscles > 5 { s = min(s, 3) } // full body compact
        return max(2, min(5, s))
    }

    private static func prescription(goal: FitnessGoal, exp: ExperienceLevel, isCompound: Bool, isMinor: Bool) -> (Int, Int, Int, Int) {
        if isMinor {
            // safe, technique-focused prescriptions for minors
            return (10, 15, isCompound ? 90 : 60, 3)
        }
        switch goal {
        case .strength:
            return isCompound ? (3, 6, 180, exp == .advanced ? 1 : 2) : (6, 10, 120, 2)
        case .hypertrophy:
            return isCompound ? (6, 10, 120, 2) : (8, 12, 75, 1)
        case .endurance:
            return (12, 20, 45, 2)
        case .fatLoss:
            return isCompound ? (8, 12, 75, 2) : (12, 15, 45, 2)
        case .athletic:
            return isCompound ? (4, 8, 150, 2) : (8, 12, 75, 2)
        case .weightGain:
            return isCompound ? (6, 10, 120, 2) : (10, 15, 75, 2)
        case .generalFitness, .maintenance:
            return isCompound ? (8, 12, 90, 2) : (10, 15, 60, 2)
        }
    }

    private static func suggestedLoad(for exerciseId: String, recent: [WorkoutSessionRecord], goal: FitnessGoal) -> Double? {
        // Look up last performance for this exercise
        let allEntries: [(Date, ExerciseLogEntry)] = recent.sorted { $0.date > $1.date }.flatMap { rec in
            (rec.payload?.entries ?? []).filter { $0.exerciseId == exerciseId }.map { (rec.date, $0) }
        }
        guard let last = allEntries.first else { return nil }
        let bestSet = last.1.sets.filter { $0.completed && $0.weightKg > 0 }.max { ($0.weightKg * Double($0.reps)) < ($1.weightKg * Double($1.reps)) }
        guard let best = bestSet else { return nil }
        // Progressive overload: if reps were high, suggest small increase
        let avgReps = Double(last.1.sets.filter{$0.completed}.map{$0.reps}.reduce(0,+)) / Double(max(1, last.1.sets.filter{$0.completed}.count))
        if avgReps >= 12 && goal != .endurance {
            return roundToStep(best.weightKg * 1.025)
        }
        return best.weightKg
    }

    private static func roundToStep(_ value: Double) -> Double {
        let step = 2.5
        return (value / step).rounded() * step
    }

    private static func estimateMinutes(exercises: [PlannedExercise], profile: UserProfile) -> Int {
        let totalSets = exercises.reduce(0) { $0 + $1.sets }
        let avgRest = exercises.isEmpty ? 60 : exercises.reduce(0) { $0 + $1.restSeconds } / exercises.count
        let workSeconds = totalSets * 40
        let restSeconds = totalSets * avgRest
        let total = (workSeconds + restSeconds) / 60 + 8 // warmup buffer
        return min(profile.sessionDurationMin + 10, max(25, total))
    }

    private static func dayRationale(focus: DayFocus, profile: UserProfile) -> String {
        let goalText: String
        switch profile.goal {
        case .hypertrophy: goalText = "hipertrofia, com volume moderado-alto e repetições de 6 a 12"
        case .strength: goalText = "força, com cargas mais altas e repetições baixas"
        case .fatLoss: goalText = "emagrecimento, mantendo intensidade e bom gasto calórico"
        case .endurance: goalText = "resistência muscular, com repetições mais altas e descansos curtos"
        case .athletic: goalText = "performance atlética, priorizando movimentos compostos e potência"
        case .weightGain: goalText = "ganho de peso, com foco em progressão de carga e volume"
        case .generalFitness: goalText = "condicionamento geral, com equilíbrio entre força e resistência"
        case .maintenance: goalText = "manutenção, equilibrando volume e recuperação"
        }
        let expText = profile.experience == .beginner ? "Como você está em nível iniciante, o plano prioriza técnica, movimentos seguros e progressão gradual." : (profile.experience == .intermediate ? "No nível intermediário, o volume e a progressão foram ajustados para continuar evoluindo." : "No nível avançado, o plano usa maior densidade de treino e controle de esforço para estimular novas adaptações.")
        let prio = profile.priorityMuscles.isEmpty ? "" : " Há ênfase extra em: \(profile.priorityMuscles.map{$0.label}.joined(separator: ", "))."
        let minor = profile.isMinor ? " Por segurança, o volume foi mantido moderado e a progressão deve ser feita com supervisão qualificada." : ""
        return "Sessão focada em \(focus.focus.lowercased()) para o objetivo de \(goalText). \(expText)\(prio)\(minor)"
    }

    private static func buildExplanation(profile: UserProfile, split: SplitTemplate) -> String {
        let freq = "Frequência de \(profile.trainingDaysPerWeek) dia(s) por semana com divisão \(split.name)."
        let goal = "Objetivo principal: \(profile.goal.label)."
        let level = "Nível: \(profile.experience.label)."
        let recovery = "Os dias de descanso foram distribuídos para favorecer recuperação e consistência."
        let science = "A seleção prioriza exercícios compostos, volume semanal adequado por grupo muscular e progressão gradual de carga conforme seu histórico."
        let safety = profile.isMinor ? " Como você é menor de idade, o plano evita prescrição agressiva e recomenda acompanhamento de um profissional qualificado." : ""
        let limits = profile.limitations.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : " Limitações informadas foram consideradas para evitar exercícios desconfortáveis."
        return "\(freq) \(goal) \(level) \(recovery) \(science)\(safety)\(limits)"
    }
}
