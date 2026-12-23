import Foundation
import Security

struct AIServiceConfig {
    static let baseURLKey = "ai_base_url"
    static let modelKey = "ai_model"
    static let proxyNoteKey = "ai_use_proxy"

    static var baseURL: String {
        get { UserDefaults.standard.string(forKey: baseURLKey) ?? (Bundle.main.object(forInfoDictionaryKey: "AI_BASE_URL") as? String ?? "") }
        set { UserDefaults.standard.set(newValue, forKey: baseURLKey) }
    }
    static var model: String {
        get { UserDefaults.standard.string(forKey: modelKey) ?? (Bundle.main.object(forInfoDictionaryKey: "AI_MODEL") as? String ?? "gpt-4o-mini") }
        set { UserDefaults.standard.set(newValue, forKey: modelKey) }
    }
    static var apiKey: String {
        get { KeychainHelper.read(key: "ai_api_key") ?? "" }
        set { KeychainHelper.save(key: "ai_api_key", value: newValue) }
    }
    static var isConfigured: Bool {
        !baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

enum KeychainHelper {
    static func save(key: String, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key]
        SecItemDelete(query as CFDictionary)
        guard !value.isEmpty else { return }
        var attrs = query
        attrs[kSecValueData as String] = data
        SecItemAdd(attrs as CFDictionary, nil)
    }
    static func read(key: String) -> String? {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &out)
        guard status == errSecSuccess, let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

struct ChatMessage: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var role: String // user, assistant
    var content: String
    var createdAt: Date = Date()
}

enum AssistantAction {
    case none
    case regeneratePlan
    case replaceExercise(exerciseName: String)
    case prioritizeMuscle(MuscleGroup)
    case updateGoal(FitnessGoal)
    case missedWorkout
    case reorganizeWeek
}

struct AssistantReply {
    let message: String
    let action: AssistantAction
}

final class AIService {
    static let shared = AIService()
    private init() {}

    func reply(to userText: String, profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord]) async -> AssistantReply {
        // Try remote if configured
        if AIServiceConfig.isConfigured {
            do {
                let text = try await remoteReply(userText: userText, profile: profile, plan: plan, sessions: sessions)
                let action = Self.detectAction(from: userText)
                return AssistantReply(message: text, action: action)
            } catch {
                // fall back to local with a note
                let local = localReply(to: userText, profile: profile, plan: plan, sessions: sessions)
                return AssistantReply(message: local.message + "\n\n_(Não foi possível conectar ao serviço de IA no momento: \(error.localizedDescription). Resposta gerada localmente com base nos seus dados.)_", action: local.action)
            }
        }
        return localReply(to: userText, profile: profile, plan: plan, sessions: sessions)
    }

