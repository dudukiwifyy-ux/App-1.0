import { useMemo, useState } from 'react';
import { LineChart as LineChartIcon, Plus, TrendingUp, Dumbbell, Calendar, Award, X } from 'lucide-react';
import { ResponsiveContainer, BarChart, Bar, XAxis, YAxis, Tooltip, CartesianGrid, LineChart, Line, Area, AreaChart } from 'recharts';
import { formatDate, formatDateTime, formatDecimal, formatDuration } from '../utils/format.js';
import { EXERCISES, MUSCLE_LABELS } from '../data/catalog.js';

function weekStart(date){
  const d = new Date(date); const day=d.getDay(); const diff=(day===0?-6:1-day); d.setDate(d.getDate()+diff); d.setHours(0,0,0,0); return d;
}
function sameWeek(a,b){ return weekStart(a).getTime() === weekStart(b).getTime(); }

export default function ProgressPage({ state, profile, plan, logWeight }) {
  const sessions = state.sessions || [];
  const weights = state.weights || [];
  const [tab, setTab] = useState('dashboard');
  const [exerciseId, setExerciseId] = useState('supino_reto');
  const [weightInput, setWeightInput] = useState(String(profile?.weightKg ?? 70));
  const [showWeightModal, setShowWeightModal] = useState(false);
  const [selectedSession, setSelectedSession] = useState(null);

  const weekSessions = sessions.filter(s => sameWeek(s.date, new Date()));
  const planned = (plan?.days||[]).filter(d=>!d.isRest).length || profile?.trainingDaysPerWeek || 0;
  const done = weekSessions.length;
  const progress = planned ? Math.min(1, done/planned) : 0;
  const streak = calcStreak(sessions);
  const weekVolume = weekSessions.reduce((s,x)=>s+Number(x.totalVolumeKg||0),0);

  const volumeData = useMemo(() => {
    const now = new Date();
    const out = [];
    for (let i=7;i>=0;i--){
      const d = new Date(now); d.setDate(d.getDate() - i*7);
      const start = weekStart(d); const end = new Date(start); end.setDate(end.getDate()+7);
      const label = start.toLocaleDateString('pt-BR',{day:'2-digit',month:'2-digit'});
      const bucket = sessions.filter(s => { const sd=new Date(s.date); return sd>=start && sd<end; });
      out.push({ semana: label, volume: Math.round(bucket.reduce((s,x)=>s+Number(x.totalVolumeKg||0),0)), treinos: bucket.length });
    }
    return out;
  }, [sessions]);

  const strengthOptions = useMemo(() => {
    const ids = new Set(sessions.flatMap(s => (s.entries||[]).map(e=>e.exerciseId)));
    const fromHistory = EXERCISES.filter(e=>ids.has(e.id));
    return fromHistory.length ? fromHistory : EXERCISES.filter(e => ['supino_reto','agachamento_livre','remada_curvada','desenvolvimento_halteres','rosca_direta'].includes(e.id));
  }, [sessions]);

  const strengthData = useMemo(() => {
    const points = [];
    [...sessions].sort((a,b)=>new Date(a.date)-new Date(b.date)).forEach(s => {
      const e = (s.entries||[]).find(x=>x.exerciseId===exerciseId);
      if (!e) return;
      const best = (e.sets||[]).filter(x=>x.completed && Number(x.weightKg)>0).sort((a,b)=>(Number(b.weightKg)*Number(b.reps))-(Number(a.weightKg)*Number(a.reps)))[0];
      if (best) points.push({ data: new Date(s.date).toLocaleDateString('pt-BR',{day:'2-digit',month:'2-digit'}), carga: Number(best.weightKg), reps: Number(best.reps) });
    });
    return points;
  }, [sessions, exerciseId]);

  const weightData = useMemo(() => [...weights].sort((a,b)=>new Date(a.date)-new Date(b.date)).slice(-20).map(w => ({ data: new Date(w.date).toLocaleDateString('pt-BR',{day:'2-digit',month:'2-digit'}), peso: Number(w.weightKg) })), [weights]);

  const prs = useMemo(() => {
    const best = {};
    sessions.forEach(s => (s.entries||[]).forEach(e => (e.sets||[]).forEach(set => {
      if (!set.completed || Number(set.weightKg) <= 0) return;
      const est = Number(set.reps) > 1 ? Number(set.weightKg) * (1 + Number(set.reps)/30) : Number(set.weightKg);
      if (!best[e.exerciseId] || est > best[e.exerciseId].est1rm) best[e.exerciseId] = { exerciseId:e.exerciseId, name:e.name, weightKg:Number(set.weightKg), reps:Number(set.reps), date:s.date, est1rm: est };
    })));
    return Object.values(best).sort((a,b)=>b.est1rm-a.est1rm);
  }, [sessions]);

  return (
    <div className="stack">
      <div className="row" style={{gap:10, flexWrap:'wrap'}}>
        <button className={`chip ${tab==='dashboard'?'active':''}`} onClick={()=>setTab('dashboard')}>Dashboard</button>
        <button className={`chip ${tab==='history'?'active':''}`} onClick={()=>setTab('history')}>Histórico de treinos</button>
      </div>

      {tab==='dashboard' && (
        <>
          <div className="grid-4">
            <StatCard label="Sequência" value={`${streak} dias`} icon={<TrendingUp size={16} color="var(--accent)"/>} />
            <StatCard label="Treinos concluídos" value={sessions.length} icon={<Dumbbell size={16} color="var(--accent)"/>} />
            <StatCard label="Volume da semana" value={`${formatDecimal(weekVolume,0)} kg`} icon={<LineChartIcon size={16} color="var(--accent)"/>} />
            <StatCard label="Sessões na semana" value={done} icon={<Calendar size={16} color="var(--accent)"/>} />
          </div>

          <div className="card">
            <div className="row-between" style={{gap:16, flexWrap:'wrap'}}>
              <div>
                <div className="section-head" style={{marginBottom:6}}><div><h3>Objetivo atual</h3><p>{labelGoal(profile?.goal)}</p></div></div>
                <div style={{fontWeight:800, fontSize:18}}>{done} de {planned} treinos nesta semana</div>
                <p className="muted" style={{margin:'6px 0 0'}}>Mantenha a consistência para evoluir em {labelGoal(profile?.goal).toLowerCase()}.</p>
              </div>
              <div className="ring" style={{width:84,height:84}}>
                <Ring progress={progress} size={84} stroke={8} />
                <span style={{fontSize:16}}>{Math.round(progress*100)}%</span>
              </div>
            </div>
          </div>

          <div className="card">
            <div className="section-head"><div><h3>Volume semanal</h3><p>Últimas 8 semanas</p></div></div>
            {volumeData.every(d=>d.volume===0) ? <p className="muted">Registre treinos para ver seu volume semanal aqui.</p> : (
              <div style={{width:'100%', height:280}}>
                <ResponsiveContainer>
                  <BarChart data={volumeData}>
                    <CartesianGrid stroke="#222" vertical={false} />
                    <XAxis dataKey="semana" stroke="#888" tick={{fill:'#aaa', fontSize:12}} />
                    <YAxis stroke="#888" tick={{fill:'#aaa', fontSize:12}} />
                    <Tooltip contentStyle={{background:'#151515', border:'1px solid #333', borderRadius:12}} formatter={(v)=>[`${v} kg`, 'Volume']} />
                    <Bar dataKey="volume" fill="#E50914" radius={[8,8,0,0]} />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            )}
          </div>

          <div className="card">
            <div className="row-between" style={{gap:12, flexWrap:'wrap'}}>
              <div className="section-head" style={{marginBottom:0}}><div><h3>Evolução de carga</h3><p>Acompanhe sua força por exercício</p></div></div>
              <select className="input" style={{maxWidth:320}} value={exerciseId} onChange={e=>setExerciseId(e.target.value)}>
                {strengthOptions.map(ex => <option key={ex.id} value={ex.id}>{ex.name}</option>)}
              </select>
            </div>
            <div style={{height:16}} />
            {strengthData.length===0 ? <p className="muted">Sem dados para este exercício ainda. Registre cargas no treino.</p> : (
              <div style={{width:'100%', height:280}}>
                <ResponsiveContainer>
                  <AreaChart data={strengthData}>
                    <defs><linearGradient id="g1" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#E50914" stopOpacity={0.45}/><stop offset="100%" stopColor="#E50914" stopOpacity={0}/></linearGradient></defs>
                    <CartesianGrid stroke="#222" vertical={false} />
                    <XAxis dataKey="data" stroke="#888" tick={{fill:'#aaa', fontSize:12}} />
                    <YAxis stroke="#888" tick={{fill:'#aaa', fontSize:12}} />
                    <Tooltip contentStyle={{background:'#151515', border:'1px solid #333', borderRadius:12}} formatter={(v)=>[`${v} kg`, 'Carga']} />
                    <Area type="monotone" dataKey="carga" stroke="#E50914" fill="url(#g1)" strokeWidth={3} />
                  </AreaChart>
                </ResponsiveContainer>
              </div>
            )}
          </div>

          <div className="card">
            <div className="row-between" style={{gap:12, flexWrap:'wrap'}}>
              <div className="section-head" style={{marginBottom:0}}><div><h3>Peso corporal</h3><p>Histórico de registros</p></div></div>
              <button className="btn btn-secondary btn-sm" onClick={()=>{ setWeightInput(String(profile?.weightKg ?? 70)); setShowWeightModal(true); }}><Plus size={16}/> Registrar peso</button>
            </div>
            <div style={{height:16}} />
            {weightData.length===0 ? <p className="muted">Nenhum registro de peso ainda.</p> : (
              <div style={{width:'100%', height:260}}>
                <ResponsiveContainer>
                  <LineChart data={weightData}>
                    <CartesianGrid stroke="#222" vertical={false} />
                    <XAxis dataKey="data" stroke="#888" tick={{fill:'#aaa', fontSize:12}} />
                    <YAxis stroke="#888" tick={{fill:'#aaa', fontSize:12}} domain={['dataMin - 1', 'dataMax + 1']} />
                    <Tooltip contentStyle={{background:'#151515', border:'1px solid #333', borderRadius:12}} formatter={(v)=>[`${formatDecimal(v,1)} kg`, 'Peso']} />
                    <Line type="monotone" dataKey="peso" stroke="#E50914" strokeWidth={3} dot={{fill:'#fff', stroke:'#E50914', strokeWidth:2}} />
                  </LineChart>
                </ResponsiveContainer>
              </div>
            )}
          </div>

          <div className="card">
            <div className="section-head"><div><h3>Recordes pessoais</h3><p>Melhor desempenho estimado (1RM)</p></div></div>
            {prs.length===0 ? <p className="muted">Seus recordes aparecerão aqui quando você registrar cargas nos treinos.</p> : (
              <div className="list">
                {prs.slice(0,8).map(pr => (
                  <div key={pr.exerciseId} className="history-item">
                    <div className="exercise-icon"><Award size={20}/></div>
                    <div className="grow">
                      <div style={{fontWeight:700}}>{pr.name}</div>
                      <div className="small">{formatDate(pr.date)} • {formatDecimal(pr.weightKg,1)} kg x {pr.reps}</div>
                    </div>
                    <div style={{fontWeight:800, color:'var(--accent)'}}>{formatDecimal(pr.est1rm,1)} kg</div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </>
      )}

      {tab==='history' && (
        <div className="card">
          <div className="section-head"><div><h3>Histórico de treinos</h3><p>Todos os treinos concluídos</p></div></div>
          {sessions.length===0 ? <div className="empty"><h4>Sem histórico</h4><p>Quando você concluir treinos, eles aparecerão aqui com todos os detalhes.</p></div> : (
            <div className="list">
              {sessions.map(s => (
                <button key={s.id} className="history-item" style={{textAlign:'left'}} onClick={()=>setSelectedSession(s)}>
                  <div className="exercise-icon"><Dumbbell size={20}/></div>
                  <div className="grow">
                    <div style={{fontWeight:700}}>{s.title}</div>
                    <div className="small">{formatDate(s.date)} • {s.focus}</div>
                    <div className="small" style={{color:'#ff9a9f'}}>{s.totalSets} séries • {s.totalReps} reps • {Math.round(s.totalVolumeKg||0)} kg</div>
                  </div>
                  <div className="small">{formatDuration(s.durationSeconds||0)}</div>
                </button>
              ))}
            </div>
          )}
        </div>
      )}

      {showWeightModal && (
        <div className="modal-backdrop" onClick={()=>setShowWeightModal(false)}>
          <div className="modal" style={{maxWidth:480}} onClick={e=>e.stopPropagation()}>
            <div className="modal-header"><div><h3>Registrar peso</h3><p className="muted" style={{margin:'6px 0 0'}}>Acompanhe sua evolução corporal.</p></div><button className="icon-btn" onClick={()=>setShowWeightModal(false)}><X size={18}/></button></div>
            <label className="field">Peso (kg)
              <input className="input" type="number" min={35} max={200} step={0.1} value={weightInput} onChange={e=>setWeightInput(e.target.value)} />
            </label>
            <button className="btn btn-primary btn-block" style={{marginTop:16}} onClick={()=>{ const v=Number(weightInput); if(v>0){ logWeight(v); setShowWeightModal(false); } }}>Salvar</button>
          </div>
        </div>
      )}

      {selectedSession && (
        <div className="modal-backdrop" onClick={()=>setSelectedSession(null)}>
          <div className="modal" onClick={e=>e.stopPropagation()}>
            <div className="modal-header"><div><h3>{selectedSession.title}</h3><p className="muted" style={{margin:'6px 0 0'}}>{formatDateTime(selectedSession.date)} • {selectedSession.focus}</p></div><button className="icon-btn" onClick={()=>setSelectedSession(null)}><X size={18}/></button></div>
            <div className="grid-4" style={{marginBottom:16}}>
              <StatBoxSmall label="Duração" value={formatDuration(selectedSession.durationSeconds||0)} />
              <StatBoxSmall label="Volume" value={`${Math.round(selectedSession.totalVolumeKg||0)} kg`} />
              <StatBoxSmall label="Séries" value={selectedSession.totalSets} />
              <StatBoxSmall label="Reps" value={selectedSession.totalReps} />
            </div>
            <div className="list">
              {(selectedSession.entries||[]).map(e => (
                <div key={e.id} className="card soft" style={{padding:14}}>
                  <div className="row-between"><div style={{fontWeight:700}}>{e.name}</div>{(e.completed || (e.sets||[]).some(s=>s.completed)) && <CheckCircle2 size={16} color="var(--accent)"/>}</div>
                  <div className="small" style={{marginTop:4}}>{e.muscleGroup} • {(e.sets||[]).filter(s=>s.completed).length}/{(e.sets||[]).length} séries</div>
                  {(e.sets||[]).filter(s=>s.completed).map(s => <div key={s.id} className="small" style={{marginTop:6}}>Série {s.setIndex}: {formatDecimal(s.weightKg,1)} kg x {s.reps}</div>)}
                  {e.notes ? <div className="small" style={{marginTop:6}}>Nota: {e.notes}</div> : null}
                </div>
              ))}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

function StatCard({label,value,icon}){ return <div className="card stat-card"><div className="stat-label">{icon}{label}</div><div className="stat-value">{value}</div></div>; }
function StatBoxSmall({label,value}){ return <div className="card soft" style={{textAlign:'center', padding:14}}><div style={{fontWeight:800,fontSize:20}}>{value}</div><div className="small" style={{marginTop:4}}>{label}</div></div>; }
function Ring({progress, size=64, stroke=7}){
  const r=(size-stroke)/2; const c=2*Math.PI*r; const off=c*(1-Math.max(0,Math.min(1,progress)));
  return <svg width={size} height={size} style={{transform:'rotate(-90deg)'}}><circle cx={size/2} cy={size/2} r={r} stroke="#2b2b2b" strokeWidth={stroke} fill="none" /><circle cx={size/2} cy={size/2} r={r} stroke="var(--accent)" strokeWidth={stroke} fill="none" strokeDasharray={c} strokeDashoffset={off} strokeLinecap="round" /></svg>;
}
function calcStreak(sessions){
  const days = new Set((sessions||[]).map(s => new Date(s.date).toDateString()));
  let streak=0; let cursor = new Date(); cursor.setHours(0,0,0,0);
  if (!days.has(cursor.toDateString())) cursor.setDate(cursor.getDate()-1);
  while (days.has(cursor.toDateString())) { streak++; cursor.setDate(cursor.getDate()-1); }
  return streak;
}
function labelGoal(goal){ return ({hypertrophy:'Hipertrofia muscular',fatLoss:'Emagrecimento',strength:'Força',endurance:'Resistência muscular',generalFitness:'Condicionamento geral',athletic:'Performance atlética',weightGain:'Ganho de peso',maintenance:'Manutenção do peso'})[goal] || 'Condicionamento geral'; }
