import { EXERCISES, byId, MUSCLE_GROUPS, MUSCLE_LABELS, GOAL_LABELS, EXP_LABELS } from '../data/catalog.js';
import { uid, clamp, weekdayOrder } from './format.js';
import { getLastPerformance } from './history.js';

const PATTERNS = {
  squat: ['agachamento', 'leg press', 'hack', 'afundo', 'passada', 'sissy', 'pistol', 'cadeira extensora'],
  hinge: ['stiff', 'terra', 'rdl', 'levantamento terra', 'bom dia', 'hip thrust', 'eleva��ǜo pǸlvica', 'glute bridge', 'mesa flexora', 'cadeira flexora'],
  lunge: ['afundo', 'passada', 'avan��o', 'bǧlgaro'],
  push_h: ['supino', 'flexǜo', 'peck deck', 'crucifixo', 'crossover', 'chest press'],
  push_v: ['desenvolvimento', 'militar', 'arnold', 'eleva��ǜo lateral', 'eleva��ǜo frontal'],
  pull_h: ['remada', 'row'],
  pull_v: ['puxada', 'barra fixa', 'pull-down', 'pulldown', 'pull up'],
  carry: ['farmer', 'caminhada'],
  core: ['prancha', 'abdominal', 'eleva��ǜo de pernas', 'crunch'],
  calf: ['panturrilha'],
  isolation_arm: ['rosca', 'tr��ceps', 'extensǜo'],
};

function inferPattern(ex) {
  const n = (ex.name || '').toLowerCase();
  for (const [p, keys] of Object.entries(PATTERNS)) {
    if (keys.some(k => n.includes(k))) return p;
  }
  if (ex.isCompound) return `compound_${ex.primaryMuscle}`;
  return `iso_${ex.primaryMuscle}`;
}

export function generatePlan({ profile, sessions = [] }) {
  const split = resolveSplit(profile);
  const days = buildWeek(split, profile, sessions);
  return {
    id: uid(),
    createdAt: new Date().toISOString(),
    goal: profile.goal,
    splitName: split.name,
    explanation: buildExplanation(profile, split),
    days
  };
}

function resolveSplit(profile) {
  const days = clamp(Number(profile.trainingDaysPerWeek || 3), 2, 6);
  const pref = profile.splitPreference || 'aiRecommended';
  if (pref === 'fullBody') return fullBody(days);
  if (pref === 'upperLower') return upperLower(days);
  if (pref === 'pushPullLegs') return ppl(days);
  if (days <= 3) return fullBody(days);
  if (days === 4) return upperLower(days);
  return ppl(days);
}

function fullBody(days) {
  const muscles = MUSCLE_GROUPS;
  const names = ['Full Body A','Full Body B','Full Body C','Full Body D','Full Body E','Full Body F'];
  return { name:'Full Body', dayFocuses: Array.from({length:days}, (_,i)=>({ title:names[i], focus:'Corpo inteiro', muscles })) };
}
function upperLower(days) {
  const upper = { title:'Superior', focus:'Peito, costas, ombros e bra��os', muscles:['chest','back','shoulders','biceps','triceps','forearms'] };
  const lower = { title:'Inferior', focus:'Pernas e glǧteos', muscles:['quadriceps','hamstrings','glutes','calves','abs'] };
  let arr = Array.from({length:days}, (_,i)=> i%2===0 ? upper : lower);
  let u=0,l=0;
  arr = arr.map(f => {
    if (f.title==='Superior'){ u++; return { ...f, title:`Superior ${letter(u)}` }; }
    l++; return { ...f, title:`Inferior ${letter(l)}` };
  });
  return { name:'Superior/Inferior', dayFocuses: arr };
}
function ppl(days){
  const base = [
    { title:'Push', focus:'Peito, ombros e tr��ceps', muscles:['chest','shoulders','triceps'] },
    { title:'Pull', focus:'Costas e b��ceps', muscles:['back','biceps','forearms'] },
    { title:'Legs', focus:'Pernas, glǧteos e core', muscles:['quadriceps','hamstrings','glutes','calves','abs'] },
  ];
  const arr = Array.from({length:days}, (_,i)=> base[i%3]);
  const c = {};
  const labeled = arr.map(f => { c[f.title]=(c[f.title]||0)+1; const suffix = days>3 ? ` ${letter(c[f.title])}` : ''; return { ...f, title: f.title + suffix }; });
  return { name:'Push/Pull/Legs', dayFocuses: labeled };
}
function letter(n){ return ['A','B','C','D','E','F'][clamp(n-1,0,5)]; }

