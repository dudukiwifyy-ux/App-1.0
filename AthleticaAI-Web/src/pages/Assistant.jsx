import { useEffect, useRef, useState } from 'react';
import { Send, Sparkles, Wand2 } from 'lucide-react';
import { actionLabel } from '../utils/assistant.js';

const SUGGESTIONS = [
  'Como deixar meu treino de peito mais eficiente?',
  'Perdi o treino de ontem. O que faço hoje?',
  'Quero priorizar ombros',
  'Reorganize minha semana de treinos',
  'Estou em platô, o que ajustar?'
];

export default function AssistantPage({ state, sendAssistantMessage, assistantBusy, pendingAction, applyAction }) {
  const [input, setInput] = useState('');
  const listRef = useRef(null);
  const messages = state.chat || [];

  useEffect(() => { listRef.current?.scrollTo({ top: listRef.current.scrollHeight, behavior:'smooth' }); }, [messages.length, assistantBusy]);

  function send(text) {
    const v = String(text ?? input).trim();
    if (!v) return;
    setInput('');
    sendAssistantMessage(v);
  }

  const pendingLabel = actionLabel(pendingAction);

  return (
    <div className="stack" style={{gap:16}}>
      <div className="card" style={{padding:14}}>
        <div className="row" style={{gap:10}}><Sparkles size={18} color="var(--accent)" /><span className="muted">Usando seu perfil, plano atual e histórico real para responder.</span></div>
      </div>

      <div className="chat-layout">
        <div className="chat-messages" ref={listRef}>
          {messages.length <= 1 && (
            <div style={{marginBottom:6}}>
              <div className="small" style={{marginBottom:10}}>Sugestões rápidas</div>
              <div className="suggestions">
                {SUGGESTIONS.map(s => <button key={s} className="suggestion" onClick={()=>send(s)}>{s}</button>)}
              </div>
            </div>
          )}

          {messages.map(m => (
            <div key={m.id} className={`bubble ${m.role === 'user' ? 'user' : 'assistant'}`}>
              {renderText(m.content)}
              <span className="bubble-time">{new Date(m.createdAt).toLocaleTimeString('pt-BR',{hour:'2-digit',minute:'2-digit'})}</span>
            </div>
          ))}

          {assistantBusy && (
            <div className="bubble assistant"><span className="muted">Analisando seus dados...</span></div>
          )}
        </div>

        <div className="stack" style={{gap:10}}>
          {pendingLabel && (
            <div className="card" style={{padding:14, borderColor:'rgba(229,9,20,.35)', background:'rgba(229,9,20,.06)'}}>
              <div className="row-between" style={{gap:12, alignItems:'center', flexWrap:'wrap'}}>
                <div className="row" style={{gap:10}}><Wand2 size={18} color="var(--accent)" /><span>{pendingLabel}</span></div>
                <button className="btn btn-primary btn-sm" onClick={()=>applyAction(pendingAction)}>Aplicar ajuste</button>
              </div>
            </div>
          )}
          <div className="chat-input">
            <textarea className="input" rows={2} placeholder="Pergunte sobre seu treino..." value={input} onChange={e=>setInput(e.target.value)} onKeyDown={e=>{ if(e.key==='Enter' && !e.shiftKey){ e.preventDefault(); send(); } }} />
            <button className="btn btn-primary" onClick={()=>send()} disabled={assistantBusy || !input.trim()} style={{opacity: (assistantBusy||!input.trim())?0.6:1}}><Send size={18}/></button>
          </div>
        </div>
      </div>
    </div>
  );
}

function renderText(text) {
  // simple markdown-ish: **bold** and new lines
  const parts = String(text||'').split(/(\*\*[^*]+\*\*)/g);
  return parts.map((part, i) => {
    if (part.startsWith('**') && part.endsWith('**')) return <strong key={i}>{part.slice(2,-2)}</strong>;
    return <span key={i}>{part}</span>;
  });
}
