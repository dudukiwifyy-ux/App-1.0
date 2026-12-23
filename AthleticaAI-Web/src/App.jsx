import { Suspense, lazy, useEffect, useMemo, useState } from 'react';
import { Home, Dumbbell, LineChart, Bot, User, Flame, Smartphone, Monitor, Settings as SettingsIcon } from 'lucide-react';
import { loadState, saveState, resetState } from './utils/storage.js';
import { generatePlan } from './utils/generator.js';
import { askAssistant } from './utils/assistant.js';
import { uid, todayWeekday } from './utils/format.js';
import { MUSCLE_LABELS } from './data/catalog.js';
import Onboarding from './pages/Onboarding.jsx';
import HomePage from './pages/Home.jsx';
import WorkoutsPage from './pages/Workouts.jsx';
import ExercisesPage from './pages/Exercises.jsx';
import AssistantPage from './pages/Assistant.jsx';
import ProfileSettingsPage from './pages/ProfileSettings.jsx';

const ProgressPage = lazy(() => import('./pages/Progress.jsx'));

const NAV = [
  { id:'home', label:'Início', icon: Home },
  { id:'workouts', label:'Treinos', icon: Dumbbell },
  { id:'progress', label:'Progresso', icon: LineChart },
  { id:'assistant', label:'Assistente', icon: Bot },
  { id:'profile', label:'Perfil', icon: User },
];

