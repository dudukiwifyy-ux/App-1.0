import { Play, Calendar, Sparkles, Flame, TrendingUp, CheckCircle2, Dumbbell } from 'lucide-react';
import { formatDecimal, formatDuration, greeting, formatDate } from '../utils/format.js';
import { GOAL_LABELS } from '../data/catalog.js';

function calcWeek(sessions){
  const now = new Date();
  const day = now.getDay();
  const diffToMon = (day === 0 ? -6 : 1 - day);
  const start = new Date(now); start.setHours(0,0,0,0); start.setDate(now.getDate()+diffToMon);
  const end = new Date(start); end.setDate(start.getDate()+7);
  return (sessions||[]).filter(s => { const d=new Date(s.date); return d>=start && d<end; });
}
function sameDay(a,b){ const da=new Date(a), db=new Date(b); return da.getFullYear()===db.getFullYear() && da.getMonth()===db.getMonth() && da.getDate()===db.getDate(); }
function weekMessage(progress){ if(progress>=1) return 'Semana concluída. Excelente consistência!'; if(progress>=0.5) return 'Você está no caminho certo.'; if(progress>0) return 'Bom começo. Um treino de cada vez.'; return 'Sua semana começa agora.'; }
function Ring({progress, size=64, stroke=7}){
  const r=(size-stroke)/2; const c=2*Math.PI*r; const off=c*(1-Math.max(0,Math.min(1,progress)));
  return <svg width={size} height={size} style={{transform:'rotate(-90deg)'}}><circle cx={size/2} cy={size/2} r={r} stroke="#2b2b2b" strokeWidth={stroke} fill="none" /><circle cx={size/2} cy={size/2} r={r} stroke="var(--accent)" strokeWidth={stroke} fill="none" strokeDasharray={c} strokeDashoffset={off} strokeLinecap="round" /></svg>;
}

export default function HomePage({ state, profile, plan, today, setPage }) {
  const sessions = state.sessions || [];
  const weekSessions = calcWeek(sessions);
  const plannedDays = (plan?.days||[]).filter(d=>!d.isRest).length || profile?.trainingDaysPerWeek || 0;
  const doneWeek = weekSessions.length;
  const progress = plannedDays ? Math.min(1, doneWeek/plannedDays) : 0;
  const todayDone = !!(today && !today.isRest && sessions.some(s => sameDay(s.date, new Date()) && s.title === today.title));
  const last = sessions[0];

  return (
    <div className="stack">
      <div className="card highlight" style={{padding:24}}>
        <div className="row-between" style={{gap:16, flexWrap:'wrap', alignItems:'center'}}>
          <div>
            <div className="kicker">{greeting()}</div>
            <h2 className="hero-title" style={{marginTop:8}}>{(profile?.name||'Atleta').split(' ')[0]}</h2>
            <div className="row" style={{gap:8, marginTop:10}}>
              <Flame size={16} color="var(--accent)" />
              <span className="muted">{GOAL_LABELS[profile?.goal] || profile?.goal}</span>
            </div>
          </div>
          <button className="btn btn-secondary btn-sm" onClick={()=>setPage('profile')}>Ver perfil</button>
        </div>
      </div>

      <div className="card" style={{padding:24}}>
        <div className="row-between" style={{marginBottom:12, gap:16, flexWrap:'wrap'}}>
          <div>
            <div className="kicker">Treino de hoje</div>
            <h3 style={{fontSize:28, margin:'8px 0 4px'}}>{today?.isRest ? 'Descanso e recuperação' : (today?.title || 'Treino do dia')}</h3>
            <p className="muted" style={{margin:0, maxWidth:620}}>{today?.isRest ? 'Recupere bem: sono, hidratação e mobilidade leve ajudam na evolução.' : (today?.focus || 'Seu plano personalizado está pronto.')}</p>
          </div>
          {!today?.isRest && <span className="badge neutral">{today?.estimatedMinutes || 45} min</span>}
        </div>
        {!today?.isRest && today && (
          <>
            <div className="chips" style={{margin:'10px 0 18px'}}>
              <span className="badge">{(today.exercises||[]).length} exercícios</span>
              <span className="badge neutral">{(today.exercises||[]).reduce((s,e)=>s+Number(e.sets||0),0)} séries</span>
              {todayDone && <span className="badge success">Concluído hoje</span>}
            </div>
            <button className="btn btn-primary btn-block" onClick={()=>setPage('workouts')}>
              <Play size={18} /> {todayDone ? 'Ver treino de hoje' : 'Iniciar treino'}
            </button>
          </>
        )}
        {(!today || today?.isRest) && (
          <button className="btn btn-secondary" onClick={()=>setPage('workouts')} style={{marginTop:8}}><Calendar size={16}/> Ver semana de treinos</button>
        )}
      </div>

      <div className="grid-2">
        <div className="card">
          <div className="section-head"><div><h3>Progresso da semana</h3><p>{weekMessage(progress)}</p></div></div>
          <div className="row" style={{gap:18, alignItems:'center'}}>
            <div className="ring" style={{width:84,height:84}}>
              <Ring progress={progress} size={84} stroke={8} />
              <span style={{fontSize:16}}>{Math.round(progress*100)}%</span>
            </div>
            <div>
              <div style={{fontWeight:800, fontSize:20}}>{doneWeek} de {plannedDays} treinos</div>
              <p className="muted" style={{margin:'6px 0 0'}}>Consistência é o que gera resultado.</p>
            </div>
          </div>
        </div>

        <div className="card">
          <div className="section-head"><div><h3>Último treino</h3><p>Resumo rápido</p></div></div>
          {!last ? (
            <p className="muted" style={{margin:0}}>Quando você concluir um treino, o resumo aparece aqui.</p>
          ) : (
            <div className="stack" style={{gap:10}}>
              <div style={{fontWeight:800, fontSize:18}}>{last.title}</div>
              <div className="small">{formatDate(last.date)} • {formatDuration(last.durationSeconds||0)}</div>
              <div className="chips">
                <span className="badge neutral">{last.totalSets || 0} séries</span>
                <span className="badge neutral">{Math.round(last.totalVolumeKg||0)} kg</span>
              </div>
            </div>
          )}
        </div>
      </div>

      <div className="card">
        <div className="row-between" style={{gap:12, flexWrap:'wrap'}}>
          <div>
            <h3 style={{margin:0, fontSize:18}}>Acesso rápido</h3>
            <p className="muted" style={{margin:'4px 0 0'}}>O que você precisa, sem excesso.</p>
          </div>
          <div className="row" style={{gap:10, flexWrap:'wrap'}}>
            <button className="btn btn-secondary btn-sm" onClick={()=>setPage('progress')}><TrendingUp size={16}/> Progresso</button>
            <button className="btn btn-secondary btn-sm" onClick={()=>setPage('assistant')}><Sparkles size={16}/> Assistente</button>
            <button className="btn btn-secondary btn-sm" onClick={()=>setPage('workouts')}><Calendar size={16}/> Semana</button>
          </div>
        </div>
      </div>
    </div>
  );
}
