# Athletica AI — Preparação para IPA (iOS)

## Status do ambiente atual (Windows)
- **IPA gerado:** NÃO (não é possível gerar/assinar IPA no Windows).
- **Compilação Xcode/Archive:** NÃO executada neste ambiente (requer macOS + Xcode).
- **Validação possível aqui:** revisão estática do projeto, estrutura, arquivos, plist, ícones e configuração de exportação.

## Projeto iOS (alvo principal)
- Projeto: `AthleticaAI/AthleticaAI.xcodeproj`
- Scheme: `AthleticaAI`
- Bundle ID (projeto): `com.athletica.ai`
- Deployment target: iOS 17.0
- Interface: iPhone, portrait
- Persistência local: SwiftData
- Segredo de IA: Keychain (não hardcoded)

## Checklist antes de gerar IPA (macOS/Xcode)
1. Abrir `AthleticaAI/AthleticaAI.xcodeproj` no Xcode 15.3+.
2. Em **Signing & Capabilities**:
   - selecionar o **Team** Apple válido
   - confirmar Bundle ID único (`com.athletica.ai` ou o da sua conta)
   - habilitar signing automático (ou configurar perfil manual)
3. Confirmar destino: **Any iOS Device (arm64)**.
4. Revisar `Info.plist` e ícone (`Assets.xcassets/AppIcon.appiconset`).
5. Rodar build em simulador e em dispositivo físico.
6. Executar **Product > Archive**.
7. Distribuir (Development / Ad Hoc / TestFlight / App Store) e exportar IPA.

## Comandos (macOS)
```bash
cd AthleticaAI

# Build (simulador)
xcodebuild -project AthleticaAI.xcodeproj -scheme AthleticaAI -destination 'generic/platform=iOS Simulator' build

# Archive
xcodebuild -project AthleticaAI.xcodeproj \
  -scheme AthleticaAI \
  -configuration Release \
  -archivePath build/AthleticaAI.xcarchive \
  archive

# Export IPA (ajuste team/signing conforme sua conta)
xcodebuild -exportArchive \
  -archivePath build/AthleticaAI.xcarchive \
  -exportPath build/export \
  -exportOptionsPlist ExportOptions.plist
```

## ExportOptions
- Arquivo: `AthleticaAI/ExportOptions.plist`
- Atual: `method=development`, `signingStyle=automatic` (bom para teste interno; para Ad Hoc/App Store ajustar `method` e provisioning conforme conta).

## GitHub Actions (build/IPA a partir do Windows)

Workflow: `.github/workflows/ios-ipa.yml`

O workflow roda em `macos-15`, faz o archive para device (sem assinatura).
Com os secrets configurados, exporta um IPA assinado; sem eles, gera `AthleticaAI-unsigned.ipa`.

### Secrets necessários (para IPA assinado)
- `APPLE_CERTIFICATE_BASE64` (certificado .p12 em base64)
- `APPLE_CERTIFICATE_PASSWORD`
- `APPLE_PROVISIONING_PROFILE_BASE64` (perfil .mobileprovision em base64)
- `APPLE_PROVISIONING_PROFILE_NAME` (nome exato do provisioning profile)
- `APPLE_TEAM_ID` (Team ID Apple)
- `KEYCHAIN_PASSWORD` (opcional)

### Como baixar no Windows
1. Suba o projeto para o GitHub.
2. Vá em **Actions** > **iOS Build/IPA (AthleticaAI)** > **Run workflow**.
3. Aguarde terminar.
4. Baixe o artifact `athleticaai-ios-build` (logs e IPA em `build/export`).

> O IPA não assinado precisa ser assinado (ex.: Sideloadly ou AltStore) antes de instalar no iPhone.

## O que ainda exige macOS/Xcode real
- Compilar/depurar com Xcode localmente
- Resolver signing/provisioning da conta Apple
- Gerar `.xcarchive` assinado e exportar `.ipa` instalável
- Testar em iPhone físico

## Observação importante
A versão web (`AthleticaAI-Web/`) é para **teste no Windows** e **não substitui** o app iOS nativo nem um IPA.