function buildWeek(split, profile, recent){
  const weekdays = trainingWeekdays(split.dayFocuses.length, profile.recoveryDays || [1]);
  const short = ['Dom','Seg','Ter','Qua','Qui','Sex','Sǭb'];
  const plans = [];
  let focusIndex = 0;
  for (let day=1; day<=7; day++){
    const name = short[day-1];
    if (weekdays.includes(day) && focusIndex < split.dayFocuses.length){
      const focus = split.dayFocuses[focusIndex++];
      const exercises = buildExercises(focus, profile, recent);
      plans.push({ id: uid(), weekdayIndex: day, shortName: name, title: focus.title, focus: focus.focus, isRest:false, estimatedMinutes: estimateMinutes(exercises, profile), exercises, rationale: dayRationale(focus, profile) });
    } else {
      plans.push({ id: uid(), weekdayIndex: day, shortName: name, title:'Descanso', focus:'Recupera��ǜo', isRest:true, estimatedMinutes:0, exercises:[], rationale:'Dia reservado para recupera��ǜo muscular, sono de qualidade e alimenta��ǜo adequada.' });
    }
  }
  return plans;
}

function trainingWeekdays(count, recovery){
  const preferred = [2,3,4,5,6,7,1];
  const recoverySet = new Set(recovery||[]);
  let available = preferred.filter(d => !recoverySet.has(d));
  if (available.length < count) available = preferred;
  if (!available.length) return [];
  // spread days evenly
  const picked = [];
  const used = new Set();
  for (let i=0;i<count;i++){
    const idx = Math.round(i * (available.length - 1) / Math.max(1, count - 1 || 1));
    let choice = available[Math.min(available.length-1, idx)];
    if (used.has(choice)) choice = available.find(d=>!used.has(d)) ?? choice;
    picked.push(choice); used.add(choice);
  }
  return picked.slice(0,count).sort((a,b)=>weekdayOrder(a)-weekdayOrder(b));
}

function scoreExercise(ex, { profile, muscle, isPriority, recent, usedPatterns, usedIds }) {
  let score = 0;
  const goal = profile.goal;
  const exp = profile.experience || 'beginner';
  if (ex.primaryMuscle === muscle) score += 10;
  if (isPriority && ex.primaryMuscle === muscle) score += 2;
  // goal fit
  if (goal === 'strength' && ex.isCompound) score += 4;
  if (goal === 'hypertrophy' && ex.isCompound) score += 2;
  if (goal === 'hypertrophy' && !ex.isCompound) score += 1.5;
  if ((goal === 'fatLoss' || goal === 'endurance') && ex.isCompound) score += 2;
  if ((goal === 'endurance') && !ex.isCompound) score += 1;
  if (goal === 'athletic' && ex.isCompound) score += 3;
  // difficulty fit
  if (exp === 'beginner' && ex.difficulty === 'beginner') score += 2;
  if (exp === 'beginner' && ex.difficulty === 'advanced') score -= 4;
  if (exp === 'intermediate' && ex.difficulty === 'advanced') score -= 1;
  if (exp === 'advanced' && ex.difficulty === 'advanced') score += 1;
  // equipment preference: prefer more stable/available
  const eq = ex.equipment || [];
  if (profile.location === 'home' && eq.includes('bodyweight')) score += 0.5;
  if (eq.includes('machines') && exp === 'beginner') score += 0.8;
  // avoid repeating same pattern too much in session
  const pat = inferPattern(ex);
  const patCount = usedPatterns.filter(p => p === pat).length;
  if (patCount > 0) score -= patCount * 3;
  // avoid duplicates
  if (usedIds.has(ex.id)) score -= 100;
  // prefer exercises with recent history (continuity)
  const last = getLastPerformance(recent, ex.id);
  if (last) score += 0.8;
  // small variety bias based on day hash
  score += ((ex.id.charCodeAt(0) || 0) % 5) * 0.05;
  return score;
}

