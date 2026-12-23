import Foundation

struct ProgressAnalyzer {
    static func weeklyVolume(sessions: [WorkoutSessionRecord], weeks: Int = 8) -> [WeeklyVolumePoint] {
        let cal = Calendar.current
        let now = Date()
        guard let start = cal.date(byAdding: .weekOfYear, value: -(weeks-1), to: now) else { return [] }
        var buckets: [Date: (Double, Int)] = [:]
        let weekStart = cal.dateInterval(of: .weekOfYear, for: start)?.start ?? start
        for i in 0..<weeks {
            if let d = cal.date(byAdding: .weekOfYear, value: i, to: weekStart) {
                buckets[cal.dateInterval(of: .weekOfYear, for: d)?.start ?? d] = (0, 0)
            }
        }
        for s in sessions where s.completed {
            let ws = cal.dateInterval(of: .weekOfYear, for: s.date)?.start ?? s.date
            if var b = buckets[ws] { b.0 += s.totalVolumeKg; b.1 += 1; buckets[ws] = b }
        }
        let df = DateFormatter()
        df.locale = Locale(identifier: "pt_BR")
        df.dateFormat = "dd/MM"
        return buckets.keys.sorted().map { k in
            let v = buckets[k] ?? (0,0)
            return WeeklyVolumePoint(label: df.string(from: k), volume: v.0, sessions: v.1)
        }
    }

    static func strengthPoints(for exerciseId: String, sessions: [WorkoutSessionRecord]) -> [StrengthPoint] {
        let sorted = sessions.sorted { $0.date < $1.date }
        var points: [StrengthPoint] = []
        for s in sorted {
            guard let payload = s.payload else { continue }
            guard let entry = payload.entries.first(where: { $0.exerciseId == exerciseId }) else { continue }
            if let best = entry.sets.filter({ $0.completed && $0.weightKg > 0 }).max(by: { a,b in (a.weightKg*Double(a.reps)) < (b.weightKg*Double(b.reps)) }) {
                points.append(StrengthPoint(date: s.date, weightKg: best.weightKg, reps: best.reps))
            }
        }
        return points
    }

    static func personalRecords(sessions: [WorkoutSessionRecord]) -> [PersonalRecordEntry] {
        var best: [String: PersonalRecordEntry] = [:]
        for s in sessions {
            guard let payload = s.payload else { continue }
            for entry in payload.entries {
                for set in entry.sets where set.completed && set.weightKg > 0 {
                    let pr = PersonalRecordEntry(exerciseId: entry.exerciseId, exerciseName: entry.name, weightKg: set.weightKg, reps: set.reps, date: s.date)
                    if let existing = best[entry.exerciseId] {
                        if pr.estimated1RM > existing.estimated1RM { best[entry.exerciseId] = pr }
                    } else {
                        best[entry.exerciseId] = pr
                    }
                }
            }
        }
        return best.values.sorted { $0.estimated1RM > $1.estimated1RM }
    }

    static func currentStreak(sessions: [WorkoutSessionRecord], plan: WorkoutPlanPayload?) -> Int {
        // Count consecutive scheduled training days completed (based on session dates)
        let cal = Calendar.current
        let completedDays = Set(sessions.filter{$0.completed}.map { cal.startOfDay(for: $0.date) })
        var streak = 0
        var cursor = cal.startOfDay(for: Date())
        // allow today not completed yet: if today not completed, start from yesterday
        if !completedDays.contains(cursor) {
            guard let y = cal.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = y
        }
        while completedDays.contains(cursor) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    static func weeklyCompletion(sessions: [WorkoutSessionRecord], plan: WorkoutPlanPayload?) -> (done: Int, planned: Int) {
        let cal = Calendar.current
        guard let interval = cal.dateInterval(of: .weekOfYear, for: Date()) else { return (0,0) }
        let done = sessions.filter { $0.completed && $0.date >= interval.start && $0.date < interval.end }.count
        let planned = plan?.days.filter { !$0.isRest }.count ?? 0
        return (done, planned)
    }

    static func totalVolumeThisWeek(sessions: [WorkoutSessionRecord]) -> Double {
        let cal = Calendar.current
        guard let interval = cal.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return sessions.filter { $0.completed && $0.date >= interval.start && $0.date < interval.end }.reduce(0) { $0 + $1.totalVolumeKg }
    }
}
