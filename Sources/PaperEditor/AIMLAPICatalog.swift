import Foundation

/// AI/ML API, at aimlapi.com: one key for models from many makers over OpenAI's Chat
/// Completions. Its catalog lists more than a thousand models, most of them for images,
/// video or speech, so the menu offers a few chat models that call tools, see pictures and
/// stream, read from its live `models` answer (`type` `openai/chat-completions`) in December
/// 2026. Any other id it serves can be named on the command line as `aimlapi:<id>`.
enum AIMLAPICatalog {
    /// Where its API is. The key goes here and nowhere else.
    static let url = URL(string: "https://api.aimlapi.com/v1")!

    /// The models the menu offers, first the one a chat starts on when it is chosen.
    static let models: [CatalogModel] = [
        CatalogModel(id: "anthropic/claude-sonnet-5-5", name: "Claude Sonnet 5.5", maker: "Anthropic", contextLength: 1_000_000, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "openai/gpt-6.3-astra", name: "GPT-6.3 Astra", maker: "OpenAI", contextLength: 1_050_000, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "google/gemini-4-argon", name: "Gemini 4 Argon", maker: "Google", contextLength: 1_048_576, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "google/gemini-3.8-flash", name: "Gemini 3.8 Flash", maker: "Google", contextLength: 1_048_576, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "moonshot/kimi-k3", name: "Kimi K3", maker: "Moonshot", contextLength: 1_048_576, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "zhipu/glm-5.4", name: "GLM 5.4", maker: "Zhipu", contextLength: 1_000_000, tools: true, vision: true, reasoning: true),
        CatalogModel(id: "deepseek/deepseek-v4.1-flash", name: "DeepSeek V4.1 Flash", maker: "DeepSeek", contextLength: 1_048_576, tools: true, vision: true, reasoning: true),
    ]

    static func model(_ id: String) -> CatalogModel? {
        models.first { $0.id == id }
    }
}