function buildExercises(focus, profile, recent){
  const goal = profile.goal; const exp = profile.experience; const isMinor = Number(profile.age) < 18;
  const avoidTokens = String(profile.avoidExercises||'').toLowerCase().split(',').map(s=>s.trim()).filter(Boolean);
  const limitationTokens = String(profile.limitations||'').toLowerCase().split(',').map(s=>s.trim()).filter(Boolean);
  const equipment = new Set(profile.equipment||[]);
  // home: if no equipment selected, allow bodyweight
  const hasAny = equipment.size > 0;
  const allowed = EXERCISES.filter(ex => {
    const eqOk = !hasAny || ex.equipment.some(e => equipment.has(e)) || ex.equipment.includes('bodyweight');
    const locOk = profile.location === 'home' ? ex.location.includes('home') : ex.location.includes('gym') || ex.location.includes('home');
    const notAvoided = !avoidTokens.some(t => t && (ex.name.toLowerCase().includes(t) || ex.id.toLowerCase().includes(t)));
    const notContra = limitationTokens.length===0 || !ex.contraindications.some(c => limitationTokens.some(t => t && (t.includes(c) || c.includes(t))));
    const diffOk = !(exp === 'beginner' && ex.difficulty === 'advanced');
    return eqOk && locOk && notAvoided && notContra && diffOk;
  });
  const perMuscle = setsPerMuscle(goal, exp, isMinor);
  const prio = new Set(profile.priorityMuscles||[]);
  const selected = [];
  const usedIds = new Set();
  const usedPatterns = [];
  let order = 1;

  const muscles = [...focus.muscles].sort((a,b)=> (prio.has(b)?1:0) - (prio.has(a)?1:0));
  for (const muscle of muscles){
    const pool = allowed.filter(ex => ex.primaryMuscle === muscle);
    if (!pool.length) continue;
    const isPriority = prio.has(muscle);
    const picks = pickForMuscle(pool, { profile, muscle, isPriority, recent, usedPatterns, usedIds, focus });
    const maxPerMuscle = focus.muscles.length > 5 ? 1 : (isPriority ? Math.min(3, picks.length) : Math.min(2, picks.length));
    for (const ex of picks.slice(0, maxPerMuscle)){
      const sets = adjustedSets(perMuscle, ex.isCompound, isPriority, isMinor, focus.muscles.length);
      const pres = prescription(goal, exp, ex.isCompound, isMinor);
      const last = getLastPerformance(recent, ex.id);
      const lastLoad = last?.bestSet?.weightKg || last?.maxWeight || null;
      const reason = buildReason(ex, { goal, exp, isPriority, last, profile, focus });
      selected.push({
        id: uid(), exerciseId: ex.id, name: ex.name, muscleGroup: MUSCLE_LABELS[ex.primaryMuscle], muscleKey: ex.primaryMuscle,
        secondaryMuscles: (ex.secondaryMuscles||[]).map(m=>MUSCLE_LABELS[m]||m), sets, repsMin: pres.repsMin, repsMax: pres.repsMax,
        restSeconds: pres.rest, rir: pres.rir,
        // "suggestedLoadKg" kept for compatibility but now means LAST USED load (no auto-increase)
        suggestedLoadKg: lastLoad ? Number(lastLoad) : null,
        lastLoadKg: lastLoad ? Number(lastLoad) : null,
        lastReps: last?.bestSet?.reps ?? null,
        lastDate: last?.date ?? null,
        selectionReason: reason,
        equipment: ex.equipment || [],
        instructions: Array.isArray(ex.instructions) ? ex.instructions.join(' ') : (ex.instructions || ''),
        tips: ex.tips || '',
        alternatives: (ex.alternatives||[]).map(id=>byId(id)?.name).filter(Boolean).slice(0,3),
        order
      });
      usedIds.add(ex.id);
      usedPatterns.push(inferPattern(ex));
      order++;
    }
  }

  // If session ended up too light, fill with best remaining compounds/isolation for focus
  const minExercises = focus.muscles.length > 4 ? 5 : 4;
  if (selected.length < minExercises) {
    const fillers = allowed
      .filter(ex => focus.muscles.includes(ex.primaryMuscle) && !usedIds.has(ex.id))
      .map(ex => ({ ex, s: scoreExercise(ex, { profile, muscle: ex.primaryMuscle, isPriority: prio.has(ex.primaryMuscle), recent, usedPatterns, usedIds }) }))
      .sort((a,b)=>b.s-a.s);
    for (const {ex} of fillers) {
      if (selected.length >= Math.max(minExercises, 4)) break;
      const pat = inferPattern(ex);
      if (usedPatterns.filter(p=>p===pat).length >= 2) continue;
      const pres = prescription(goal, exp, ex.isCompound, isMinor);
      const last = getLastPerformance(recent, ex.id);
      selected.push({
        id: uid(), exerciseId: ex.id, name: ex.name, muscleGroup: MUSCLE_LABELS[ex.primaryMuscle], muscleKey: ex.primaryMuscle,
        secondaryMuscles: (ex.secondaryMuscles||[]).map(m=>MUSCLE_LABELS[m]||m), sets: clamp(perMuscle - (ex.isCompound?0:1),2,4), repsMin: pres.repsMin, repsMax: pres.repsMax,
        restSeconds: pres.rest, rir: pres.rir, suggestedLoadKg: last?.bestSet?.weightKg ?? null, lastLoadKg: last?.bestSet?.weightKg ?? null,
        lastReps: last?.bestSet?.reps ?? null, lastDate: last?.date ?? null,
        selectionReason: buildReason(ex, { goal, exp, isPriority: prio.has(ex.primaryMuscle), last, profile, focus }),
        equipment: ex.equipment || [], instructions: Array.isArray(ex.instructions)?ex.instructions.join(' '):(ex.instructions||''), tips: ex.tips||'',
        alternatives: (ex.alternatives||[]).map(id=>byId(id)?.name).filter(Boolean).slice(0,3), order: selected.length+1
      });
      usedIds.add(ex.id); usedPatterns.push(pat);
    }
  }

  const maxExercises = Math.max(4, Math.min(10, Math.floor((Number(profile.sessionDurationMin)||60) / 6)));
  const trimmed = selected.slice(0, maxExercises);
  trimmed.forEach((e,i)=> e.order = i+1);
  return trimmed;
}

