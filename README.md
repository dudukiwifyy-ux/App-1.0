# Athletica AI

Projeto com duas versões independentes:

- `AthleticaAI/` — **app iOS nativo (SwiftUI)**, alvo principal para distribuição (IPA/TestFlight/App Store).
- `AthleticaAI-Web/` — **versão web para teste no Windows** (navegador), sem Mac/Xcode.

## Estado atual

- **iOS (SwiftUI):** projeto preservado e preparado para archive/export no macOS/Xcode. **Nenhum IPA foi gerado neste ambiente Windows** (Xcode/macOS são obrigatórios para compilar/assinar/exportar).
- **Web (Windows):** funcional para teste local, com onboarding simplificado (1 pergunta por tela), geração de treino, registro de sessão, histórico, progresso e persistência local.

## Comportamento de carga (importante)
O app salva o **peso e as repetições usados** em cada exercício ao finalizar o treino. Quando o mesmo exercício aparece novamente, os campos são **pré-preenchidos** com o último registro para reutilização (o usuário pode ajustar manualmente). Não há aumento automático de carga.

## Testar no Windows (web)
```bat
cd AthleticaAI-Web
INICIAR.bat
```
ou `npm install` + `npm run dev`.

## Gerar IPA (macOS/Xcode)
Consulte:
- `docs/IPA_RELEASE.md` (passos e comandos)
- `docs/TEST_REPORT.md` (o que foi validado)

Resumo:
```bash
cd AthleticaAI
xcodebuild -project AthleticaAI.xcodeproj -scheme AthleticaAI -configuration Release -archivePath build/AthleticaAI.xcarchive archive
xcodebuild -exportArchive -archivePath build/AthleticaAI.xcarchive -exportPath build/export -exportOptionsPlist ExportOptions.plist
```

## Documentação
- `AthleticaAI-Web/README.md` — execução da versão web
- `docs/IPA_RELEASE.md` — checklist de assinatura/exportação IPA
- `docs/TEST_REPORT.md` — relatório de validação
- `docs/AI_SETUP.md` — configuração de IA (se aplicável ao projeto iOS)