# Configuração da IA — Athletica AI

## Visão geral

O Athletica AI usa dois níveis de inteligência:

1. **Geração de treino (local, sem chave)**
   - O `WorkoutGenerator` cria o plano semanal e os treinos diários com base no perfil real do usuário.
   - Considera objetivo, nível, frequência, duração, equipamentos, limitações, prioridades musculares, idade e histórico.
   - Aplica princípios de ciência do exercício (volume, frequência, descanso, RIR, progressão gradual).

2. **Assistente conversacional (IA configurável)**
   - O `AIService` pode chamar uma API compatível com **OpenAI Chat Completions**.
   - Quando a API não está configurada (ou falha), o app usa um fallback local baseado nos dados reais do usuário (plano/histórico/perfil).
   - O assistente nunca inventa histórico de treino não registrado.

## Como configurar no app

No app: **Perfil > Configurações > IA do assistente**

Campos:
- **URL base da API**: ex. `https://api.openai.com/v1` (ou seu proxy)
- **Modelo**: ex. `gpt-4o-mini`
- **Chave da API**: token do provedor

A chave é salva no **Keychain** do iOS. A URL/modelo ficam salvos localmente nas preferências.

## Recomendação de segurança (produção)

**Não exponha chaves secretas no aplicativo em produção.**

Arquitetura recomendada:
1. O app chama um backend seu (HTTPS) autenticado.
2. O backend chama o provedor de IA com a chave secreta no servidor.
3. O backend aplica rate limit, validação e logs.

Você pode apontar a **URL base** do app para o seu proxy (compatível com Chat Completions) sem recompilar.

## Configuração padrão (opcional no build)

`Info.plist` contém chaves opcionais:
- `AI_BASE_URL` (string, pode ficar vazia)
- `AI_MODEL` (string)

Esses valores são apenas defaults; o usuário pode sobrescrever nas Configurações.

## Tratamento de erros

- Timeout/erro de rede: o assistente faz fallback local e informa o motivo.
- 429 (rate limit): mensagem amigável.
- Resposta inválida: fallback local.

## Privacidade

- Apenas os dados necessários são enviados no prompt (perfil, resumo do plano e histórico recente).
- Não enviar dados sensíveis desnecessários.
- O usuário pode apagar todos os dados locais em Perfil > Apagar meus dados.
