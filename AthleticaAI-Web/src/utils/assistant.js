import { EXERCISES, byId, MUSCLE_LABELS, GOAL_LABELS } from '../data/catalog.js';
import { formatDate, todayWeekday, weekdayOrder } from './format.js';

export async function askAssistant({ text, profile, plan, sessions, settings }) {
  const action = detectAction(text);
  if (settings?.aiBaseUrl && settings?.aiApiKey) {
    try {
      const message = await remoteReply({ text, profile, plan, sessions, settings });
      return { message, action, source: 'remote' };
    } catch (err) {
      const local = localReply({ text, profile, plan, sessions });
      return { message: `${local.message}\n\n_(Não foi possível conectar ao serviço de IA no momento: ${err.message}. Resposta gerada localmente com base nos seus dados.)_`, action: local.action, source: 'fallback' };
    }
  }
  return { ...localReply({ text, profile, plan, sessions }), source: 'local' };
}

async function remoteReply({ text, profile, plan, sessions, settings }) {
  const base = String(settings.aiBaseUrl || '').trim().replace(/\/$/, '');
  const url = base.endsWith('/chat/completions') ? base : `${base}/chat/completions`;
  const system = systemPrompt(profile, plan, sessions);
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${settings.aiApiKey}` },
    body: JSON.stringify({ model: settings.aiModel || 'gpt-4o-mini', temperature: 0.7, messages: [{ role:'system', content: system }, { role:'user', content: text }] })
  });
  if (res.status === 429) throw new Error('Limite de uso atingido (429). Tente novamente em instantes.');
  if (!res.ok) {
    const body = await res.text().catch(()=> '');
    throw new Error(`Erro ${res.status}: ${body.slice(0, 180) || 'falha na requisição'}`);
  }
  const json = await res.json();
  const content = json?.choices?.[0]?.message?.content?.trim();
  if (!content) throw new Error('Resposta vazia do serviço de IA.');
  return content;
}

function systemPrompt(profile, plan, sessions){
  const lines = [];
  lines.push('Você é o assistente de treino do aplicativo Athletica AI. Responda SEMPRE em português do Brasil, com linguagem natural, clara e segura.');
  lines.push('Use apenas os dados fornecidos. Nunca invente histórico de treino, medidas ou dores que o usuário não informou.');
  lines.push('Não faça diagnóstico médico. Se houver dor, lesão ou condição médica, oriente buscar um profissional de saúde/educação física.');
  lines.push('Dê recomendações práticas de musculação e condicionamento físico, com base em princípios de ciência do exercício.');
  if (profile) {
    lines.push(`Perfil: nome=${profile.name}, idade=${profile.age}, altura=${profile.heightCm}cm, peso=${profile.weightKg}kg, objetivo=${GOAL_LABELS[profile.goal]||profile.goal}, nível=${profile.experience}, dias/semana=${profile.trainingDaysPerWeek}, duração=${profile.sessionDurationMin}min, local=${profile.location}, equipamentos=${(profile.equipment||[]).join(', ')}, limitações=${profile.limitations||'nenhuma'}, prioridades=${(profile.priorityMuscles||[]).map(m=>MUSCLE_LABELS[m]||m).join(', ')||'nenhuma'}.`);
    if (Number(profile.age) < 18) lines.push('O usuário é menor de idade: evite prescrição agressiva, priorize segurança e supervisão qualificada.');
  }
  if (plan) {
    const daySummary = (plan.days||[]).map(d => d.isRest ? `${d.shortName}: descanso` : `${d.shortName}: ${d.title} (${(d.exercises||[]).length} exercícios)`).join('; ');
    lines.push(`Plano atual: divisão ${plan.splitName}. Semana: ${daySummary}.`);
  }
  if (!sessions?.length) lines.push('Histórico: nenhum treino concluído ainda.');
  else {
    const last = [...sessions].sort((a,b)=>new Date(b.date)-new Date(a.date)).slice(0,5);
    lines.push('Histórico recente: ' + last.map(s=>`${formatDate(s.date)}: ${s.title}, volume ${Math.round(s.totalVolumeKg||0)}kg, ${s.totalSets||0} séries`).join(' | '));
  }
  return lines.join('\n');
}

export function localReply({ text, profile, plan, sessions }){
  const t = norm(text);
  if (hasAny(t, ['dor','lesao','machuc','inflam','medico'])) {
    return { message: 'Senti muito que você esteja desconfortável. Eu não posso diagnosticar lesões ou condições médicas. Se a dor persistir, piorar ou limitar seus movimentos, procure um médico ou fisioterapeuta. Enquanto isso, evite exercícios que causem dor, reduza carga/volume e priorize movimentos confortáveis. Se quiser, me diga qual movimento incomoda e eu ajusto seu treino para evitar sobrecarga nessa região.', action:{type:'none'} };
  }
  if (hasAny(t, ['falta','perdi','faltei','nao treinei','pulei'])) {
    return { message: missedWorkoutAdvice(profile, plan, sessions), action:{type:'missedWorkout'} };
  }
  if (hasAny(t, ['trocar','substituir','substitua','troque'])) {
    const ex = findExerciseMention(text);
    if (ex) {
      const alts = (ex.alternatives||[]).map(id=>byId(id)?.name).filter(Boolean);
      return { message: `Posso substituir **${ex.name}**. Alternativas compatíveis no seu catálogo: ${alts.length?alts.join(', '):'não encontrei uma alternativa cadastrada'}. Você pode substituir direto na tela do treino (botão "Substituir") ou pedir para eu gerar um novo plano.`, action:{type:'replaceExercise', exerciseName: ex.name} };
    }
    return { message:'Claro — qual exercício você quer substituir e por qual outro? Se preferir, me diga o grupo muscular e eu sugiro opções.', action:{type:'none'} };
  }
  if (hasAny(t, ['priorizar','foco em','mais peito','mais ombro','mais costas','mais perna','mais gluteo','mais braco','mais biceps','mais triceps','mais panturrilha','mais abdomen'])) {
    const muscle = detectMuscle(t);
    if (muscle) return { message:`Entendido. Vou priorizar **${MUSCLE_LABELS[muscle]}** no seu próximo plano, aumentando levemente o volume semanal e mantendo recuperação adequada. Toque em "Aplicar ajuste" para regenerar seu plano com esse foco.`, action:{type:'prioritizeMuscle', muscle} };
    return { message:'Qual grupo muscular você quer priorizar? (peito, costas, ombros, bíceps, tríceps, quadríceps, posteriores, glúteos, panturrilhas ou abdômen)', action:{type:'none'} };
  }
  if (hasAny(t, ['reorganizar','semana','agenda','dias de treino','mudar dias'])) {
    return { message:'Posso reorganizar sua semana respeitando seus dias disponíveis e recuperação. A melhor estratégia é manter pelo menos 1 dia de descanso entre sessões muito exigentes para o mesmo grupo muscular. Confirme sua frequência em Perfil > Editar perfil e toque em "Aplicar ajuste" para eu regenerar a semana.', action:{type:'reorganizeWeek'} };
  }
  if (hasAny(t, ['plato','estagnei','nao evolui','parou de evoluir'])) {
    return { message: plateauAdvice(profile, sessions), action:{type:'none'} };
  }
  if (hasAny(t, ['peito','peitoral']) && hasAny(t, ['melhor','eficiente','eficaz','forte','crescer'])) {
    return { message: chestAdvice(profile, sessions), action:{type:'none'} };
  }
  if (hasAny(t, ['frequencia','quantas vezes','vezes por semana'])) {
    return { message: frequencyAdvice(profile, plan), action:{type:'none'} };
  }
  if (hasAny(t, ['gerar novo plano','novo plano','montar treino','criar treino','refazer plano','gerar plano'])) {
    return { message:'Posso gerar um novo plano personalizado com base no seu perfil atual. Vou considerar seu objetivo, nível, equipamentos e dias disponíveis. Toque em "Aplicar ajuste" para criar o novo plano agora.', action:{type:'regeneratePlan'} };
  }
  if (hasAny(t, ['progresso','evolucao','como estou'])) {
    return { message: progressSummary(sessions), action:{type:'none'} };
  }
  return { message: defaultAdvice(profile, plan, sessions), action:{type:'none'} };
}

function missedWorkoutAdvice(profile, plan, sessions){
  const last = [...(sessions||[])].sort((a,b)=>new Date(b.date)-new Date(a.date))[0];
  let msg = 'Sem problema — consistência ao longo das semanas importa mais do que um dia isolado. ';
  const next = nextTrainingDay(plan);
  if (next) msg += `O melhor caminho é retomar no próximo treino planejado (**${next.title}**, ${next.shortName}) sem tentar compensar dobrando volume no mesmo dia. `;
  else msg += 'Retome no próximo dia de treino sem compensar com volume excessivo. ';
  if (last) msg += `Seu último treino registrado foi em ${formatDate(last.date)} (${last.title}). `;
  msg += 'Se você perdeu por cansaço, priorize sono e recuperação; se foi por falta de tempo, faça uma versão reduzida (2-3 exercícios compostos) mantendo a qualidade técnica.';
  return msg;
}
function plateauAdvice(profile, sessions){
  const recent = [...(sessions||[])].sort((a,b)=>new Date(b.date)-new Date(a.date)).slice(0,8);
  let base = 'Platôs são normais. Para sair deles, vale revisar quatro pontos: 1) progressão de carga/reps (sobrecarga progressiva), 2) volume semanal suficiente, 3) qualidade do sono e recuperação, 4) execução técnica. ';
  if (recent.length >= 4) {
    const avg = Math.round(recent.reduce((s,r)=>s+Number(r.totalVolumeKg||0),0)/recent.length);
    base += `Nos seus últimos ${recent.length} treinos registrados, o volume médio foi de ${avg} kg por sessão. `;
  } else {
    base += 'Ainda há poucos treinos registrados para comparar tendência de carga; continue registrando peso e repetições para eu avaliar melhor. ';
  }
  base += 'Sugestão prática: mantenha o mesmo exercício por 4-6 semanas. O app salva a carga/reps que você usou; na próxima vez, ela já aparece preenchida para você reutilizar e ajustar manualmente quando se sentir confortável (por exemplo, +1-2 reps ou um pequeno aumento de carga) mantendo 1-2 RIR. Se o cansaço estiver alto, uma semana de deload (reduzir volume em ~40%) pode ajudar.';
  return base;
}
function chestAdvice(profile, sessions){
  let msg = 'Para deixar o treino de peito mais eficiente: priorize um composto pesado (supino reto ou inclinado) no início, trabalhe na faixa de 6-12 reps com 1-2 RIR, e complemente com um exercício de alongamento (crucifixo/crossover). Mantenha as escápulas retraídas, controle a descida e evite quicar a barra. ';
  if (profile?.priorityMuscles?.includes('chest')) msg += 'Seu perfil já está com prioridade em peito — isso aumenta o volume semanal desse grupo. ';
  else msg += 'Se peito for prioridade, posso ajustar seu plano para dar mais volume semanal a ele. ';
  const chestSessions = (sessions||[]).filter(s => (s.entries||[]).some(e => e.muscleGroup === 'Peito' || e.muscleKey === 'chest'));
  msg += chestSessions.length ? 'Já existem treinos de peito no seu histórico — continue registrando cargas para eu ajustar a progressão.' : 'Ainda não vejo treinos de peito registrados no seu histórico; quando registrar, consigo sugerir progressões de carga.';
  return msg;
}
function frequencyAdvice(profile, plan){
  if (!profile) return 'Complete seu perfil para eu avaliar a frequência ideal para cada grupo muscular.';
  const days = Number(profile.trainingDaysPerWeek||3);
  const perMuscle = days <= 3 ? '2 vezes' : '2 vezes (ou mais para grupos prioritários)';
  let msg = `Com ${days} dia(s) por semana, o ideal é treinar cada grupo muscular cerca de ${perMuscle} por semana, distribuindo o volume em sessões com boa recuperação. `;
  if (plan) msg += `Seu plano atual usa divisão ${plan.splitName}, o que ajuda a distribuir o estímulo semanal. `;
  msg += 'O mais importante é manter consistência e recuperar bem entre sessões que exigem o mesmo grupo muscular.';
  return msg;
}
function progressSummary(sessions){
  const list = sessions||[];
  if (!list.length) return 'Ainda não há treinos concluídos no seu histórico. Quando você registrar seus treinos, vou conseguir analisar volume, consistência e evolução de carga.';
  const sorted = [...list].sort((a,b)=>new Date(b.date)-new Date(a.date));
  const last7 = sorted.filter(s => (Date.now() - new Date(s.date).getTime()) <= 7*24*3600*1000);
  const volume7 = Math.round(last7.reduce((s,r)=>s+Number(r.totalVolumeKg||0),0));
  return `Resumo real do seu histórico: ${sorted.length} treino(s) concluído(s) no total. Nos últimos 7 dias: ${last7.length} treino(s) e volume total de ${volume7} kg. Seu último treino foi ${sorted[0].title} em ${formatDate(sorted[0].date)}. Continue registrando cargas e repetições para uma análise de progressão mais detalhada.`;
}
function defaultAdvice(profile, plan, sessions){
  let msg = 'Entendi sua pergunta. ';
  if (profile) msg += `Considerando seu objetivo (${GOAL_LABELS[profile.goal]||profile.goal}) e nível (${profile.experience}), a prioridade é manter consistência, técnica boa e progressão gradual. `;
  if (plan) {
    const today = (plan.days||[]).find(d => d.weekdayIndex === todayWeekday());
    if (today && !today.isRest) msg += `Seu treino de hoje é **${today.title}** (${today.focus}), com ${(today.exercises||[]).length} exercícios e duração estimada de ${today.estimatedMinutes} min. `;
  }
  if (!sessions?.length) msg += 'Ainda não tenho histórico de treinos concluídos para comparar evolução — registre seus treinos para eu personalizar mais.';
  else msg += `Já tenho ${sessions.length} treino(s) no seu histórico e posso usar isso para ajustar recomendações.`;
  msg += '\n\nSe quiser, peça algo específico como: "reorganize minha semana", "troque o agachamento", "priorize ombros" ou "monte um novo plano".';
  return msg;
}

function nextTrainingDay(plan){
  if (!plan?.days) return null;
  const wd = todayWeekday();
  const ordered = [...plan.days].sort((a,b)=>weekdayOrder(a.weekdayIndex)-weekdayOrder(b.weekdayIndex));
  return ordered.find(d=>!d.isRest && weekdayOrder(d.weekdayIndex) >= weekdayOrder(wd)) || ordered.find(d=>!d.isRest) || null;
}

export function detectAction(text){
  const t = norm(text);
  if (hasAny(t, ['gerar novo plano','novo plano','refazer plano','montar outro treino','gerar plano','criar treino'])) return {type:'regeneratePlan'};
  if (hasAny(t, ['reorganizar','mudar semana'])) return {type:'reorganizeWeek'};
  if (hasAny(t, ['perdi o treino','faltei','nao treinei'])) return {type:'missedWorkout'};
  const m = detectMuscle(t);
  if (m && hasAny(t, ['priorizar','foco em','mais '])) return {type:'prioritizeMuscle', muscle:m};
  return {type:'none'};
}

function findExerciseMention(text){
  const t = norm(text);
  return EXERCISES.find(ex => t.includes(norm(ex.name)) || t.includes(norm(ex.id.replace(/_/g,' '))));
}
function detectMuscle(t){
  const map = [
    ['chest',['peito','peitoral']], ['back',['costas','dorsal']], ['shoulders',['ombro','deltoide']],
    ['biceps',['biceps']], ['triceps',['triceps']], ['quadriceps',['quadriceps','coxa','perna']],
    ['hamstrings',['posterior','posteriores']], ['glutes',['gluteo','gluteos']], ['calves',['panturrilha','panturrilhas']],
    ['abs',['abdomen','abdominal','core']], ['forearms',['antebraco']]
  ];
  for (const [m, keys] of map){ if (keys.some(k=>t.includes(k))) return m; }
  return null;
}
function norm(s){ return String(s||'').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,''); }
function hasAny(t, keys){ return keys.some(k => t.includes(norm(k))); }

export function actionLabel(action){
  switch(action?.type){
    case 'regeneratePlan': return 'Posso gerar um novo plano personalizado agora.';
    case 'replaceExercise': return `Posso atualizar seu plano para facilitar a substituição de ${action.exerciseName||'exercício'}.`;
    case 'prioritizeMuscle': return `Aplicar prioridade para ${MUSCLE_LABELS[action.muscle]||'grupo muscular'} e regenerar o plano.`;
    case 'missedWorkout': return 'Reorganizar a semana após a falta no treino.';
    case 'reorganizeWeek': return 'Reorganizar sua semana de treinos.';
    default: return null;
  }
}