export default function App() {
  const [state, setState] = useState(() => loadState());
  const [page, setPage] = useState('home');
  const [banner, setBanner] = useState('');
  const [pendingAction, setPendingAction] = useState({type:'none'});
  const [assistantBusy, setAssistantBusy] = useState(false);

  useEffect(() => { saveState(state); }, [state]);

  useEffect(() => {
    if (!banner) return;
    const t = setTimeout(() => setBanner(''), 2600);
    return () => clearTimeout(t);
  }, [banner]);

  const profile = state.profile;
  const plan = state.activePlan;
  const today = useMemo(() => (plan?.days||[]).find(d => d.weekdayIndex === todayWeekday()) || null, [plan]);

  function notify(msg){ setBanner(msg); }
  function patch(p){ setState(s => ({ ...s, ...p })); }

  function completeOnboarding(profileData) {
    const nextProfile = { ...profileData, id: profileData.id || uid(), createdAt: profileData.createdAt || new Date().toISOString(), updatedAt: new Date().toISOString(), onboardingCompleted: true };
    const weights = state.weights.length ? state.weights : [{ id: uid(), date: new Date().toISOString(), weightKg: Number(nextProfile.weightKg), note: 'Peso inicial' }];
    const newPlan = generatePlan({ profile: nextProfile, sessions: state.sessions });
    const chat = state.chat.length ? state.chat : [{ id: uid(), role:'assistant', content:`Olá, ${(nextProfile.name||'atleta').split(' ')[0]}! Sou seu assistente da Athletica AI. Posso ajustar seu treino, sugerir substituições, reorganizar sua semana e analisar seu progresso com base nos seus dados. Como posso ajudar hoje?`, createdAt: new Date().toISOString() }];
    setState(s => ({ ...s, profile: nextProfile, weights, activePlan: newPlan, chat }));
    setPage('home');
    notify('Plano personalizado criado!');
  }

  function updateProfile(nextProfile, { regenerate = false } = {}) {
    const updated = { ...profile, ...nextProfile, updatedAt: new Date().toISOString() };
    const newPlan = regenerate ? generatePlan({ profile: updated, sessions: state.sessions }) : state.activePlan;
    patch({ profile: updated, activePlan: newPlan });
    notify(regenerate ? 'Perfil atualizado e plano regenerado.' : 'Perfil atualizado.');
  }

  function regeneratePlan(reason = 'Plano atualizado com sucesso.') {
    if (!profile) return;
    const newPlan = generatePlan({ profile, sessions: state.sessions });
    patch({ activePlan: newPlan });
    notify(reason);
  }

  function applyAction(action) {
    if (!action || action.type === 'none' || !profile) { setPendingAction({type:'none'}); return; }
    if (action.type === 'prioritizeMuscle') {
      const set = new Set(profile.priorityMuscles || []);
      set.add(action.muscle);
      const updated = { ...profile, priorityMuscles: Array.from(set), updatedAt: new Date().toISOString() };
      const newPlan = generatePlan({ profile: updated, sessions: state.sessions });
      patch({ profile: updated, activePlan: newPlan });
      notify(`Prioridade aplicada: ${MUSCLE_LABELS[action.muscle] || action.muscle}.`);
    } else if (action.type === 'regeneratePlan' || action.type === 'reorganizeWeek' || action.type === 'missedWorkout' || action.type === 'replaceExercise') {
      regeneratePlan('Plano atualizado com sucesso.');
    }
    setPendingAction({type:'none'});
  }

  async function sendAssistantMessage(text) {
    const trimmed = String(text||'').trim();
    if (!trimmed || assistantBusy) return;
    const userMsg = { id: uid(), role:'user', content: trimmed, createdAt: new Date().toISOString() };
    setState(s => ({ ...s, chat: [...(s.chat||[]), userMsg] }));
    setAssistantBusy(true);
    const reply = await askAssistant({ text: trimmed, profile, plan, sessions: state.sessions, settings: state.settings });
    const assistantMsg = { id: uid(), role:'assistant', content: reply.message, createdAt: new Date().toISOString() };
    setState(s => ({ ...s, chat: [...(s.chat||[]), assistantMsg] }));
    setPendingAction(reply.action || {type:'none'});
    setAssistantBusy(false);
  }

  function saveSession(payload) {
    const allSets = (payload.entries||[]).flatMap(e => (e.sets||[]).filter(s=>s.completed));
    const record = {
      id: uid(),
      date: payload.date || new Date().toISOString(),
      title: payload.title,
      focus: payload.focus,
      durationSeconds: payload.durationSeconds || 0,
      completed: true,
      totalVolumeKg: allSets.reduce((sum,s)=> sum + (Number(s.reps||0) * Number(s.weightKg||0)), 0),
      totalSets: allSets.length,
      totalReps: allSets.reduce((sum,s)=> sum + Number(s.reps||0), 0),
      entries: payload.entries || [],
      notes: payload.notes || ''
    };
    setState(s => ({ ...s, sessions: [record, ...(s.sessions||[])] }));
    notify('Treino concluído e salvo no histórico.');
    setPage('home');
  }

  function logWeight(weightKg) {
    const entry = { id: uid(), date: new Date().toISOString(), weightKg: Number(weightKg), note: 'Registro manual' };
    setState(s => ({
      ...s,
      weights: [entry, ...(s.weights||[])],
      profile: s.profile ? { ...s.profile, weightKg: Number(weightKg), updatedAt: new Date().toISOString() } : s.profile
    }));
    notify('Peso atualizado.');
  }

  function toggleFavorite(exerciseId) {
    setState(s => {
      const set = new Set(s.favorites || []);
      if (set.has(exerciseId)) set.delete(exerciseId); else set.add(exerciseId);
      return { ...s, favorites: Array.from(set) };
    });
  }

  function deleteAllData() {
    const fresh = resetState();
    setState(fresh);
    setPendingAction({type:'none'});
    setPage('home');
    notify('Dados apagados deste dispositivo.');
  }

  function updateSettings(next){ patch({ settings: { ...state.settings, ...next } }); notify('Configurações salvas.'); }

  const contentProps = { state, profile, plan, today, setPage, notify, updateProfile, regeneratePlan, saveSession, logWeight, toggleFavorite, deleteAllData, updateSettings, sendAssistantMessage, assistantBusy, pendingAction, applyAction, setPendingAction };

  if (!profile?.onboardingCompleted) {
    return <Onboarding initialProfile={profile} onComplete={completeOnboarding} mobilePreview={state.settings.mobilePreview} />;
  }

  const pageTitle = {
    home: ['Início', 'Seu painel de treino personalizado'],
    workouts: ['Treinos', 'Sua semana e sessões de treino'],
    progress: ['Progresso', 'Acompanhe sua evolução real'],
    assistant: ['Assistente', 'Tire dúvidas e ajuste seu plano'],
    profile: ['Perfil', 'Seus dados e configurações'],
    exercises: ['Biblioteca', 'Exercícios e execução correta'],
  }[page] || ['Athletica AI',''];

  const main = (
    <div className="desktop-shell">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark"><Flame size={22} color="#fff" /></div>
          <div>
            <h1>Athletica AI</h1>
            <p>Treino inteligente</p>
          </div>
        </div>
        <div className="nav-group">
          {NAV.map(item => {
            const Icon = item.icon;
            return <button key={item.id} className={`nav-btn ${page===item.id?'active':''}`} onClick={()=>setPage(item.id)}><Icon className="nav-icon" /><span>{item.label}</span></button>;
          })}
          <button className={`nav-btn ${page==='exercises'?'active':''}`} onClick={()=>setPage('exercises')}><Dumbbell className="nav-icon" /><span>Biblioteca</span></button>
        </div>
        <div className="sidebar-foot">
          <strong style={{color:'#fff'}}>Modo teste (Web)</strong>
          <div style={{marginTop:6}}>Versão para navegador no Windows. Seus dados ficam salvos neste navegador (localStorage).</div>
        </div>
      </aside>

      <div className="main-wrap">
        <header className="topbar">
          <div className="topbar-left">
            <div>
              <h2 className="page-title">{pageTitle[0]}</h2>
              <p className="page-sub">{pageTitle[1]}</p>
            </div>
          </div>
          <div className="topbar-actions">
            <button className="icon-btn" title={state.settings.mobilePreview ? 'Modo desktop' : 'Modo preview iPhone'} onClick={()=>updateSettings({mobilePreview: !state.settings.mobilePreview})}>
              {state.settings.mobilePreview ? <Monitor size={18} /> : <Smartphone size={18} />}
            </button>
            <button className="icon-btn" title="Configurações" onClick={()=>setPage('profile')}><SettingsIcon size={18} /></button>
          </div>
        </header>

        <main className="content">
          <Suspense fallback={<div className="card"><p className="muted" style={{margin:0}}>Carregando...</p></div>}>
            {page === 'home' && <HomePage {...contentProps} />}
            {page === 'workouts' && <WorkoutsPage {...contentProps} />}
            {page === 'progress' && <ProgressPage {...contentProps} />}
            {page === 'assistant' && <AssistantPage {...contentProps} />}
            {page === 'profile' && <ProfileSettingsPage {...contentProps} />}
            {page === 'exercises' && <ExercisesPage {...contentProps} />}
          </Suspense>
        </main>
      </div>

      <nav className="mobile-nav-desktop">
        {NAV.map(item => { const Icon=item.icon; return <button key={item.id} className={page===item.id?'active':''} onClick={()=>setPage(item.id)}><Icon size={20} /><span>{item.label}</span></button>; })}
      </nav>
    </div>
  );

  const wrapped = state.settings.mobilePreview ? (
    <div className="preview-wrap">
      <div className="phone-frame">
        <div className="phone-notch" />
        <div className="phone-screen">
          <div className="mobile-top">
            <div className="row-between">
              <div>
                <p className="kicker" style={{margin:0,color:'#ff8a90'}}>Athletica AI</p>
                <h2>{pageTitle[0]}</h2>
                <p>{pageTitle[1]}</p>
              </div>
              <button className="icon-btn" onClick={()=>updateSettings({mobilePreview:false})} title="Sair do preview"><Monitor size={18}/></button>
            </div>
          </div>
          <div className="mobile-content">
            <Suspense fallback={<div className="card"><p className="muted" style={{margin:0}}>Carregando...</p></div>}>
              {page === 'home' && <HomePage {...contentProps} mobile />}
              {page === 'workouts' && <WorkoutsPage {...contentProps} mobile />}
              {page === 'progress' && <ProgressPage {...contentProps} mobile />}
              {page === 'assistant' && <AssistantPage {...contentProps} mobile />}
              {page === 'profile' && <ProfileSettingsPage {...contentProps} mobile />}
              {page === 'exercises' && <ExercisesPage {...contentProps} mobile />}
            </Suspense>
          </div>
        </div>
        <nav className="mobile-nav">
          {NAV.map(item => { const Icon=item.icon; return <button key={item.id} className={page===item.id?'active':''} onClick={()=>setPage(item.id)}><Icon size={20} /><span>{item.label}</span></button>; })}
        </nav>
      </div>
    </div>
  ) : main;

  return (
    <div className="app-root">
      {banner && <div className="banner"><Flame size={18} color="#E50914" /><span>{banner}</span></div>}
      {wrapped}
    </div>
  );
}
