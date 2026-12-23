import SwiftUI

struct SettingsView: View {
    @Bindable var profile: UserProfile
    @State private var baseURL: String = AIServiceConfig.baseURL
    @State private var model: String = AIServiceConfig.model
    @State private var apiKey: String = AIServiceConfig.apiKey
    @State private var showKey = false
    @State private var saved = false

    var body: some View {
        Form {
            Section("IA do assistente") {
                TextField("URL base da API (ex.: https://api.openai.com/v1)", text: $baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                TextField("Modelo (ex.: gpt-4o-mini)", text: $model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                HStack {
                    if showKey {
                        TextField("Chave da API", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("Chave da API", text: $apiKey)
                    }
                    Button { showKey.toggle() } label: {
                        Image(systemName: showKey ? "eye.slash" : "eye").foregroundColor(.appTextSecondary)
                    }
                }
                Button("Salvar configuração de IA") { saveAI() }
                    .foregroundColor(.appAccent)
                if saved {
                    Text("Configuração salva com segurança neste dispositivo.")
                        .font(.caption).foregroundColor(.green)
                }
            }

            Section("Como funciona") {
                Text("A geração de treinos funciona localmente no app com base no seu perfil e em princípios de ciência do exercício. O assistente usa um serviço de IA configurável para respostas mais ricas quando você informa uma API compatível.")
                    .font(.footnote).foregroundColor(.secondary)
                Text("Recomendação de segurança: em produção, use um backend/proxy para proteger sua chave de API. Não embuta chaves secretas no aplicativo.")
                    .font(.footnote).foregroundColor(.secondary)
            }

            Section("Idioma e unidades") {
                LabeledContent("Idioma", value: "Português (Brasil)")
                LabeledContent("Unidades", value: "kg, cm, min")
                LabeledContent("Formato de data", value: "DD/MM/AAAA")
                LabeledContent("Relógio", value: "24 horas")
            }

            Section("Privacidade e segurança") {
                Text("Seus dados são armazenados localmente no dispositivo. A chave de API, quando informada, é salva no Keychain do iOS. Você pode apagar todos os seus dados na tela de Perfil.")
                    .font(.footnote).foregroundColor(.secondary)
                Text("Para menores de idade, o app recomenda supervisão profissional e evita prescrições agressivas. O app não faz diagnóstico médico.")
                    .font(.footnote).foregroundColor(.secondary)
            }

            Section("Sobre") {
                LabeledContent("Aplicativo", value: "Athletica AI")
                LabeledContent("Versão", value: "1.0.0")
                LabeledContent("Plataforma", value: "iOS (iPhone)")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBackground)
        .navigationTitle("Configurações")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func saveAI() {
        AIServiceConfig.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        AIServiceConfig.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
        AIServiceConfig.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        saved = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saved = false }
    }
}
