import { useState } from 'react';
import { Save, RefreshCw, Trash2, User, Settings, Shield, Bot } from 'lucide-react';
import { GOAL_LABELS, EXP_LABELS, EQUIPMENT_LABELS, SPLIT_LABELS, MUSCLE_LABELS, SEX_LABELS, LOCATION_LABELS } from '../data/catalog.js';
import { formatDecimal } from '../utils/format.js';

export default function ProfileSettingsPage({ state, profile, updateProfile, regeneratePlan, deleteAllData, updateSettings }) {
  const [tab, setTab] = useState('perfil');
  const [editing, setEditing] = useState(false);
  const [form, setForm] = useState(() => ({ ...profile }));
  const [aiBaseUrl, setAiBaseUrl] = useState(state.settings?.aiBaseUrl || '');
  const [aiModel, setAiModel] = useState(state.settings?.aiModel || 'gpt-4o-mini');
  const [aiApiKey, setAiApiKey] = useState(state.settings?.aiApiKey || '');
  const [confirmDelete, setConfirmDelete] = useState(false);

  if (!profile) return null;
  const set = (k,v) => setForm(s => ({...s,[k]:v}));
  const toggleArr = (k, val) => setForm(s => { const arr = s[k]||[]; return {...s, [k]: arr.includes(val)?arr.filter(x=>x!==val):[...arr,val]}; });

  function saveProfile(regen){
    if (!form.name?.trim()) return;
    updateProfile(form, { regenerate: regen });
    setEditing(false);
  }
  function saveAi(){
    updateSettings({ aiBaseUrl: aiBaseUrl.trim(), aiModel: aiModel.trim() || 'gpt-4o-mini', aiApiKey: aiApiKey.trim() });
  }

  return (
    <div className="stack">
      <div className="row" style={{gap:10, flexWrap:'wrap'}}>
        <button className={`chip ${tab==='perfil'?'active':''}`} onClick={()=>setTab('perfil')}><span className="row" style={{gap:8}}><User size={14}/> Perfil</span></button>
        <button className={`chip ${tab==='config'?'active':''}`} onClick={()=>setTab('config')}><span className="row" style={{gap:8}}><Settings size={14}/> Configurações</span></button>
      </div>

      {tab==='perfil' && (
        <>
          <div className="card highlight">
            <div className="row-between" style={{gap:16, flexWrap:'wrap'}}>
              <div className="row" style={{gap:16}}>
                <div className="brand-mark" style={{width:72,height:72,borderRadius:24,fontSize:28,fontWeight:800}}>{(profile.name||'A').charAt(0).toUpperCase()}</div>
                <div>
                  <h2 style={{margin:'0 0 6px', fontSize:28}}>{profile.name}</h2>
                  <div className="muted">{profile.age} anos • {profile.heightCm} cm • {formatDecimal(profile.weightKg,1)} kg</div>
                  <div style={{color:'var(--accent)', marginTop:6, fontWeight:700}}>{GOAL_LABELS[profile.goal]}</div>
                </div>
              </div>
              <button className="btn btn-secondary" onClick={()=>{ setForm({...profile}); setEditing(e=>!e); }}>{editing ? 'Fechar edição' : 'Editar perfil'}</button>
            </div>
          </div>

          {!editing && (
            <div className="grid-2">
              <div className="card">
                <div className="section-head"><div><h3>Seu perfil</h3></div></div>
                <Row k="Objetivo" v={GOAL_LABELS[profile.goal]} />
                <Row k="Nível" v={EXP_LABELS[profile.experience]} />
                <Row k="Frequência" v={`${profile.trainingDaysPerWeek} dias/semana`} />
                <Row k="Duração" v={`${profile.sessionDurationMin} min`} />
                <Row k="Local" v={LOCATION_LABELS[profile.location]} />
                <Row k="Divisão" v={SPLIT_LABELS[profile.splitPreference]} />
              </div>
              <div className="card">
                <div className="section-head"><div><h3>Preferências</h3></div></div>
                <Row k="Equipamentos" v={(profile.equipment||[]).map(e=>EQUIPMENT_LABELS[e]||e).join(', ') || 'Não informado'} />
                <Row k="Prioridades" v={(profile.priorityMuscles||[]).map(m=>MUSCLE_LABELS[m]||m).join(', ') || 'Nenhuma'} />
                <Row k="Limitações" v={profile.limitations?.trim() || 'Nenhuma'} />
                <Row k="Evitar" v={profile.avoidExercises?.trim() || 'Nenhum'} />
              </div>
            </div>
          )}

          {editing && (
            <div className="card">
              <div className="section-head"><div><h3>Editar perfil</h3><p>Altere seus dados e gere um novo plano se necessário.</p></div></div>
              <div className="form-grid">
                <label className="field">Nome<input className="input" value={form.name||''} onChange={e=>set('name',e.target.value)} /></label>
                <label className="field">Sexo<select className="input" value={form.sex||'preferNot'} onChange={e=>set('sex',e.target.value)}>{Object.keys(SEX_LABELS).map(k=><option key={k} value={k}>{SEX_LABELS[k]}</option>)}</select></label>
                <label className="field">Idade<input className="input" type="number" min={13} max={80} value={form.age} onChange={e=>set('age',Number(e.target.value))} /></label>
                <label className="field">Altura (cm)<input className="input" type="number" min={130} max={220} value={form.heightCm} onChange={e=>set('heightCm',Number(e.target.value))} /></label>
                <label className="field">Peso (kg)<input className="input" type="number" min={35} max={200} step={0.1} value={form.weightKg} onChange={e=>set('weightKg',Number(e.target.value))} /></label>
                <label className="field">Objetivo<select className="input" value={form.goal} onChange={e=>set('goal',e.target.value)}>{Object.keys(GOAL_LABELS).map(k=><option key={k} value={k}>{GOAL_LABELS[k]}</option>)}</select></label>
                <label className="field">Nível<select className="input" value={form.experience} onChange={e=>set('experience',e.target.value)}>{Object.keys(EXP_LABELS).map(k=><option key={k} value={k}>{EXP_LABELS[k]}</option>)}</select></label>
                <label className="field">Local<select className="input" value={form.location} onChange={e=>set('location',e.target.value)}>{Object.keys(LOCATION_LABELS).map(k=><option key={k} value={k}>{LOCATION_LABELS[k]}</option>)}</select></label>
                <label className="field">Dias por semana<input className="input" type="number" min={2} max={6} value={form.trainingDaysPerWeek} onChange={e=>set('trainingDaysPerWeek',Number(e.target.value))} /></label>
                <label className="field">Duração (min)<input className="input" type="number" min={30} max={120} step={5} value={form.sessionDurationMin} onChange={e=>set('sessionDurationMin',Number(e.target.value))} /></label>
              </div>
              <div style={{marginTop:16}}>
                <div className="field" style={{marginBottom:10}}>Divisão</div>
                <div className="chips">{Object.keys(SPLIT_LABELS).map(k => <button key={k} className={`chip ${form.splitPreference===k?'active':''}`} onClick={()=>set('splitPreference',k)}>{SPLIT_LABELS[k]}</button>)}</div>
              </div>
              <div style={{marginTop:16}}>
                <div className="field" style={{marginBottom:10}}>Equipamentos</div>
                <div className="chips">{Object.keys(EQUIPMENT_LABELS).map(k => <button key={k} className={`chip ${(form.equipment||[]).includes(k)?'active':''}`} onClick={()=>toggleArr('equipment',k)}>{EQUIPMENT_LABELS[k]}</button>)}</div>
              </div>
              <div style={{marginTop:16}}>
                <div className="field" style={{marginBottom:10}}>Músculos prioritários</div>
                <div className="chips">{Object.keys(MUSCLE_LABELS).map(k => <button key={k} className={`chip ${(form.priorityMuscles||[]).includes(k)?'active':''}`} onClick={()=>toggleArr('priorityMuscles',k)}>{MUSCLE_LABELS[k]}</button>)}</div>
              </div>
              <div className="form-grid" style={{marginTop:16}}>
                <label className="field">Limitações / lesões<textarea className="input" value={form.limitations||''} onChange={e=>set('limitations',e.target.value)} /></label>
                <label className="field">Exercícios a evitar<textarea className="input" value={form.avoidExercises||''} onChange={e=>set('avoidExercises',e.target.value)} /></label>
              </div>
              <div className="row" style={{marginTop:18, flexWrap:'wrap'}}>
                <button className="btn btn-primary" onClick={()=>saveProfile(true)}><Save size={16}/> Salvar e regenerar plano</button>
                <button className="btn btn-secondary" onClick={()=>saveProfile(false)}>Salvar sem regenerar</button>
              </div>
            </div>
          )}

          <div className="row" style={{flexWrap:'wrap'}}>
            <button className="btn btn-secondary" onClick={()=>regeneratePlan('Novo plano gerado com base no seu perfil.')}><RefreshCw size={16}/> Gerar novo plano de treino</button>
            <button className="btn btn-secondary" style={{borderColor:'rgba(229,9,20,.35)', color:'#ffb3b7'}} onClick={()=>setConfirmDelete(true)}><Trash2 size={16}/> Apagar meus dados</button>
          </div>
        </>
      )}

      {tab==='config' && (
        <>
          <div className="card">
            <div className="section-head"><div><h3><span className="row" style={{gap:10}}><Bot size={18} color="var(--accent)"/> IA do assistente</span></h3><p>Configuração opcional para respostas via API compatível com OpenAI.</p></div></div>
            <div className="stack" style={{gap:14}}>
              <label className="field">URL base da API
                <input className="input" placeholder="https://api.openai.com/v1" value={aiBaseUrl} onChange={e=>setAiBaseUrl(e.target.value)} />
                <span className="field-hint">Use um endpoint compatível com Chat Completions. Em produção, prefira um backend/proxy.</span>
              </label>
              <label className="field">Modelo
                <input className="input" placeholder="gpt-4o-mini" value={aiModel} onChange={e=>setAiModel(e.target.value)} />
              </label>
              <label className="field">Chave da API
                <input className="input" type="password" placeholder="Cole sua chave" value={aiApiKey} onChange={e=>setAiApiKey(e.target.value)} />
                <span className="field-hint">No app iOS a chave é salva no Keychain. Nesta versão web de teste, a chave fica salva no localStorage deste navegador.</span>
              </label>
              <div className="row" style={{flexWrap:'wrap'}}>
                <button className="btn btn-primary" onClick={saveAi}><Save size={16}/> Salvar configuração de IA</button>
                <button className="btn btn-secondary" onClick={()=>{ setAiBaseUrl(''); setAiModel('gpt-4o-mini'); setAiApiKey(''); updateSettings({aiBaseUrl:'', aiModel:'gpt-4o-mini', aiApiKey:''}); }}>Limpar</button>
              </div>
            </div>
          </div>

          <div className="card">
            <div className="section-head"><div><h3>Como funciona</h3></div></div>
            <p className="settings-note">A geração de treinos funciona localmente no app com base no seu perfil e em princípios de ciência do exercício (sem precisar de chave). O assistente usa o modo local por padrão e, quando configurado, pode chamar uma API compatível com OpenAI Chat Completions. Se a API falhar (ou bloquear por CORS no navegador), o app volta automaticamente para o fallback local com base nos seus dados reais.</p>
          </div>

          <div className="grid-2">
            <div className="card">
              <div className="section-head"><div><h3>Idioma e unidades</h3></div></div>
              <Row k="Idioma" v="Português (Brasil)" />
              <Row k="Unidades" v="kg, cm, min" />
              <Row k="Formato de data" v="DD/MM/AAAA" />
              <Row k="Relógio" v="24 horas" />
            </div>
            <div className="card">
              <div className="section-head"><div><h3><span className="row" style={{gap:10}}><Shield size={18} color="var(--accent)"/> Privacidade e segurança</span></h3></div></div>
              <p className="settings-note">Seus dados são armazenados localmente neste navegador (localStorage). Você pode apagar todos os dados pelo botão "Apagar meus dados". O app não faz diagnóstico médico. Para menores de idade, recomenda supervisão profissional e evita prescrições agressivas.</p>
            </div>
          </div>

          <div className="card">
            <div className="section-head"><div><h3>Sobre esta versão</h3></div></div>
            <Row k="Aplicativo" v="Athletica AI" />
            <Row k="Versão" v="1.0.0 (Web Teste Windows)" />
            <Row k="Plataforma" v="Web (navegador)" />
            <Row k="Projeto original" v="SwiftUI iOS preservado em /AthleticaAI" />
          </div>
        </>
      )}

      {confirmDelete && (
        <div className="modal-backdrop" onClick={()=>setConfirmDelete(false)}>
          <div className="modal" style={{maxWidth:520}} onClick={e=>e.stopPropagation()}>
            <div className="modal-header"><div><h3>Apagar todos os dados?</h3><p className="muted" style={{margin:'6px 0 0'}}>Isso removerá seu perfil, histórico, plano e registros deste navegador.</p></div></div>
            <div className="row" style={{justifyContent:'flex-end', flexWrap:'wrap'}}>
              <button className="btn btn-secondary" onClick={()=>setConfirmDelete(false)}>Cancelar</button>
              <button className="btn btn-primary" style={{background:'#b0000a'}} onClick={()=>{ setConfirmDelete(false); deleteAllData(); }}>Apagar</button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

function Row({k,v}){ return <div className="kv"><span>{k}</span><strong style={{textAlign:'right'}}>{v}</strong></div>; }