function pickForMuscle(pool, ctx) {
  const { recent, usedPatterns } = ctx;
  const scored = pool.map(ex => ({ ex, s: scoreExercise(ex, ctx) })).sort((a,b)=>b.s-a.s);
  const compounds = scored.filter(x => x.ex.isCompound);
  const isolations = scored.filter(x => !x.ex.isCompound);
  const picks = [];
  const add = (item) => {
    if (!item) return;
    if (picks.some(p=>p.id===item.ex.id)) return;
    const pat = inferPattern(item.ex);
    // allow same pattern only if no alternative
    if (picks.length > 0 && usedPatterns.filter(p=>p===pat).length >= 1 && picks.some(p=>inferPattern(p)===pat)) {
      // skip if we have other options
      const hasAlt = scored.some(x => !picks.includes(x.ex) && inferPattern(x.ex) !== pat);
      if (hasAlt) return;
    }
    picks.push(item.ex);
  };
  // Prefer a main compound, then a complementary movement with different pattern
  add(compounds[0]);
  const second = [...compounds.slice(1), ...isolations].find(x => !picks.includes(x.ex) && inferPattern(x.ex) !== inferPattern(picks[0] || x.ex));
  add(second || isolations[0] || compounds[1]);
  // third for priority / volume
  const third = scored.find(x => !picks.includes(x.ex) && inferPattern(x.ex) !== inferPattern(picks[picks.length-1] || x.ex));
  add(third || scored.find(x=>!picks.includes(x.ex)));
  // prefer continuity: if no history pick but there is a similar with history, swap in when scores close
  return picks;
}

function buildReason(ex, { goal, isPriority, last, exp, profile }) {
  const bits = [];
  if (ex.isCompound) bits.push('composto principal para eficiência');
  else bits.push('isolador para foco muscular');
  const goalMap = { hypertrophy:'hipertrofia', strength:'força', fatLoss:'emagrecimento', endurance:'resistência', generalFitness:'condicionamento', athletic:'performance', weightGain:'ganho de massa', maintenance:'manutenção' };
  bits.push(`alinhado ao objetivo de ${goalMap[goal] || 'condicionamento'}`);
  if (isPriority) bits.push('prioridade definida no seu perfil');
  if (exp === 'beginner' && ex.difficulty === 'beginner') bits.push('execução segura para iniciante');
  if (last?.bestSet?.weightKg) bits.push(`continuidade do seu histórico (${Number(last.bestSet.weightKg).toLocaleString('pt-BR')} kg)`);
  else bits.push('bom ponto de partida para registrar sua carga');
  // equipment context
  const eq = ex.equipment || [];
  if (profile.location === 'home') bits.push('compatível com treino em casa');
  else if (eq.includes('machines')) bits.push('equipamento disponível na academia');
  return bits.slice(0, 3).join(' · ');
}

