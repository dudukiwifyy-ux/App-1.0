const KEY = 'athletica_ai_web_v1';
const SCHEMA_VERSION = 2;

const DEFAULT_STATE = {
  schemaVersion: SCHEMA_VERSION,
  profile: null,
  activePlan: null,
  sessions: [],
  weights: [],
  favorites: [],
  chat: [],
  settings: {
    aiBaseUrl: '',
    aiModel: 'gpt-4o-mini',
    aiApiKey: '',
    mobilePreview: false
  }
};

function migrate(raw) {
  const base = structuredClone(DEFAULT_STATE);
  if (!raw || typeof raw !== 'object') return base;
  const merged = { ...base, ...raw, settings: { ...base.settings, ...(raw.settings || {}) } };
  merged.schemaVersion = SCHEMA_VERSION;
  merged.sessions = Array.isArray(merged.sessions) ? merged.sessions.map(normalizeSession) : [];
  merged.weights = Array.isArray(merged.weights) ? merged.weights : [];
  merged.favorites = Array.isArray(merged.favorites) ? merged.favorites : [];
  merged.chat = Array.isArray(merged.chat) ? merged.chat : [];
  // keep existing activePlan/profile as-is (compatible)
  if (merged.profile && typeof merged.profile === 'object') {
    merged.profile = {
      equipment: [], priorityMuscles: [], recoveryDays: [1],
      ...merged.profile,
    };
  }
  return merged;
}

function normalizeSession(s) {
  if (!s || typeof s !== 'object') return s;
  return {
    ...s,
    entries: Array.isArray(s.entries) ? s.entries.map(e => ({
      ...e,
      sets: Array.isArray(e.sets) ? e.sets.map((set, i) => ({
        id: set.id || `set-${i}`,
        setIndex: Number(set.setIndex ?? i + 1),
        reps: Number(set.reps ?? 0),
        weightKg: Number(set.weightKg ?? 0),
        completed: !!set.completed,
      })) : [],
    })) : [],
  };
}

export function loadState() {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return structuredClone(DEFAULT_STATE);
    const parsed = JSON.parse(raw);
    return migrate(parsed);
  } catch {
    return structuredClone(DEFAULT_STATE);
  }
}

export function saveState(state) {
  localStorage.setItem(KEY, JSON.stringify(state));
}

export function resetState() {
  localStorage.removeItem(KEY);
  return structuredClone(DEFAULT_STATE);
}
