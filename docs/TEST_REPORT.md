# Athletica AI — Relatório de Testes (atual)

## Ambiente
- SO: Windows (workspace local)
- Web: Node/Vite (build de produção)
- iOS: validação estática (sem Xcode/macOS)

## Web (`AthleticaAI-Web`) — Implementado e validado

### Build / smoke
- `npm run build` (Vite): **PASSOU** (build de produção concluído).
- `vite preview` + fetch HTTP local: **PASSOU** (servidor respondeu e HTML contém `Athletica AI`).
- Aviso não bloqueante: chunk JS grande por conta do Recharts.

### Funcionalidades verificadas por implementação + build
- Onboarding em 1 pergunta por tela com progresso, voltar e pular opcionais.
- Geração de plano local por perfil (objetivo, nível, frequência, duração, local, equipamentos, limitações).
- Persistência local (`localStorage`) com migração segura (schema v2) mantendo chave existente.
- Treino: registro de séries/reps/carga, check, descanso, substituir exercício, finalizar.
- **Carga salva por exercício**: ao concluir treino, peso/reps ficam salvos; no próximo treino do mesmo exercício os campos são pré-preenchidos para reutilização (edição manual livre). Sem aumento automático.
- Biblioteca com busca/filtro, detalhes, ícones de equipamento e histórico por exercício.
- Progresso/histórico/dashboard (componentes existentes mantidos).
- Assistente com fallback local e configuração opcional de API.

### Não testado manualmente (requer interação humana no navegador)
- Cliques completos ponta-a-ponta em todas as telas (UX walkthrough manual).
- Teste visual em múltiplas resoluções reais além do layout responsivo implementado.
- Teste de CORS real com provedor de IA externo.

## iOS (`AthleticaAI/`) — Status
- Código/projeto SwiftUI presentes e preservados.
- ExportOptions.plist presente.
- **Não compilado** neste ambiente (Windows sem Xcode).
- **IPA não gerado** (exige macOS + Xcode + signing Apple).

## Itens que exigem macOS/Xcode/dispositivo real
- Build/Archive/Export IPA
- Signing/provisioning
- Teste em iPhone real (teclado, safe area, ciclo de vida, SwiftData em dispositivo, Keychain, performance)

## Pendências recomendadas (próximo passo)
- Rodar walkthrough manual no navegador (onboarding -> treino -> salvar carga -> reabrir treino -> confirmar pré-preenchimento).
- No macOS: abrir no Xcode, compilar, corrigir quaisquer warnings de build e gerar archive/IPA com conta Apple.