import { useMemo, useState } from 'react';
import { Flame, ChevronLeft, ChevronRight, CheckCircle2, Dumbbell, HeartPulse, Sparkles, Target, User, Calendar, Clock, MapPin, Wrench, Shield, Ban, Moon } from 'lucide-react';
import { GOAL_LABELS, EXP_LABELS, EXP_DESC, EQUIPMENT_LABELS, SPLIT_LABELS, MUSCLE_LABELS, SEX_LABELS, LOCATION_LABELS } from '../data/catalog.js';
import { formatDecimal } from '../utils/format.js';
import EquipmentIcon from '../components/EquipmentIcon.jsx';

const GOALS = Object.keys(GOAL_LABELS);
const EXPS = Object.keys(EXP_LABELS);
const EQUIPMENT = Object.keys(EQUIPMENT_LABELS);
const SPLITS = Object.keys(SPLIT_LABELS);
const MUSCLES = Object.keys(MUSCLE_LABELS);

export default function Onboarding({ initialProfile, onComplete, mobilePreview }) {
  const [step, setStep] = useState(0);
  const [dir, setDir] = useState(1);
  const [p, setP] = useState({
    name: initialProfile?.name || '',
    age: initialProfile?.age ?? 25,
    heightCm: initialProfile?.heightCm ?? 170,
    weightKg: initialProfile?.weightKg ?? 70,
    sex: initialProfile?.sex || 'preferNot',
    goal: initialProfile?.goal || 'hypertrophy',
    experience: initialProfile?.experience || 'beginner',
    trainingDaysPerWeek: initialProfile?.trainingDaysPerWeek ?? 4,
    sessionDurationMin: initialProfile?.sessionDurationMin ?? 60,
    location: initialProfile?.location || 'gym',
    equipment: initialProfile?.equipment?.length ? initialProfile.equipment : Object.keys(EQUIPMENT_LABELS),
    splitPreference: initialProfile?.splitPreference || 'aiRecommended',
    limitations: initialProfile?.limitations || '',
    priorityMuscles: initialProfile?.priorityMuscles || [],
    avoidExercises: initialProfile?.avoidExercises || '',
    recoveryDays: initialProfile?.recoveryDays?.length ? initialProfile.recoveryDays : [1],
  });

  const set = (k,v) => setP(s => ({...s, [k]:v}));
  const toggleArr = (k, val) => setP(s => ({...s, [k]: (s[k]||[]).includes(val) ? s[k].filter(x=>x!==val) : [...(s[k]||[]), val]}));

  const screens = useMemo(() => ([
    { key:'intro', type:'intro' },
    { key:'name', type:'input', icon:<User size={18}/>, title:'Como você quer ser chamado?', subtitle:'Usaremos seu nome para personalizar sua experiência.', field:'name', placeholder:'Seu nome', inputType:'text' },
    { key:'age', type:'number', icon:<User size={18}/>, title:'Qual é a sua idade?', subtitle:'Isso ajuda a ajustar volume e segurança do treino.', field:'age', min:13, max:80, suffix:'anos' },
    { key:'height', type:'number', icon:<User size={18}/>, title:'Qual é a sua altura?', subtitle:'Usamos sua altura para montar seu perfil.', field:'heightCm', min:130, max:220, suffix:'cm' },
    { key:'weight', type:'range', icon:<User size={18}/>, title:'Qual é o seu peso atual?', subtitle:'Você poderá atualizar depois e acompanhar no progresso.', field:'weightKg', min:35, max:180, step:0.5, suffix:'kg', decimals:1 },
    { key:'sex', type:'single', icon:<User size={18}/>, title:'Qual é o seu sexo?', subtitle:'Opcional. Ajuda apenas no contexto do perfil.', field:'sex', options: Object.keys(SEX_LABELS).map(k=>({value:k,label:SEX_LABELS[k]})) },
    { key:'goal', type:'single', icon:<Target size={18}/>, title:'Qual é o seu objetivo principal?', subtitle:'Seu plano será montado com base na meta principal.', field:'goal', options: GOALS.map(g=>({value:g,label:GOAL_LABELS[g]})) },
    { key:'exp', type:'single', icon:<Dumbbell size={18}/>, title:'Qual é o seu nível de treino?', subtitle:'Isso define volume, intensidade e progressão.', field:'experience', options: EXPS.map(x=>({value:x,label:EXP_LABELS[x], desc:EXP_DESC[x]})) },
    { key:'days', type:'range', icon:<Calendar size={18}/>, title:'Quantos dias por semana você pode treinar?', subtitle:'Escolha uma frequência realista para manter consistência.', field:'trainingDaysPerWeek', min:2, max:6, step:1, suffix:'dias/semana', decimals:0 },
    { key:'duration', type:'range', icon:<Clock size={18}/>, title:'Quanto tempo você tem por sessão?', subtitle:'Ajustaremos a quantidade de exercícios ao seu tempo.', field:'sessionDurationMin', min:30, max:120, step:5, suffix:'min', decimals:0 },
    { key:'location', type:'single', icon:<MapPin size={18}/>, title:'Onde você treina?', subtitle:'Isso muda a seleção de exercícios e equipamentos.', field:'location', options: Object.keys(LOCATION_LABELS).map(k=>({value:k,label:LOCATION_LABELS[k]})) },
    { key:'equipment', type:'multi', icon:<Wrench size={18}/>, title:'Quais equipamentos você tem disponível?', subtitle:'Selecione todos os que você pode usar.', field:'equipment', options: EQUIPMENT.map(k=>({value:k,label:EQUIPMENT_LABELS[k], icon:k})) },
    { key:'split', type:'single', icon:<Calendar size={18}/>, title:'Qual divisão de treino você prefere?', subtitle:'Se tiver dúvida, deixe a IA recomendar.', field:'splitPreference', options: SPLITS.map(k=>({value:k,label:SPLIT_LABELS[k]})) },
    { key:'priority', type:'multi', icon:<Target size={18}/>, title:'Quais músculos você quer priorizar?', subtitle:'Opcional. Vamos dar um pouco mais de foco a eles.', field:'priorityMuscles', options: MUSCLES.map(k=>({value:k,label:MUSCLE_LABELS[k]})), optional:true },
    { key:'limitations', type:'textarea', icon:<Shield size={18}/>, title:'Você tem alguma lesão ou limitação?', subtitle:'Opcional. Vamos evitar exercícios desconfortáveis.', field:'limitations', placeholder:'Ex.: dor no joelho, desconforto no ombro...' , optional:true },
    { key:'avoid', type:'textarea', icon:<Ban size={18}/>, title:'Há algum exercício que você quer evitar?', subtitle:'Opcional. Pode citar nomes de exercícios ou movimentos.', field:'avoidExercises', placeholder:'Ex.: agachamento livre, levantamento terra...' , optional:true },
    { key:'recovery', type:'single', icon:<Moon size={18}/>, title:'Qual dia você prefere descansar?', subtitle:'Usaremos isso para distribuir sua semana.', field:'recoveryDays', options: [[1,'Domingo'],[2,'Segunda'],[3,'Terça'],[4,'Quarta'],[5,'Quinta'],[6,'Sexta'],[7,'Sábado']].map(([v,l])=>({value:v,label:l})), mapValue:(v)=>[v], unmapValue:(arr)=>Array.isArray(arr)?arr[0]:1 },
    { key:'summary', type:'summary' },
  ]), []);

  const total = screens.length;
  const s = screens[step];
  const progress = ((step + 1) / total) * 100;

  function canContinue() {
    if (s.type === 'intro' || s.type === 'summary') return true;
    if (s.optional) return true;
    if (s.type === 'input') return String(p[s.field] || '').trim().length > 0;
    if (s.type === 'multi') return (p[s.field] || []).length > 0;
    return true;
  }

  function goNext() {
    if (!canContinue()) return;
    if (step < total - 1) { setDir(1); setStep(step + 1); }
    else onComplete(p);
  }
  function goBack() { if (step > 0) { setDir(-1); setStep(step - 1); } }

  const animKey = `${step}-${s.key}`;

  return (
    <div className="app-root" style={{minHeight:'100vh', padding: mobilePreview?10:0}}>
      <div style={{maxWidth:920, margin:'0 auto', padding: mobilePreview?16:28}}>
        <div className="row-between" style={{marginBottom:18}}>
          <div className="row" style={{gap:12}}>
            {step > 0 ? <button className="icon-btn" onClick={goBack} aria-label="Voltar"><ChevronLeft size={18}/></button> : <div style={{width:42}}/>}
            <div className="brand" style={{padding:0}}>
              <div className="brand-mark"><Flame size={20} color="#fff"/></div>
              <div><h1 style={{fontSize:18}}>Athletica AI</h1><p>Configuração inicial</p></div>
            </div>
          </div>
          <div className="muted" style={{fontWeight:700}}>{step+1}/{total}</div>
        </div>
        <div className="progress-track" style={{marginBottom:24}}><div className="progress-fill" style={{width:`${progress}%`}}/></div>

        <div key={animKey} className={`onboard-anim ${dir >= 0 ? 'enter-forward' : 'enter-back'}`}>
          {s.type === 'intro' && (
            <div className="card highlight" style={{padding: mobilePreview?24:34}}>
              <div className="badge">Seu treino inteligente</div>
              <h2 style={{fontSize: mobilePreview?34:48, margin:'16px 0 6px', lineHeight:1.05}}>Seu treino.</h2>
              <h2 style={{fontSize: mobilePreview?34:48, margin:0, lineHeight:1.05, color:'var(--accent)'}}>Sua evolução.</h2>
              <p className="muted" style={{fontSize:16, lineHeight:1.75, maxWidth:620, marginTop:18}}>
                A Athletica AI cria treinos personalizados para o seu objetivo, nível e rotina — com acompanhamento real em português.
              </p>
              <div className="stack" style={{marginTop:24, gap:14}}>
                <Feature icon={<Dumbbell size={18}/>} text="Plano gerado com base no seu perfil" />
                <Feature icon={<HeartPulse size={18}/>} text="Cargas salvas por exercício para você reutilizar" />
                <Feature icon={<Sparkles size={18}/>} text="Assistente de treino inteligente" />
              </div>
            </div>
          )}

          {s.type === 'input' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <input className="input input-lg" type={s.inputType||'text'} value={p[s.field]} onChange={e=>set(s.field, e.target.value)} placeholder={s.placeholder} autoFocus />
            </QuestionCard>
          )}

          {s.type === 'number' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <div className="row" style={{gap:12, alignItems:'center'}}>
                <input className="input input-lg" type="number" min={s.min} max={s.max} value={p[s.field]} onChange={e=>set(s.field, Number(e.target.value))} />
                <span className="muted" style={{fontWeight:700, minWidth:44}}>{s.suffix}</span>
              </div>
            </QuestionCard>
          )}

          {s.type === 'range' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <div className="range-big">
                <div className="range-value">{s.decimals ? formatDecimal(p[s.field], s.decimals) : p[s.field]} <span>{s.suffix}</span></div>
                <input type="range" min={s.min} max={s.max} step={s.step||1} value={p[s.field]} onChange={e=>set(s.field, Number(e.target.value))} />
                <div className="row-between muted small"><span>{s.min} {s.suffix}</span><span>{s.max} {s.suffix}</span></div>
              </div>
            </QuestionCard>
          )}

          {s.type === 'single' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <div className="list">
                {s.options.map(opt => {
                  const current = s.unmapValue ? s.unmapValue(p[s.field]) : p[s.field];
                  const active = current === opt.value;
                  return (
                    <button key={String(opt.value)} className={`choice-card ${active?'active':''}`} onClick={()=> set(s.field, s.mapValue ? s.mapValue(opt.value) : opt.value)}>
                      <div className="row-between" style={{alignItems:'center'}}>
                        <div>
                          <div style={{fontWeight:800, marginBottom: opt.desc?4:0}}>{opt.label}</div>
                          {opt.desc && <div className="small">{opt.desc}</div>}
                        </div>
                        <div className={`choice-radio ${active?'active':''}`}>{active && <CheckCircle2 size={18}/>}</div>
                      </div>
                    </button>
                  );
                })}
              </div>
            </QuestionCard>
          )}

          {s.type === 'multi' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <div className="chips" style={{gap:10}}>
                {s.options.map(opt => {
                  const active = (p[s.field]||[]).includes(opt.value);
                  return (
                    <button key={String(opt.value)} className={`chip chip-lg ${active?'active':''}`} onClick={()=>toggleArr(s.field, opt.value)}>
                      {opt.icon ? <span style={{marginRight:8, display:'inline-flex', verticalAlign:'middle', color: active?'#fff':'var(--muted)'}}><EquipmentIcon equipment={opt.icon} size={16}/></span> : null}
                      {opt.label}
                    </button>
                  );
                })}
              </div>
              {s.optional && <p className="small" style={{marginTop:14}}>Se não quiser priorizar nenhum, é só continuar.</p>}
            </QuestionCard>
          )}

          {s.type === 'textarea' && (
            <QuestionCard icon={s.icon} title={s.title} subtitle={s.subtitle}>
              <textarea className="input" rows={5} value={p[s.field]} onChange={e=>set(s.field, e.target.value)} placeholder={s.placeholder} />
              {s.optional && <p className="small" style={{marginTop:10}}>Opcional. Deixe em branco se não houver.</p>}
            </QuestionCard>
          )}

          {s.type === 'summary' && (
            <div className="card" style={{padding:24}}>
              <div className="kicker">Tudo pronto</div>
              <h2 style={{margin:'8px 0 6px', fontSize:30}}>Revise seu perfil</h2>
              <p className="muted" style={{marginTop:0, marginBottom:20}}>Se estiver tudo certo, vamos gerar seu plano personalizado.</p>
              <div className="card soft" style={{marginBottom:14}}>
                <div className="row" style={{gap:14}}>
                  <div className="brand-mark" style={{width:56,height:56,borderRadius:18,fontSize:22,fontWeight:800}}>{(p.name||'A').charAt(0).toUpperCase()}</div>
                  <div>
                    <div style={{fontSize:20,fontWeight:800}}>{p.name||'Atleta'}</div>
                    <div className="muted">{p.age} anos • {p.heightCm} cm • {formatDecimal(p.weightKg,1)} kg</div>
                  </div>
                </div>
              </div>
              <div className="card soft">
                <SummaryRow k="Objetivo" v={GOAL_LABELS[p.goal]} />
                <SummaryRow k="Nível" v={EXP_LABELS[p.experience]} />
                <SummaryRow k="Frequência" v={`${p.trainingDaysPerWeek} dias/semana`} />
                <SummaryRow k="Duração" v={`${p.sessionDurationMin} min`} />
                <SummaryRow k="Local" v={LOCATION_LABELS[p.location]} />
                <SummaryRow k="Divisão" v={SPLIT_LABELS[p.splitPreference]} />
                <SummaryRow k="Equipamentos" v={(p.equipment||[]).map(k=>EQUIPMENT_LABELS[k]).slice(0,5).join(', ') + ((p.equipment||[]).length>5?` +${p.equipment.length-5}`:'')} />
                <SummaryRow k="Prioridades" v={p.priorityMuscles.length ? p.priorityMuscles.map(m=>MUSCLE_LABELS[m]).join(', ') : 'Nenhuma'} />
              </div>
              {Number(p.age) < 18 && <div className="card" style={{marginTop:14, borderColor:'rgba(229,9,20,.35)', background:'rgba(229,9,20,.06)'}}><strong style={{color:'#ffb3b7'}}>Segurança:</strong> <span className="muted">para menores de idade, o plano terá volume moderado e progressão conservadora. Procure orientação profissional.</span></div>}
            </div>
          )}
        </div>

        <div style={{marginTop:22, display:'flex', gap:12, flexWrap:'wrap'}}>
          {step>0 && <button className="btn btn-secondary" onClick={goBack} style={{minWidth:140}}>Voltar</button>}
          {s.optional && <button className="btn btn-secondary" onClick={()=>{ setDir(1); setStep(step+1); }}>Pular</button>}
          <button className="btn btn-primary btn-block" onClick={goNext} disabled={!canContinue()} style={{opacity:canContinue()?1:.55}}>
            {s.type==='summary' ? 'Gerar meu plano' : (s.type==='intro' ? 'Começar' : 'Continuar')} <ChevronRight size={18}/>
          </button>
        </div>
      </div>
    </div>
  );
}

function QuestionCard({ icon, title, subtitle, children }) {
  return (
    <div className="card" style={{padding:28}}>
      <div className="q-head">
        <div className="q-icon">{icon}</div>
        <div className="kicker">Pergunta</div>
      </div>
      <h2 style={{margin:'10px 0 8px', fontSize:30, lineHeight:1.2}}>{title}</h2>
      <p className="muted" style={{marginTop:0, marginBottom:24, lineHeight:1.7}}>{subtitle}</p>
      {children}
    </div>
  );
}
function Feature({icon,text}){ return <div className="row" style={{gap:12}}><div style={{color:'var(--accent)'}}>{icon}</div><div>{text}</div></div>; }
function SummaryRow({k,v}){ return <div className="kv"><span>{k}</span><strong style={{textAlign:'right'}}>{v}</strong></div>; }