    private func remoteReply(userText: String, profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord]) async throws -> String {
        let base = AIServiceConfig.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: base.hasSuffix("/") ? base + "chat/completions" : base + "/chat/completions") else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(AIServiceConfig.apiKey)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 30

        let system = systemPrompt(profile: profile, plan: plan, sessions: sessions)
        let body: [String: Any] = [
            "model": AIServiceConfig.model,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": userText]
            ],
            "temperature": 0.7
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 429 { throw NSError(domain: "AIService", code: 429, userInfo: [NSLocalizedDescriptionKey: "Limite de uso atingido (429). Tente novamente em instantes."]) }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "Erro desconhecido"
            throw NSError(domain: "AIService", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Erro \(http.statusCode): \(msg.prefix(180))"])
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = json?["choices"] as? [[String: Any]]
        let message = choices?.first?["message"] as? [String: Any]
        let content = message?["content"] as? String
        guard let content, !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NSError(domain: "AIService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Resposta vazia do serviço de IA."])
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func systemPrompt(profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord]) -> String {
        var lines: [String] = []
        lines.append("Você é o assistente de treino do aplicativo Athletica AI. Responda SEMPRE em português do Brasil, com linguagem natural, clara e segura.")
        lines.append("Use apenas os dados fornecidos. Nunca invente histórico de treino, medidas ou dores que o usuário não informou.")
        lines.append("Não faça diagnóstico médico. Se houver dor, lesão ou condição médica, oriente buscar um profissional de saúde/educação física.")
        lines.append("Dê recomendações práticas de musculação e condicionamento físico, com base em princípios de ciência do exercício.")
        if let p = profile {
            lines.append("Perfil: nome=\(p.name), idade=\(p.age), altura=\(p.heightCm)cm, peso=\(p.weightKg)kg, objetivo=\(p.goal.label), nível=\(p.experience.label), dias/semana=\(p.trainingDaysPerWeek), duração=\(p.sessionDurationMin)min, local=\(p.location.label), equipamentos=\(p.equipment.map{$0.label}.joined(separator: ", ")), limitações=\(p.limitations.isEmpty ? "nenhuma" : p.limitations), prioridades=\(p.priorityMuscles.isEmpty ? "nenhuma" : p.priorityMuscles.map{$0.label}.joined(separator: ", ")).")
            if p.isMinor { lines.append("O usuário é menor de idade: evite prescrição agressiva, priorize segurança e supervisão qualificada.") }
        }
        if let plan {
            let daySummary = plan.days.map { d in d.isRest ? "\(d.shortName): descanso" : "\(d.shortName): \(d.title) (\(d.exercises.count) exercícios)" }.joined(separator: "; ")
            lines.append("Plano atual: divisão \(plan.splitName). Semana: \(daySummary).")
        }
        if sessions.isEmpty {
            lines.append("Histórico: nenhum treino concluído ainda.")
        } else {
            let last = sessions.sorted { $0.date > $1.date }.prefix(5)
            let hist = last.map { s in "\(formatDate(s.date)): \(s.title), volume \(Int(s.totalVolumeKg))kg, \(s.totalSets) séries" }.joined(separator: " | ")
            lines.append("Histórico recente: \(hist)")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Local fallback (functional without API key)
    func localReply(to userText: String, profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord]) -> AssistantReply {
        let t = userText.folding(options: .diacriticInsensitive, locale: .current).lowercased()

        if containsAny(t, ["dor", "lesao", "lesão", "machuc", "inflam", "medico", "médico"]) {
            return AssistantReply(message: "Senti muito que você esteja desconfortável. Eu não posso diagnosticar lesões ou condições médicas. Se a dor persistir, piorar ou limitar seus movimentos, procure um médico ou fisioterapeuta. Enquanto isso, evite exercícios que causem dor, reduza carga/volume e priorize movimentos confortáveis. Se quiser, me diga qual movimento incomoda e eu ajusto seu treino para evitar sobrecarga nessa região.", action: .none)
        }

        if containsAny(t, ["falta", "perdi", "faltei", "nao treinei", "não treinei", "pulei"]) {
            let msg = missedWorkoutAdvice(profile: profile, plan: plan, sessions: sessions)
            return AssistantReply(message: msg, action: .missedWorkout)
        }

        if containsAny(t, ["trocar", "substituir", "substitua", "troque"]) {
            let ex = findExerciseMention(in: userText)
            if let ex {
                let alts = ex.alternatives.compactMap { ExerciseCatalog.byId($0)?.name }
                let altText = alts.isEmpty ? "não encontrei uma alternativa cadastrada" : alts.joined(separator: ", ")
                return AssistantReply(message: "Posso substituir **\(ex.name)**. Alternativas compatíveis no seu catálogo: \(altText). Para aplicar no seu plano, toque em \"Gerar novo plano\" no treino ou ajuste pelo card do exercício na tela do treino. Se quiser, me diga qual alternativa você prefere.", action: .replaceExercise(exerciseName: ex.name))
            }
            return AssistantReply(message: "Claro — qual exercício você quer substituir e por qual outro? Se preferir, me diga o grupo muscular e eu sugiro opções.", action: .none)
        }

        if containsAny(t, ["priorizar", "foco em", "mais peito", "mais ombro", "mais costas", "mais perna", "mais gluteo", "mais glúteo", "mais braco", "mais braço"]) {
            let muscle = detectMuscle(in: t)
            if let muscle {
                return AssistantReply(message: "Entendido. Vou priorizar **\(muscle.label)** no seu próximo plano, aumentando levemente o volume semanal e mantendo recuperação adequada. Toque em \"Aplicar ajuste\" abaixo para regenerar seu plano com esse foco.", action: .prioritizeMuscle(muscle))
            }
            return AssistantReply(message: "Qual grupo muscular você quer priorizar? (peito, costas, ombros, bíceps, tríceps, quadríceps, posteriores, glúteos, panturrilhas ou abdômen)", action: .none)
        }

        if containsAny(t, ["reorganizar", "semana", "agenda", "dias de treino", "mudar dias"]) {
            return AssistantReply(message: "Posso reorganizar sua semana respeitando seus dias disponíveis e recuperação. A melhor estratégia é manter pelo menos 1 dia de descanso entre sessões muito exigentes para o mesmo grupo muscular. Se quiser, confirme sua frequência em Perfil > Editar perfil e depois toque em \"Aplicar ajuste\" para eu regenerar a semana.", action: .reorganizeWeek)
        }

        if containsAny(t, ["platô", "plato", "estagnei", "não evolui", "nao evolui", "parou de evoluir"]) {
            let msg = plateauAdvice(profile: profile, sessions: sessions)
            return AssistantReply(message: msg, action: .none)
        }

        if containsAny(t, ["peito", "treino de peito", "peitoral"]) && containsAny(t, ["melhor", "eficiente", "eficaz", "forte", "crescer"]) {
            return AssistantReply(message: chestAdvice(profile: profile, sessions: sessions), action: .none)
        }

        if containsAny(t, ["frequencia", "frequência", "quantas vezes", "vezes por semana"]) {
            return AssistantReply(message: frequencyAdvice(profile: profile, plan: plan), action: .none)
        }

        if containsAny(t, ["gerar", "novo plano", "montar treino", "criar treino", "refazer plano"]) {
            return AssistantReply(message: "Posso gerar um novo plano personalizado com base no seu perfil atual. Vou considerar seu objetivo, nível, equipamentos e dias disponíveis. Toque em \"Aplicar ajuste\" para criar o novo plano agora.", action: .regeneratePlan)
        }

        if containsAny(t, ["progresso", "evolucao", "evolução", "como estou"]) {
            return AssistantReply(message: progressSummary(profile: profile, sessions: sessions), action: .none)
        }

        // Default contextual answer
        return AssistantReply(message: defaultAdvice(profile: profile, plan: plan, sessions: sessions, question: userText), action: .none)
    }

    // MARK: - Advice helpers
    private func missedWorkoutAdvice(profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord]) -> String {
        let last = sessions.sorted { $0.date > $1.date }.first
        var msg = "Sem problema — consistência ao longo das semanas importa mais do que um dia isolado. "
        if let plan, let next = nextTrainingDay(plan: plan) {
            msg += "O melhor caminho é retomar no próximo treino planejado (**\(next.title)**, \(next.shortName)) sem tentar compensar dobrando volume no mesmo dia. "
        } else {
            msg += "Retome no próximo dia de treino sem compensar com volume excessivo. "
        }
        if let last {
            msg += "Seu último treino registrado foi em \(formatDate(last.date)) (\(last.title)). "
        }
        msg += "Se você perdeu por cansaço, priorize sono e recuperação; se foi por falta de tempo, faça uma versão reduzida (2-3 exercícios compostos) mantendo a qualidade técnica."
        return msg
    }

    private func plateauAdvice(profile: UserProfile?, sessions: [WorkoutSessionRecord]) -> String {
        let recent = sessions.sorted { $0.date > $1.date }.prefix(8)
        var base = "Platôs são normais. Para sair deles, vale revisar quatro pontos: 1) progressão de carga/reps (sobrecarga progressiva), 2) volume semanal suficiente, 3) qualidade do sono e recuperação, 4) execução técnica. "
        if recent.count >= 4 {
            let avgVolume = Int(recent.map { $0.totalVolumeKg }.reduce(0,+) / Double(recent.count))
            base += "Nos seus últimos \(recent.count) treinos registrados, o volume médio foi de \(avgVolume) kg por sessão. "
        } else {
            base += "Ainda há poucos treinos registrados para comparar tendência de carga; continue registrando peso e repetições para eu avaliar melhor. "
        }
        base += "Sugestão prática: mantenha o mesmo exercício por 4-6 semanas, tente adicionar 1-2 reps por série ou aumentar 2,5% da carga quando terminar as séries com 1-2 RIR. Se o cansaço estiver alto, uma semana de deload (reduzir volume em ~40%) pode ajudar."
        return base
    }

    private func chestAdvice(profile: UserProfile?, sessions: [WorkoutSessionRecord]) -> String {
        var msg = "Para deixar o treino de peito mais eficiente: priorize um composto pesado (supino reto ou inclinado) no início, trabalhe na faixa de 6-12 reps com 1-2 RIR, e complemente com um exercício de alongamento (crucifixo/crossover). "
        msg += "Mantenha as escápulas retraídas, controle a descida e evite quicar a barra. "
        if let p = profile, p.priorityMuscles.contains(.chest) {
            msg += "Seu perfil já está com prioridade em peito — isso aumenta o volume semanal desse grupo. "
        } else {
            msg += "Se peito for prioridade, posso ajustar seu plano para dar mais volume semanal a ele. "
        }
        let chestSessions = sessions.filter { $0.payload?.entries.contains(where: { $0.muscleGroup == MuscleGroup.chest.label }) == true }
        if chestSessions.isEmpty {
            msg += "Ainda não vejo treinos de peito registrados no seu histórico; quando registrar, consigo sugerir progressões de carga."
        } else {
            msg += "Já existem treinos de peito no seu histórico — continue registrando cargas para eu ajustar a progressão."
        }
        return msg
    }

    private func frequencyAdvice(profile: UserProfile?, plan: WorkoutPlanPayload?) -> String {
        guard let p = profile else { return "Complete seu perfil para eu avaliar a frequência ideal para cada grupo muscular." }
        let days = p.trainingDaysPerWeek
        let perMuscle = days <= 3 ? "2 vezes" : "2 vezes (ou mais para grupos prioritários)"
        var msg = "Com \(days) dia(s) por semana, o ideal é treinar cada grupo muscular cerca de \(perMuscle) por semana, distribuindo o volume em sessões com boa recuperação. "
        if let plan {
            msg += "Seu plano atual usa divisão \(plan.splitName), o que ajuda a distribuir o estímulo semanal. "
        }
        msg += "O mais importante é manter consistência e recuperar bem entre sessões que exigem o mesmo grupo muscular."
        return msg
    }

    private func progressSummary(profile: UserProfile?, sessions: [WorkoutSessionRecord]) -> String {
        guard !sessions.isEmpty else {
            return "Ainda não há treinos concluídos no seu histórico. Quando você registrar seus treinos, vou conseguir analisar volume, consistência e evolução de carga."
        }
        let sorted = sessions.sorted { $0.date > $1.date }
        let last7 = sorted.filter { $0.date >= Calendar.current.date(byAdding: .day, value: -7, to: Date())! }
        let total = sorted.count
        let volume7 = Int(last7.map{$0.totalVolumeKg}.reduce(0,+))
        return "Resumo real do seu histórico: \(total) treino(s) concluído(s) no total. Nos últimos 7 dias: \(last7.count) treino(s) e volume total de \(volume7) kg. Seu último treino foi \(sorted.first!.title) em \(formatDate(sorted.first!.date)). Continue registrando cargas e repetições para uma análise de progressão mais detalhada."
    }

    private func defaultAdvice(profile: UserProfile?, plan: WorkoutPlanPayload?, sessions: [WorkoutSessionRecord], question: String) -> String {
        var msg = "Entendi sua pergunta. "
        if let p = profile {
            msg += "Considerando seu objetivo (\(p.goal.label)) e nível (\(p.experience.label)), a prioridade é manter consistência, técnica boa e progressão gradual. "
        }
        if let plan {
            let today = todayPlan(plan: plan)
            if let today, !today.isRest {
                msg += "Seu treino de hoje é **\(today.title)** (\(today.focus)), com \(today.exercises.count) exercícios e duração estimada de \(today.estimatedMinutes) min. "
            }
        }
        if sessions.isEmpty {
            msg += "Ainda não tenho histórico de treinos concluídos para comparar evolução — registre seus treinos para eu personalizar mais."
        } else {
            msg += "Já tenho \(sessions.count) treino(s) no seu histórico e posso usar isso para ajustar recomendações."
        }
        msg += "\n\nSe quiser, peça algo específico como: \"reorganize minha semana\", \"troque o agachamento\", \"priorize ombros\" ou \"monte um novo plano\"."
        return msg
    }

    // MARK: - Action detection
    static func detectAction(from text: String) -> AssistantAction {
        let t = text.folding(options: .diacriticInsensitive, locale: .current).lowercased()
        if containsAny(t, ["gerar novo plano", "novo plano", "refazer plano", "montar outro treino"]) { return .regeneratePlan }
        if containsAny(t, ["reorganizar", "mudar semana"]) { return .reorganizeWeek }
        if containsAny(t, ["perdi o treino", "faltei", "nao treinei", "não treinei"]) { return .missedWorkout }
        if let m = detectMuscleStatic(in: t), containsAny(t, ["priorizar", "foco em", "mais "]) { return .prioritizeMuscle(m) }
        return .none
    }

    // MARK: - Utilities
    private func todayPlan(plan: WorkoutPlanPayload) -> DayPlan? {
        let wd = Calendar.current.component(.weekday, from: Date())
        return plan.days.first { $0.weekdayIndex == wd }
    }
    private func nextTrainingDay(plan: WorkoutPlanPayload) -> DayPlan? {
        let wd = Calendar.current.component(.weekday, from: Date())
        let ordered = plan.days.sorted { order($0.weekdayIndex) < order($1.weekdayIndex) }
        let todayOrder = order(wd)
        return ordered.first { !$0.isRest && order($0.weekdayIndex) >= todayOrder } ?? ordered.first { !$0.isRest }
    }
    private func order(_ weekday: Int) -> Int { [2:0,3:1,4:2,5:3,6:4,7:5,1:6][weekday] ?? 9 }

    private func findExerciseMention(in text: String) -> Exercise? {
        let t = text.folding(options: .diacriticInsensitive, locale: .current).lowercased()
        return ExerciseCatalog.all.first { ex in
            let n = ex.name.folding(options: .diacriticInsensitive, locale: .current).lowercased()
            return t.contains(n) || t.contains(ex.id.replacingOccurrences(of: "_", with: " "))
        }
    }
    private func detectMuscle(in t: String) -> MuscleGroup? { Self.detectMuscleStatic(in: t) }
    private static func detectMuscleStatic(in t: String) -> MuscleGroup? {
        let map: [(MuscleGroup, [String])] = [
            (.chest, ["peito", "peitoral"]), (.back, ["costas", "dorsal"]), (.shoulders, ["ombro", "deltoide"]),
            (.biceps, ["biceps", "bíceps"]), (.triceps, ["triceps", "tríceps"]), (.quadriceps, ["quadriceps", "quadríceps", "coxa", "perna"]),
            (.hamstrings, ["posterior", "posteriores"]), (.glutes, ["gluteo", "glúteo", "gluteos", "glúteos"]),
            (.calves, ["panturrilha", "panturrilhas"]), (.abs, ["abdomen", "abdômen", "abdominal", "core"]), (.forearms, ["antebraco", "antebraço"])
        ]
        for (m, keys) in map { if keys.contains(where: { t.contains($0) }) { return m } }
        return nil
    }
    private func containsAny(_ t: String, _ keys: [String]) -> Bool { Self.containsAny(t, keys) }
    private static func containsAny(_ t: String, _ keys: [String]) -> Bool { keys.contains(where: { t.contains($0) }) }
}

func formatDate(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "pt_BR")
    f.dateFormat = "dd/MM/yyyy"
    return f.string(from: date)
}

func formatDateTime(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "pt_BR")
    f.dateFormat = "dd/MM/yyyy HH:mm"
    return f.string(from: date)
}

func formatDecimal(_ value: Double, digits: Int = 1) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "pt_BR")
    f.minimumFractionDigits = digits
    f.maximumFractionDigits = digits
    return f.string(from: NSNumber(value: value)) ?? String(format: "%.\(digits)f", value)
}
