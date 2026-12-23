import { useMemo, useState } from 'react';
import { Search, Heart, ChevronRight, ArrowLeft, CheckCircle2, AlertTriangle, Repeat2, History, Trophy } from 'lucide-react';
import { EXERCISES, MUSCLE_LABELS, MUSCLE_GROUPS, EQUIPMENT_LABELS, byId } from '../data/catalog.js';
import EquipmentIcon from '../components/EquipmentIcon.jsx';
import { summarizeHistory } from '../utils/history.js';
import { formatDate, formatDecimal } from '../utils/format.js';

export default function ExercisesPage({ state, toggleFavorite }) {
  const [query, setQuery] = useState('');
  const [group, setGroup] = useState('');
  const [equip, setEquip] = useState('');
  const [selected, setSelected] = useState(null);
  const favorites = new Set(state.favorites || []);

  const equipFilters = [
    {key:'', label:'Todos', icon:null},
    {key:'dumbbells', label:'Halteres', icon:'dumbbells'},
    {key:'barbell', label:'Barra', icon:'barbell'},
    {key:'machines', label:'Máquinas', icon:'machines'},
    {key:'cables', label:'Cabos', icon:'cables'},
    {key:'bodyweight', label:'Corporal', icon:'bodyweight'},
    {key:'legPress', label:'Leg press', icon:'legPress'},
    {key:'smith', label:'Smith', icon:'smith'},
  ];

  const list = useMemo(() => {
    const q = query.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'');
    return EXERCISES.filter(ex => {
      const g = !group || ex.primaryMuscle === group;
      const e = !equip || (ex.equipment||[]).includes(equip) || (equip==='legPress' && ex.name.toLowerCase().includes('leg press'));
      const hay = [ex.name, ex.englishName, MUSCLE_LABELS[ex.primaryMuscle], ...(ex.secondaryMuscles||[]).map(m=>MUSCLE_LABELS[m]||m)].join(' ').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'');
      return g && e && (!q || hay.includes(q));
    });
  }, [query, group, equip]);

  if (selected) {
    const ex = selected;
    const isFav = favorites.has(ex.id);
    const hist = summarizeHistory(state.sessions, ex.id);
    return (
      <div className="stack">
        <button className="btn btn-ghost" onClick={()=>setSelected(null)} style={{paddingLeft:0, width:'fit-content'}}><ArrowLeft size={16}/> Voltar para a biblioteca</button>
        <div className="card highlight" style={{padding:28}}>
          <div className="row-between" style={{gap:16, flexWrap:'wrap'}}>
            <div className="row" style={{gap:16}}>
              <div style={{width:72,height:72,borderRadius:22,background:'rgba(229,9,20,.12)',display:'flex',alignItems:'center',justifyContent:'center',color:'var(--accent)'}}><EquipmentIcon exercise={ex} size={34}/></div>
              <div>
                <div className="kicker">{MUSCLE_LABELS[ex.primaryMuscle]}</div>
                <h2 style={{margin:'6px 0 8px', fontSize:30}}>{ex.name}</h2>
                <div className="chips">
                  <span className="badge">{MUSCLE_LABELS[ex.primaryMuscle]}</span>
                  {(ex.secondaryMuscles||[]).map(m => <span key={m} className="badge neutral">{MUSCLE_LABELS[m]||m}</span>)}
                  <span className="badge neutral">{ex.isCompound ? 'Composto' : 'Isolador'}</span>
                  <span className="badge neutral">{ex.difficulty === 'beginner' ? 'Iniciante' : ex.difficulty === 'intermediate' ? 'Intermediário' : 'Avançado'}</span>
                </div>
              </div>
            </div>
            <button className="icon-btn" onClick={()=>toggleFavorite(ex.id)} title="Favoritar"><Heart size={20} color={isFav?'var(--accent)':'currentColor'} fill={isFav?'var(--accent)':'none'} /></button>
          </div>
        </div>

        <div className="grid-4">
          <InfoBox label="Séries sugeridas" value={ex.recommendedSets || '3-4'} />
          <InfoBox label="Reps sugeridas" value={ex.recommendedReps || '8-12'} />
          <InfoBox label="Descanso" value={ex.restSeconds ? `${ex.restSeconds}s` : '60-90s'} />
          <InfoBox label="Seu PR (est.)" value={hist.pr ? `${formatDecimal(hist.pr.est1rm,1)} kg` : '—'} />
        </div>

        <div className="grid-2">
          <div className="card">
            <div className="section-head"><div><h3>Execução</h3><p>Passo a passo do movimento</p></div></div>
            <div className="list">
              {(ex.instructions||[]).map((step,i) => (
                <div key={i} className="row" style={{alignItems:'flex-start', gap:12}}>
                  <div style={{width:26,height:26,borderRadius:999,background:'rgba(229,9,20,.12)',color:'var(--accent)',display:'flex',alignItems:'center',justifyContent:'center',fontSize:12,fontWeight:800,flexShrink:0}}>{i+1}</div>
                  <p className="muted" style={{margin:0, lineHeight:1.7}}>{step}</p>
                </div>
              ))}
            </div>
          </div>
          <div className="stack" style={{gap:20}}>
            <div className="card">
              <div className="section-head"><div><h3>Equipamentos</h3></div></div>
              <div className="chips">{(ex.equipment||[]).map(eq => <span key={eq} className="badge neutral" style={{gap:8}}><EquipmentIcon equipment={eq} size={14}/>{EQUIPMENT_LABELS[eq]||eq}</span>)}</div>
            </div>
            <div className="card">
              <div className="section-head"><div><h3>Técnica recomendada</h3></div></div>
              <p className="muted" style={{margin:0, lineHeight:1.7}}><CheckCircle2 size={14} color="var(--accent)" style={{verticalAlign:'-2px'}}/> {ex.tips}</p>
              {ex.safety && <p className="muted" style={{margin:'10px 0 0', lineHeight:1.7}}><ShieldMini/> {ex.safety}</p>}
            </div>
          </div>
        </div>

        <div className="grid-2">
          <div className="card">
            <div className="section-head"><div><h3>Erros comuns</h3></div></div>
            <div className="list">
              {(ex.commonMistakes||[]).map((m,i)=>(<div key={i} className="row" style={{alignItems:'flex-start', gap:10}}><AlertTriangle size={16} color="var(--accent)" style={{marginTop:2,flexShrink:0}}/><p className="muted" style={{margin:0,lineHeight:1.6}}>{m}</p></div>))}
            </div>
          </div>
          <div className="card">
            <div className="section-head"><div><h3>Alternativas</h3></div></div>
            <div className="list">
              {(ex.alternatives||[]).map(id => byId(id)).filter(Boolean).map(alt => (
                <button key={alt.id} className="exercise-row" style={{textAlign:'left'}} onClick={()=>setSelected(alt)}>
                  <div className="exercise-icon"><EquipmentIcon exercise={alt} size={18}/></div>
                  <div className="exercise-meta"><h4>{alt.name}</h4><p>{MUSCLE_LABELS[alt.primaryMuscle]}</p></div>
                  <ChevronRight size={18} color="var(--muted)" />
                </button>
              ))}
              {(!ex.alternatives || ex.alternatives.length===0) && <p className="muted">Sem alternativas cadastradas.</p>}
            </div>
          </div>
        </div>

        <div className="card">
          <div className="section-head"><div><h3><span className="row" style={{gap:10}}><History size={18} color="var(--accent)"/> Seu histórico neste exercício</span></h3><p>Cargas salvas automaticamente ao concluir treinos</p></div></div>
          {hist.sessionsCount === 0 ? (
            <p className="muted" style={{margin:0}}>Você ainda não registrou este exercício. Ao concluir um treino, sua carga e reps serão salvas aqui para reutilizar na próxima vez.</p>
          ) : (
            <div className="stack" style={{gap:14}}>
              <div className="grid-3">
                <InfoBox label="Última carga" value={hist.last?.bestSet ? `${formatDecimal(hist.last.bestSet.weightKg,1)} kg × ${hist.last.bestSet.reps}` : '—'} />
                <InfoBox label="Melhor registro (PR)" value={hist.pr ? `${formatDecimal(hist.pr.weightKg,1)} kg × ${hist.pr.reps}` : '—'} />
                <InfoBox label="Volume total" value={`${Math.round(hist.totalVolume)} kg`} />
              </div>
              <div className="list">
                {hist.hist.slice(0,6).map((h, i) => (
                  <div key={i} className="history-item">
                    <div className="exercise-icon"><Trophy size={18} /></div>
                    <div className="grow">
                      <div style={{fontWeight:700}}>{formatDate(h.date)}</div>
                      <div className="small">{h.doneSets.length} séries • {Math.round(h.volume)} kg volume</div>
                    </div>
                    <div className="small" style={{textAlign:'right'}}>{h.bestSet ? `${formatDecimal(h.bestSet.weightKg,1)} kg × ${h.bestSet.reps}` : '—'}</div>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="stack">
      <div className="card">
        <div className="row" style={{gap:10}}>
          <Search size={18} color="var(--muted)" />
          <input className="input" style={{border:'none', padding:0, background:'transparent'}} placeholder="Buscar exercício ou músculo" value={query} onChange={e=>setQuery(e.target.value)} />
        </div>
      </div>
      <div className="chips">
        <button className={`chip ${group===''?'active':''}`} onClick={()=>setGroup('')}>Todos</button>
        {MUSCLE_GROUPS.map(m => <button key={m} className={`chip ${group===m?'active':''}`} onClick={()=>setGroup(group===m?'':m)}>{MUSCLE_LABELS[m]}</button>)}
      </div>
      <div className="chips">
        {equipFilters.map(f => (
          <button key={f.key} className={`chip ${equip===f.key?'active':''}`} onClick={()=>setEquip(equip===f.key?'':f.key)}>
            {f.icon ? <span style={{marginRight:6, display:'inline-flex', verticalAlign:'middle'}}><EquipmentIcon equipment={f.icon} size={14}/></span> : null}
            {f.label}
          </button>
        ))}
      </div>
      <div className="list">
        {list.map(ex => {
          const isFav = favorites.has(ex.id);
          const last = (state.sessions||[]).length ? summarizeHistory(state.sessions, ex.id).last : null;
          return (
            <div key={ex.id} className="exercise-row" style={{cursor:'pointer'}} onClick={()=>setSelected(ex)}>
              <div className="exercise-icon"><EquipmentIcon exercise={ex} size={22} /></div>
              <div className="exercise-meta">
                <h4>{ex.name}</h4>
                <p>{MUSCLE_LABELS[ex.primaryMuscle]} • {(ex.equipment||[]).slice(0,2).map(eq=>EQUIPMENT_LABELS[eq]||eq).join(', ')}</p>
                {last?.bestSet && <p style={{color:'#d7d7d7', marginTop:4}}>Última: {formatDecimal(last.bestSet.weightKg,1)} kg × {last.bestSet.reps}</p>}
              </div>
              <button className="icon-btn" style={{width:40,height:40}} onClick={(e)=>{e.stopPropagation(); toggleFavorite(ex.id);}} title="Favoritar">
                <Heart size={18} color={isFav?'var(--accent)':'currentColor'} fill={isFav?'var(--accent)':'none'} />
              </button>
              <ChevronRight size={18} color="var(--muted)" />
            </div>
          );
        })}
        {list.length===0 && <div className="empty"><h4>Nenhum exercício encontrado</h4><p>Tente outro termo ou limpe os filtros.</p></div>}
      </div>
    </div>
  );
}

function InfoBox({label, value}){ return <div className="card soft" style={{textAlign:'center', padding:14}}><div style={{fontWeight:800, fontSize:18}}>{value}</div><div className="small" style={{marginTop:4}}>{label}</div></div>; }
function ShieldMini(){ return <span style={{color:'var(--accent)', fontWeight:700}}>Segurança:</span>; }
