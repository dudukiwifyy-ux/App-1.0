import { useEffect, useMemo, useState } from 'react';
import { Play, RefreshCw, CheckCircle2, ChevronDown, ChevronUp, Timer, Plus, Replace, X, Pause, PlayCircle, Flag, History } from 'lucide-react';
import { formatDecimal, formatClock, todayWeekday, weekdayOrder, uid, formatDate } from '../utils/format.js';
import { EXERCISES, byId, MUSCLE_LABELS } from '../data/catalog.js';
import EquipmentIcon from '../components/EquipmentIcon.jsx';
import { buildSessionSetsFromHistory, getLastPerformance } from '../utils/history.js';

export default function WorkoutsPage({ state, profile, plan, today, regeneratePlan, saveSession }) {
  const [selectedDayId, setSelectedDayId] = useState(null);
  const [sessionDay, setSessionDay] = useState(null);

  const orderedDays = useMemo(() => [...(plan?.days||[])].sort((a,b)=>weekdayOrder(a.weekdayIndex)-weekdayOrder(b.weekdayIndex)), [plan]);
  const selectedDay = orderedDays.find(d => d.id === selectedDayId) || orderedDays.find(d => d.weekdayIndex === todayWeekday()) || orderedDays[0] || null;

  useEffect(() => { if (!selectedDayId && selectedDay) setSelectedDayId(selectedDay.id); }, [selectedDay, selectedDayId]);

  if (sessionDay) {
    return <SessionView day={sessionDay} profile={profile} sessions={state.sessions} onClose={()=>setSessionDay(null)} onFinish={(payload)=>{ saveSession(payload); setSessionDay(null); }} />;
  }

  return (
    <div className="stack">
      <div className="row-between" style={{gap:12, flexWrap:'wrap'}}>
        <div>
          <div className="kicker">Sua semana de treino</div>
          <h2 style={{margin:'6px 0 0', fontSize:30}}>{plan?.splitName || 'Plano'}</h2>
        </div>
        <div className="row" style={{gap:10}}>
          <button className="btn btn-secondary btn-sm" onClick={()=>regeneratePlan('Plano regenerado com base no seu perfil e histórico.')}><RefreshCw size={16}/> Gerar novo plano</button>
        </div>
      </div>

      {!plan ? (
        <div className="empty"><h4>Nenhum plano ativo</h4><p>Gere seu plano personalizado com base no seu perfil.</p><button className="btn btn-primary" style={{marginTop:14}} onClick={()=>regeneratePlan('Plano gerado.')}>Gerar plano</button></div>
      ) : (
        <>
          <div className="card">
            <div className="week-strip">
              {orderedDays.map(day => {
                const active = selectedDay?.id === day.id;
                const isToday = day.weekdayIndex === todayWeekday();
                return (
                  <button key={day.id} className={`day-pill ${active?'active':''} ${isToday?'today':''}`} onClick={()=>setSelectedDayId(day.id)}>
                    <span style={{fontWeight:700}}>{day.shortName}</span>
                    <div className="day-circle">{day.isRest ? 'Zzz' : shortLabel(day.title)}</div>
                    <span className="dot" />
                  </button>
                );
              })}
            </div>
          </div>

          {selectedDay && (
            <div className="card">
              <div className="row-between" style={{gap:12, flexWrap:'wrap', marginBottom:16}}>
                <div>
                  <div className="kicker">{selectedDay.isRest ? 'Recuperação' : 'Dia selecionado'}</div>
                  <h3 style={{margin:'6px 0 4px', fontSize:28}}>{selectedDay.isRest ? 'Descanso' : selectedDay.title}</h3>
                  <p className="muted" style={{margin:0}}>{selectedDay.focus}</p>
                </div>
                {!selectedDay.isRest && <span className="badge">{selectedDay.estimatedMinutes} min</span>}
              </div>

              {selectedDay.isRest ? (
                <div className="empty" style={{padding:30}}>
                  <div style={{fontSize:28, marginBottom:8}}>😴</div>
                  <h4>Dia de recuperação</h4>
                  <p style={{maxWidth:520, margin:'0 auto'}}>{selectedDay.rationale}</p>
                </div>
              ) : (
                <div className="stack">
                  <div className="list">
                    {selectedDay.exercises.map(ex => {
                      const last = getLastPerformance(state.sessions, ex.exerciseId);
                      const lastLabel = last?.bestSet ? `${formatDecimal(last.bestSet.weightKg, last.bestSet.weightKg % 1 ? 1 : 0)} kg × ${last.bestSet.reps}` : null;
                      return (
                        <div key={ex.id} className="exercise-row">
                          <div className="exercise-icon"><EquipmentIcon exercise={{...ex, equipment: ex.equipment || byId(ex.exerciseId)?.equipment}} size={22} /></div>
                          <div className="exercise-meta">
                            <h4>{ex.name}</h4>
                            <p>{ex.muscleGroup} • {ex.sets} x {ex.repsMin===ex.repsMax?ex.repsMin:`${ex.repsMin}-${ex.repsMax}`} • RIR {ex.rir} • descanso {formatRest(ex.restSeconds)}</p>
                            {ex.selectionReason && <p style={{marginTop:6, color:'#cfcfcf', fontSize:12}}>Por que: {ex.selectionReason}</p>}
                          </div>
                          <div className="exercise-right" style={{flexDirection:'column', alignItems:'flex-end', gap:6}}>
                            {lastLabel ? <span className="badge neutral">Última: {lastLabel}</span> : <span className="small">Sem registro</span>}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                  <button className="btn btn-primary" onClick={()=>setSessionDay(selectedDay)}><Play size={18}/> Iniciar este treino</button>
                  <div className="card soft" style={{padding:16}}>
                    <div className="kicker" style={{marginBottom:8}}>Por que este treino funciona</div>
                    <p className="muted" style={{margin:0, lineHeight:1.7}}>{selectedDay.rationale}</p>
                  </div>
                </div>
              )}
            </div>
          )}

          <div className="card">
            <div className="section-head"><div><h3>Por que este plano funciona</h3><p>Baseado no seu perfil e em princípios de treino</p></div></div>
            <p className="muted" style={{margin:0, lineHeight:1.75}}>{plan.explanation}</p>
          </div>
        </>
      )}
    </div>
  );
}

function shortLabel(title){
  const t = title.toLowerCase();
  if (t.includes('push')) return 'P';
  if (t.includes('pull')) return 'PL';
  if (t.includes('legs') || t.includes('inferior')) return 'L';
  if (t.includes('superior')) return 'S';
  if (t.includes('full')) return 'FB';
  return title.slice(0,2).toUpperCase();
}
function formatRest(sec){ if(sec>=60){ const m=Math.floor(sec/60), s=sec%60; return s?`${m} min ${s} s`:`${m} min`; } return `${sec} s`; }

function SessionView({ day, profile, sessions, onClose, onFinish }){
  const [entries, setEntries] = useState(() => (day.exercises||[]).map(ex => {
    const histSets = buildSessionSetsFromHistory(sessions, ex.exerciseId, ex.sets, ex.repsMin || 10);
    const last = getLastPerformance(sessions, ex.exerciseId);
    return {
      id: uid(), exerciseId: ex.exerciseId, name: ex.name, muscleGroup: ex.muscleGroup, muscleKey: ex.muscleKey,
      targetSets: ex.sets, targetReps: ex.repsMin===ex.repsMax?`${ex.repsMin}`:`${ex.repsMin}-${ex.repsMax}`,
      lastLoadKg: last?.bestSet?.weightKg ?? null, lastReps: last?.bestSet?.reps ?? null, lastDate: last?.date ?? null,
      restSeconds: ex.restSeconds || 75, rir: ex.rir ?? 2,
      instructions: ex.instructions, tips: ex.tips, selectionReason: ex.selectionReason || '',
      equipment: ex.equipment || byId(ex.exerciseId)?.equipment || [],
      sets: histSets.map(s => ({ id:uid(), setIndex:s.setIndex, reps: s.reps, weightKg: s.weightKg, completed:false })),
      completed:false, skipped:false, notes:''
    };
  }));
  const [expanded, setExpanded] = useState(() => entries[0]?.id ? [entries[0].id] : []);
  const [startedAt] = useState(() => Date.now());
  const [pausedAccum, setPausedAccum] = useState(0);
  const [pausedAt, setPausedAt] = useState(null);
  const [elapsed, setElapsed] = useState(0);
  const [running, setRunning] = useState(true);
  const [restRemaining, setRestRemaining] = useState(0);
  const [restTotal, setRestTotal] = useState(0);
  const [restRunning, setRestRunning] = useState(false);
  const [restEndsAt, setRestEndsAt] = useState(null);
  const [replaceEntry, setReplaceEntry] = useState(null);
  const [summary, setSummary] = useState(null);

  useEffect(() => {
    const tick = () => {
      const now = Date.now();
      const base = running ? (now - startedAt - pausedAccum) : ((pausedAt || now) - startedAt - pausedAccum);
      setElapsed(Math.max(0, Math.floor(base / 1000)));
      if (restRunning && restEndsAt) {
        const left = Math.max(0, Math.ceil((restEndsAt - now) / 1000));
        setRestRemaining(left);
        if (left <= 0) { setRestRunning(false); setRestEndsAt(null); }
      }
    };
    tick();
    const t = setInterval(tick, 1000);
    return () => clearInterval(t);
  }, [running, startedAt, pausedAccum, pausedAt, restRunning, restEndsAt]);

  const totalSets = entries.reduce((s,e)=>s+e.sets.length,0);
  const doneSets = entries.reduce((s,e)=>s+e.sets.filter(x=>x.completed).length,0);
  const progress = totalSets ? doneSets/totalSets : 0;

  function toggleExpand(id){ setExpanded(x => x.includes(id) ? x.filter(i=>i!==id) : [...x,id]); }
  function updateEntry(id, patch){ setEntries(list => list.map(e => e.id===id ? {...e, ...patch} : e)); }
  function updateSet(entryId, setId, patch){
    setEntries(list => list.map(e => {
      if (e.id !== entryId) return e;
      const sets = e.sets.map(s => s.id===setId ? {...s, ...patch} : s);
      const completed = sets.length>0 && sets.every(s=>s.completed);
      return { ...e, sets, completed };
    }));
  }
  function addSet(entryId){
    setEntries(list => list.map(e => {
      if (e.id!==entryId) return e;
      const last = e.sets[e.sets.length-1];
      return { ...e, sets:[...e.sets, { id:uid(), setIndex:e.sets.length+1, reps:last?.reps||10, weightKg:last?.weightKg||0, completed:false }] };
    }));
  }
  function startRest(seconds){ const s = Math.max(1, Number(seconds||60)); setRestTotal(s); setRestRemaining(s); setRestEndsAt(Date.now() + s*1000); setRestRunning(true); }
  function toggleSetComplete(entryId, setId){
    const entry = entries.find(e=>e.id===entryId);
    const set = entry?.sets.find(s=>s.id===setId);
    const willComplete = !set?.completed;
    updateSet(entryId, setId, { completed: willComplete });
    if (willComplete) startRest(entry?.restSeconds || 75);
  }
  function replaceExercise(entryId, newEx){
    setEntries(list => list.map(e => {
      if (e.id!==entryId) return e;
      const last = getLastPerformance(sessions, newEx.id);
      const histSets = buildSessionSetsFromHistory(sessions, newEx.id, e.sets.length || e.targetSets || 3, 10);
      return { ...e, exerciseId:newEx.id, name:newEx.name, muscleGroup:MUSCLE_LABELS[newEx.primaryMuscle]||newEx.primaryMuscle, muscleKey:newEx.primaryMuscle,
        instructions:Array.isArray(newEx.instructions)?newEx.instructions.join(' '):(newEx.instructions||''), tips:newEx.tips||'', restSeconds:e.restSeconds,
        equipment:newEx.equipment||[], lastLoadKg:last?.bestSet?.weightKg ?? null, lastReps:last?.bestSet?.reps ?? null, lastDate:last?.date ?? null,
        sets: histSets.map(s=>({ id:uid(), setIndex:s.setIndex, reps:s.reps, weightKg:s.weightKg, completed:false })), completed:false, skipped:false };
    }));
    setReplaceEntry(null);
  }
  function finish(){
    const normalized = entries.map(e => ({
      ...e,
      sets: e.sets.map((s,i) => ({ ...s, setIndex: i+1, reps: Number(s.reps||0), weightKg: Number(s.weightKg||0), completed: !!s.completed }))
    }));
    const payload = { date: new Date().toISOString(), title: day.title, focus: day.focus, plannedMinutes: day.estimatedMinutes, durationSeconds: elapsed, entries: normalized, notes:'' };
    const allSets = normalized.flatMap(e=>e.sets.filter(s=>s.completed));
    setSummary({
      payload,
      completedExercises: normalized.filter(e => e.completed || e.sets.some(s=>s.completed)).length,
      totalSets: allSets.length,
      totalReps: allSets.reduce((s,x)=>s+Number(x.reps||0),0),
      volume: allSets.reduce((s,x)=>s+(Number(x.reps||0)*Number(x.weightKg||0)),0),
    });
  }

  if (summary) {
    return (
      <div className="stack">
        <div className="card highlight" style={{padding:28, textAlign:'center'}}>
          <div style={{width:84,height:84,borderRadius:28,background:'rgba(229,9,20,.15)',display:'flex',alignItems:'center',justifyContent:'center',margin:'0 auto 16px'}}><CheckCircle2 size={40} color="var(--accent)" /></div>
          <h2 style={{margin:'0 0 6px', fontSize:34}}>Treino concluído!</h2>
          <p className="muted" style={{margin:0}}>{summary.payload.title} • {summary.payload.focus}</p>
        </div>
        <div className="grid-4">
          <StatBox label="Exercícios" value={summary.completedExercises} />
          <StatBox label="Séries" value={summary.totalSets} />
          <StatBox label="Repetições" value={summary.totalReps} />
          <StatBox label="Volume" value={`${Math.round(summary.volume)} kg`} />
        </div>
        <div className="grid-2">
          <StatBox label="Duração" value={formatClock(summary.payload.durationSeconds)} />
          <StatBox label="Data" value={new Date(summary.payload.date).toLocaleDateString('pt-BR')} />
        </div>
        <div className="card">
          <div className="section-head"><div><h3>Detalhes do treino</h3></div></div>
          <div className="list">
            {summary.payload.entries.map(e => {
              const done = e.sets.filter(s=>s.completed);
              return <div key={e.id} className="history-item"><div className="exercise-icon"><EquipmentIcon exercise={{equipment: e.equipment, name: e.name}} size={18}/></div><div className="grow"><div style={{fontWeight:700}}>{e.name}</div><div className="small">{e.muscleGroup} • {done.length}/{e.sets.length} séries {done.length?`• ${formatDecimal(Math.max(...done.map(s=>s.weightKg)),1)} kg máx`:''}</div></div>{(e.completed||done.length>0) ? <CheckCircle2 color="var(--accent)" size={18}/> : <span className="small">Pulado</span>}</div>;
            })}
          </div>
        </div>
        <button className="btn btn-primary" onClick={()=>onFinish(summary.payload)}>Salvar e voltar ao início</button>
      </div>
    );
  }

  return (
    <div className="stack">
      <div className="row-between" style={{gap:12, flexWrap:'wrap'}}>
        <div>
          <button className="btn btn-ghost" onClick={onClose} style={{paddingLeft:0}}>← Voltar para a semana</button>
          <h2 style={{margin:'4px 0 4px', fontSize:30}}>{day.title}</h2>
          <p className="muted" style={{margin:0}}>{day.focus}</p>
        </div>
        <div style={{textAlign:'right'}}>
          <div className="timer-pill">{formatClock(elapsed)}</div>
          <div className="small">duração</div>
          <button className="btn btn-secondary btn-sm" style={{marginTop:8}} onClick={()=>setRunning(r=>{ if(r){ setPausedAt(Date.now()); } else { if(pausedAt) setPausedAccum(a=>a + (Date.now()-pausedAt)); setPausedAt(null); } return !r; })}>{running ? <><Pause size={14}/> Pausar</> : <><PlayCircle size={14}/> Retomar</>}</button>
        </div>
      </div>

      <div className="card">
        <div className="row-between" style={{marginBottom:10}}><span className="muted" style={{fontWeight:700}}>Progresso da sessão</span><span style={{fontWeight:800,color:'var(--accent)'}}>{doneSets}/{totalSets} séries</span></div>
        <div className="progress-track"><div className="progress-fill" style={{width:`${progress*100}%`}} /></div>
        <div className="chips" style={{marginTop:14}}>
          <span className="badge neutral">{day.estimatedMinutes} min estimados</span>
          <span className="badge">{profile?.goal ? ( {hypertrophy:'Hipertrofia',fatLoss:'Emagrecimento',strength:'Força',endurance:'Resistência',generalFitness:'Condicionamento',athletic:'Performance',weightGain:'Ganho de massa',maintenance:'Manutenção'}[profile.goal] || profile.goal ) : ''}</span>
        </div>
      </div>

      {(restRemaining>0 || restRunning) && (
        <div className="rest-card">
          <div className="rest-time">{restRemaining}s</div>
          <div style={{flex:1}}>
            <div style={{fontWeight:800}}>Descanso</div>
            <div className="small">{restRunning ? 'Respire e prepare-se para a próxima série.' : 'Descanso pausado.'}</div>
          </div>
          <button className="icon-btn" onClick={()=>setRestRunning(r=>{ if(r){ setRestEndsAt(null); } else { setRestEndsAt(Date.now() + restRemaining*1000); } return !r; })}>{restRunning?<Pause size={18}/>:<Play size={18}/>}</button>
          <button className="btn btn-secondary btn-sm" onClick={()=>{ const next = restRemaining + 15; setRestRemaining(next); setRestTotal(t=>Math.max(t,next)); if(restRunning) setRestEndsAt(Date.now()+next*1000); }}>+15s</button>
        </div>
      )}

      <div className="list">
        {entries.map(entry => {
          const open = expanded.includes(entry.id);
          const lastLabel = entry.lastLoadKg ? `${formatDecimal(entry.lastLoadKg, entry.lastLoadKg%1?1:0)} kg${entry.lastReps ? ` × ${entry.lastReps}` : ''}` : null;
          return (
            <div key={entry.id} className={`workout-card ${entry.completed ? 'done' : ''} ${open ? 'active' : ''}`}>
              <div className="workout-top" onClick={()=>toggleExpand(entry.id)} style={{cursor:'pointer'}}>
                <div className="exercise-icon" style={{background: entry.completed ? 'rgba(229,9,20,.2)' : undefined}}>{entry.completed ? <CheckCircle2 size={20}/> : <EquipmentIcon exercise={{equipment: entry.equipment, name: entry.name}} size={22}/>}</div>
                <div className="exercise-meta">
                  <h4>{entry.name}</h4>
                  <p>{entry.muscleGroup} • {entry.targetSets} x {entry.targetReps} • descanso {formatRest(entry.restSeconds)} • RIR {entry.rir}</p>
                  {lastLabel ? <p style={{color:'var(--accent)', marginTop:4}}>Última carga usada: {lastLabel}{entry.lastDate ? ` (${formatDate(entry.lastDate)})` : ''}</p> : <p style={{color:'var(--muted)', marginTop:4}}>Sem histórico ainda — registre sua carga para reutilizar no próximo treino.</p>}
                </div>
                <div className="row" style={{gap:8}}>
                  {entry.skipped && <span className="badge neutral">Pulado</span>}
                  {open ? <ChevronUp size={18} color="var(--muted)"/> : <ChevronDown size={18} color="var(--muted)"/>}
                </div>
              </div>

              {open && (
                <div style={{marginTop:14}}>
                  {lastLabel && <div className="last-load-box" style={{marginTop:0}}><History size={14} color="var(--accent)" /><span>Última carga: <strong>{lastLabel}</strong>{entry.lastDate ? ` (${formatDate(entry.lastDate)})` : ''}. Campos preenchidos para reutilizar (pode editar).</span></div>}
                  <div className="sets-table">
                    <div className="sets-head"><span>Série</span><span>Carga (kg)</span><span>Reps</span><span style={{textAlign:'right'}}>OK</span></div>
                    {entry.sets.map(set => (
                      <div className="set-row" key={set.id}>
                        <span style={{fontWeight:700, color:'var(--muted)'}}>{set.setIndex}</span>
                        <input className="set-input" type="number" min="0" step="0.5" value={set.weightKg} onChange={e=>updateSet(entry.id, set.id, {weightKg: e.target.value})} />
                        <input className="set-input" type="number" min="0" step="1" value={set.reps} onChange={e=>updateSet(entry.id, set.id, {reps: e.target.value})} />
                        <button className={`check-btn ${set.completed?'checked':''}`} onClick={()=>toggleSetComplete(entry.id, set.id)} aria-label="Concluir série"><CheckCircle2 size={18}/></button>
                      </div>
                    ))}
                  </div>
                  <div className="row" style={{marginTop:12, flexWrap:'wrap'}}>
                    <button className="btn btn-secondary btn-sm" onClick={()=>addSet(entry.id)}><Plus size={14}/> Série</button>
                    <button className="btn btn-secondary btn-sm" onClick={()=>startRest(entry.restSeconds||75)}><Timer size={14}/> Descanso</button>
                    <button className="btn btn-secondary btn-sm" onClick={()=>setReplaceEntry(entry)}><Replace size={14}/> Substituir</button>
                  </div>

                  <details className="details-box">
                    <summary>Ver técnica e detalhes</summary>
                    <div className="details-body">
                      <p className="small" style={{lineHeight:1.7, marginTop:0}}>{entry.instructions}</p>
                      {entry.tips && <p className="small" style={{color:'#ff9a9f'}}>Dica: {entry.tips}</p>}
                      {entry.selectionReason && <p className="small" style={{color:'#d0d0d0'}}><strong style={{color:'#fff'}}>Por que este exercício:</strong> {entry.selectionReason}</p>}
                      <label className="field" style={{marginTop:10}}>Observação (opcional)
                        <input className="input" value={entry.notes} onChange={e=>updateEntry(entry.id,{notes:e.target.value})} placeholder="Execução, ajuste, dor..." />
                      </label>
                      <button className="btn btn-secondary btn-sm" style={{marginTop:10}} onClick={()=>updateEntry(entry.id,{skipped:!entry.skipped, completed: entry.skipped ? entry.completed : false})}>{entry.skipped ? 'Desfazer pular' : 'Pular exercício'}</button>
                    </div>
                  </details>

                  <button className="btn btn-secondary btn-block" style={{marginTop:12, borderColor: entry.completed?'rgba(229,9,20,.5)':'var(--border)', background: entry.completed?'rgba(229,9,20,.08)':'transparent'}} onClick={()=>updateEntry(entry.id,{completed:!entry.completed, skipped: entry.completed ? entry.skipped : false})}>
                    <CheckCircle2 size={16} color={entry.completed?'var(--accent)':'currentColor'} /> {entry.completed ? 'Exercício concluído' : 'Marcar exercício como concluído'}
                  </button>
                </div>
              )}
            </div>
          );
        })}
      </div>

      <div className="card" style={{padding:20}}>
        <button className="btn btn-primary btn-block" onClick={finish}><Flag size={18}/> Finalizar treino</button>
        <p className="small" style={{textAlign:'center', margin:'10px 0 0'}}>Ao finalizar, as cargas e reps ficam salvas para você reutilizar no próximo treino deste exercício.</p>
      </div>

      {replaceEntry && <ReplaceModal entry={replaceEntry} onClose={()=>setReplaceEntry(null)} onSelect={(ex)=>replaceExercise(replaceEntry.id, ex)} />}
    </div>
  );
}

function StatBox({label,value}){ return <div className="card" style={{textAlign:'center'}}><div style={{fontSize:26,fontWeight:800}}>{value}</div><div className="small" style={{marginTop:6}}>{label}</div></div>; }

function ReplaceModal({ entry, onClose, onSelect }){
  const [q, setQ] = useState('');
  const sameMuscle = EXERCISES.filter(ex => (MUSCLE_LABELS[ex.primaryMuscle]===entry.muscleGroup || ex.primaryMuscle===entry.muscleKey) && ex.id !== entry.exerciseId);
  const base = sameMuscle.length ? sameMuscle : EXERCISES.filter(ex=>ex.id!==entry.exerciseId);
  const list = base.filter(ex => (ex.name + ' ' + (MUSCLE_LABELS[ex.primaryMuscle]||'')).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').includes(q.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'')));
  return (
    <div className="modal-backdrop" onClick={onClose}>
      <div className="modal" onClick={e=>e.stopPropagation()}>
        <div className="modal-header">
          <div>
            <h3>Substituir exercício</h3>
            <p className="muted" style={{margin:'6px 0 0'}}>Escolha um exercício para substituir {entry.name}.</p>
          </div>
          <button className="icon-btn" onClick={onClose}><X size={18}/></button>
        </div>
        <input className="input" placeholder="Buscar exercício" value={q} onChange={e=>setQ(e.target.value)} style={{marginBottom:14}} />
        <div className="list">
          {list.map(ex => (
            <button key={ex.id} className="exercise-row" style={{textAlign:'left'}} onClick={()=>onSelect(ex)}>
              <div className="exercise-icon"><EquipmentIcon exercise={ex} size={20}/></div>
              <div className="exercise-meta"><h4>{ex.name}</h4><p>{MUSCLE_LABELS[ex.primaryMuscle]} • {(ex.equipment||[]).slice(0,2).map(e=>({barbell:'Barra',dumbbells:'Halteres',machines:'Máquina',cables:'Cabo',kettlebell:'Kettlebell',bodyweight:'Peso corporal',pullupBar:'Barra fixa',bands:'Elástico',bench:'Banco',smith:'Smith',legPress:'Leg press',treadmill:'Esteira',bike:'Bike',elliptical:'Elíptico'})[e]||e).join(', ')}</p></div>
              <span className="badge neutral">Escolher</span>
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}
