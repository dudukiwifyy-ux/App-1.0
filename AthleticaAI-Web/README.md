# Athletica AI — Versão Web (Teste no Windows)

Esta pasta contém uma **versão web independente** do Athletica AI para teste direto no **Windows**, sem Mac/Xcode/emulador.

> Importante: o projeto iOS original em SwiftUI foi preservado intacto em `../AthleticaAI`.

## O que esta versão reproduz

- Onboarding simplificado (1 pergunta por tela, com opção de pular itens opcionais)
- Dashboard limpo (saudação, treino do dia, botão de iniciar treino, progresso semanal, último treino)
- Semana de treinos (plano semanal gerado por perfil)
- Treino do dia (cronômetro, timer de descanso, registro de carga/reps, check de séries, adicionar série, substituir exercício, finalizar)
- **Carga salva por exercício**: ao concluir o treino, o app salva peso e reps usados; no próximo treino do mesmo exercício os campos já vêm preenchidos para reutilizar (edição manual livre). **Sem aumento automático de carga.**
- Biblioteca de exercícios (busca, filtro por músculo/equipamento, favoritos, detalhes, histórico por exercício, ícones de equipamento)
- Histórico de treinos e progresso (volume, evolução de carga, PRs, peso corporal)
- Assistente de treino (fallback local + integração opcional por API compatível com OpenAI Chat Completions)
- Configurações (IA, idioma/unidades, privacidade, apagar dados)
- Persistência local via `localStorage` (migração segura, mantém dados existentes)
- Modo preview mobile (tipo iPhone)

## Requisitos (Windows)
- Node.js LTS (18+)
- npm
- Navegador moderno (Chrome/Edge)

## Como executar

### Opção 1
Duplo clique em `INICIAR.bat`.

### Opção 2
```bash
npm install
npm run dev
```
Acesse: `http://localhost:5173`

> Se o PowerShell bloquear `npm.ps1`, use `npm.cmd install` / `npm.cmd run dev` ou execute pelo `INICIAR.bat`.

## Build de produção
```bash
npm run build
npm run preview
```

## Configuração da IA (opcional)
Em **Perfil > Configurações** informe URL base, modelo e chave da API (compatível com Chat Completions). O gerador de treinos e o assistente local funcionam sem chave. Chamadas diretas do navegador podem falhar por CORS; nesse caso o app usa fallback local.

## Persistência
Dados salvos no `localStorage` do navegador (perfil, plano, histórico, pesos, favoritos, chat, configurações). Para limpar: **Perfil > Configurações > Apagar meus dados**.

## Limitações
- Não gera `.ipa` nem executa SwiftUI nativamente (versão web de teste).
- Chave de IA fica no `localStorage` (no iOS nativo seria Keychain).
- Integrações Apple/sensores/notificações nativas não se aplicam ao navegador.