function setsPerMuscle(goal, exp, isMinor){
  if (isMinor) return 2;
  if (goal==='strength') return exp==='beginner' ? 3 : 4;
  if (goal==='hypertrophy') return exp==='beginner' ? 3 : 4;
  return 3;
}
function adjustedSets(base, isCompound, isPriority, isMinor, totalMuscles){
  let s = base;
  if (!isCompound) s = Math.max(2, s-1);
  if (isPriority) s += 1;
  if (isMinor) s = Math.min(s, 3);
  if (totalMuscles > 5) s = Math.min(s, 3);
  return clamp(s, 2, 5);
}
function prescription(goal, exp, isCompound, isMinor){
  if (isMinor) return { repsMin:10, repsMax:15, rest:isCompound?90:60, rir:3 };
  switch(goal){
    case 'strength': return isCompound ? {repsMin:3,repsMax:6,rest:180,rir:exp==='advanced'?1:2} : {repsMin:6,repsMax:10,rest:120,rir:2};
    case 'hypertrophy': return isCompound ? {repsMin:6,repsMax:10,rest:120,rir:2} : {repsMin:8,repsMax:15,rest:75,rir:1};
    case 'endurance': return {repsMin:12,repsMax:20,rest:45,rir:2};
    case 'fatLoss': return isCompound ? {repsMin:8,repsMax:12,rest:75,rir:2} : {repsMin:12,repsMax:15,rest:45,rir:2};
    case 'athletic': return isCompound ? {repsMin:4,repsMax:8,rest:150,rir:2} : {repsMin:8,repsMax:12,rest:75,rir:2};
    case 'weightGain': return isCompound ? {repsMin:6,repsMax:10,rest:120,rir:2} : {repsMin:10,repsMax:15,rest:75,rir:2};
    default: return isCompound ? {repsMin:8,repsMax:12,rest:90,rir:2} : {repsMin:10,repsMax:15,rest:60,rir:2};
  }
}
function estimateMinutes(exercises, profile){
  const totalSets = exercises.reduce((s,e)=>s+Number(e.sets||0),0);
  const avgRest = exercises.length ? exercises.reduce((s,e)=>s+Number(e.restSeconds||60),0)/exercises.length : 60;
  const total = Math.round((totalSets*40 + totalSets*avgRest)/60 + 8);
  return clamp(total, 25, Number(profile.sessionDurationMin||60) + 15);
}
function dayRationale(focus, profile){
  const goalText = {
    hypertrophy:'hipertrofia, com volume moderado-alto e repetições de 6 a 15', strength:'força, com cargas mais altas e repetições baixas',
    fatLoss:'emagrecimento, mantendo intensidade e bom gasto calórico', endurance:'resistência muscular, com repetições mais altas e descansos curtos',
    athletic:'performance atlética, priorizando movimentos compostos e potência', weightGain:'ganho de massa, com foco em progressão de carga e volume',
    generalFitness:'condicionamento geral, com equilíbrio entre força e resistência', maintenance:'manutenção, equilibrando volume e recuperação'
  }[profile.goal] || 'condicionamento geral';
  const expText = profile.experience==='beginner' ? 'Como você está em nível iniciante, o plano prioriza técnica, movimentos seguros e progressão gradual.' : (profile.experience==='intermediate' ? 'No nível intermediário, o volume e a progressão foram ajustados para continuar evoluindo.' : 'No nível avançado, o plano usa maior densidade de treino e controle de esforço para estimular novas adaptações.');
  const prio = (profile.priorityMuscles||[]).length ? ` Há ênfase extra em: ${(profile.priorityMuscles||[]).map(m=>MUSCLE_LABELS[m]||m).join(', ')}.` : '';
  const minor = Number(profile.age) < 18 ? ' Por segurança, o volume foi mantido moderado e a progressão deve ser feita com supervisão qualificada.' : '';
  return `Sessão focada em ${focus.focus.toLowerCase()} para o objetivo de ${goalText}. ${expText}${prio}${minor}`;
}
function buildExplanation(profile, split){
  const freq = `Frequência de ${profile.trainingDaysPerWeek} dia(s) por semana com divisão ${split.name}.`;
  const goal = `Objetivo principal: ${GOAL_LABELS[profile.goal] || profile.goal}.`;
  const level = `Nível: ${EXP_LABELS[profile.experience] || profile.experience}.`;
  const recovery = 'Os dias de descanso foram distribuídos para favorecer recuperação e consistência.';
  const science = 'A seleção prioriza exercícios compostos, volume semanal adequado por grupo muscular e continuidade de carga: quando você registra peso/reps, o app reutiliza esses dados no próximo treino para o mesmo exercício.';
  const safety = Number(profile.age) < 18 ? ' Como você é menor de idade, o plano evita prescrição agressiva e recomenda acompanhamento de um profissional qualificado.' : '';
  const limits = String(profile.limitations||'').trim() ? ' Limitações informadas foram consideradas para evitar exercícios desconfortáveis.' : '';
  return `${freq} ${goal} ${level} ${recovery} ${science}${safety}${limits}`;
}
