export function getExerciseHistory(sessions, exerciseId) {
  const list = [];
  for (const s of (sessions || [])) {
    for (const e of (s.entries || [])) {
      if (e.exerciseId !== exerciseId) continue;
      const sets = (e.sets || []).map((x, i) => ({
        reps: Number(x.reps || 0),
        weightKg: Number(x.weightKg || 0),
        completed: !!x.completed,
        setIndex: x.setIndex ?? i + 1,
      }));
      const done = sets.filter(x => x.completed && (x.weightKg > 0 || x.reps > 0));
      const volume = done.reduce((sum, x) => sum + x.weightKg * x.reps, 0);
      const bestSet = done.reduce((best, x) => {
        if (!best) return x;
        const score = x.weightKg * 1000 + x.reps;
        const bScore = best.weightKg * 1000 + best.reps;
        return score > bScore ? x : best;
      }, null);
      list.push({
        sessionId: s.id,
        date: s.date,
        title: s.title,
        sets,
        doneSets: done,
        volume,
        bestSet,
        maxWeight: done.reduce((m, x) => Math.max(m, x.weightKg), 0),
        totalReps: done.reduce((m, x) => m + x.reps, 0),
      });
    }
  }
  return list.sort((a, b) => new Date(b.date) - new Date(a.date));
}

export function getLastPerformance(sessions, exerciseId) {
  const hist = getExerciseHistory(sessions, exerciseId);
  for (const h of hist) {
    if (h.doneSets.length) return h;
  }
  return null;
}

export function getPersonalRecord(sessions, exerciseId) {
  const hist = getExerciseHistory(sessions, exerciseId);
  let pr = null;
  for (const h of hist) {
    for (const set of h.doneSets) {
      if (set.weightKg <= 0) continue;
      const est1rm = set.reps > 1 ? set.weightKg * (1 + set.reps / 30) : set.weightKg;
      if (!pr || est1rm > pr.est1rm) {
        pr = { ...set, date: h.date, est1rm, volume: set.weightKg * set.reps };
      }
    }
  }
  return pr;
}

export function buildSessionSetsFromHistory(sessions, exerciseId, targetSets, fallbackReps) {
  const last = getLastPerformance(sessions, exerciseId);
  const count = Math.max(1, Number(targetSets || 1));
  if (!last) {
    return Array.from({ length: count }, (_, i) => ({ setIndex: i + 1, reps: fallbackReps, weightKg: 0 }));
  }
  const source = last.doneSets.length ? last.doneSets : last.sets.filter(s => s.weightKg > 0 || s.reps > 0);
  return Array.from({ length: count }, (_, i) => {
    const ref = source[Math.min(i, source.length - 1)] || source[source.length - 1];
    return { setIndex: i + 1, reps: Number(ref?.reps || fallbackReps), weightKg: Number(ref?.weightKg || 0) };
  });
}

export function summarizeHistory(sessions, exerciseId) {
  const hist = getExerciseHistory(sessions, exerciseId);
  const pr = getPersonalRecord(sessions, exerciseId);
  const last = getLastPerformance(sessions, exerciseId);
  const totalVolume = hist.reduce((s, h) => s + h.volume, 0);
  return { hist, pr, last, totalVolume, sessionsCount: hist.filter(h => h.doneSets.length).length };
}
