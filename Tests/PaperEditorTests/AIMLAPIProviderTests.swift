import Foundation
import Testing
@testable import PaperEditor

/// AI/ML API as a provider: one key at aimlapi.com, spoken to over Chat Completions, with a
/// built-in menu of chat models, and nothing changed for a person who never adds its key.
@MainActor @Suite struct AIMLAPIProviderTests {
    private typealias Model = AssistantSession.Model

    private func defaults(_ test: String = #function) throws -> UserDefaults {
        let name = "AIMLAPIProviderTests.\(test).\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func itsNamesItsKeyAndWhereItIs() {
        let provider = AssistantProvider.aimlAPI
        #expect(provider.name == "AI/ML API")
        #expect(provider.keyAccount == AIKeys.aimlAPI)
        #expect(AIKeys.accounts.contains(AIKeys.aimlAPI))
        #expect(!provider.hasAccountSignIn && provider.accountName == nil)
        #expect(provider.consoleURL?.absoluteString == "https://aimlapi.com/app/keys")
        #expect(provider.dialect == .completions)
        #expect(provider.baseURL()?.absoluteString == "https://api.aimlapi.com/v1")
        #expect(!AssistantSettings.supportsFast(provider))
    }

    @Test func itsModelsAreNamedStoredAndOffered() throws {
        let defaults = try defaults()
        let model = try #require(Model(named: "aimlapi:zhipu/glm-5.4"))
        #expect(model == Model(.aimlAPI, "zhipu/glm-5.4"))
        #expect(Model(stored: model.id) == model)
        #expect(model.title == "GLM 5.4")
        // An id typed on the command line, not in the menu, is shown without its maker.
        #expect(Model(.aimlAPI, "x-ai/grok-4-7").title == "grok-4-7")

        let offered = Model.models(for: .aimlAPI, defaults: defaults)
        #expect(offered.map(\.rawValue) == AIMLAPICatalog.models.map(\.id))
        #expect(offered.first == Model(.aimlAPI, "anthropic/claude-sonnet-5-5"))
        // Every model in the menu can build: it calls tools and is shown pictures.
        #expect(AIMLAPICatalog.models.allSatisfy { $0.tools == true && $0.vision == true })
        #expect(AssistantContextWindow.limit(for: Model(.aimlAPI, "zhipu/glm-5.4")) == 1_000_000)

        // A model since dropped from the menu gives way to the first it offers.
        #expect(AssistantSettings.offered(Model(.aimlAPI, "gone/model"), defaults) == offered.first)
    }

    @Test func itsKeyGoesToItsOwnAddressOnly() async throws {
        let defaults = try defaults()
        let keys = AIKeys(vault: MemoryVault(), defaults: defaults)
        let glm = Model(.aimlAPI, "zhipu/glm-5.4")

        // Without a key it says where to add one.
        let keyless = try #require(AssistantProvider.transport(for: glm, keys: keys, defaults: defaults) as? ChatTransport)
        await #expect(throws: AssistantSetupError.self) { try await keyless.start { _ in } }

        try keys.set("aiml-key", account: AIKeys.aimlAPI)
        let line = try #require(AssistantProvider.transport(for: glm, keys: keys, defaults: defaults) as? ChatTransport)
        try await line.start { _ in }
        #expect(line.config.key == "aiml-key" && line.config.dialect == .completions)
        #expect(line.config.sendsPictures && line.config.sendsTools && !line.config.sendsFast)

        let request = ChatRequest.build(line.config, effort: "high", system: "s", messages: [])
        #expect(request.url?.scheme == "https")
        #expect(request.url?.host == "api.aimlapi.com")
        #expect(request.url?.absoluteString == "https://api.aimlapi.com/v1/chat/completions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer aiml-key")
        let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
        #expect(body["model"] as? String == "zhipu/glm-5.4")
        #expect(body["tools"] != nil)

        // Its key is never sent to another provider, nor theirs to it.
        let openRouter = try #require(AssistantProvider.transport(for: Model(.openRouter, "z-ai/glm-5.4"), keys: keys, defaults: defaults) as? ChatTransport)
        #expect(openRouter.config.key == nil)
        #expect(openRouter.config.base.host != "api.aimlapi.com")
        try keys.set("or-key", account: AIKeys.openRouter)
        let again = try #require(AssistantProvider.transport(for: glm, keys: keys, defaults: defaults) as? ChatTransport)
        #expect(again.config.key == "aiml-key")
    }

    @Test func nothingChangesForSomeoneWithoutItsKey() throws {
        let defaults = try defaults()
        // Gemini set up, no AI/ML API key: Welcome and the menu are as they were.
        let gemini = WelcomeAIStatus.resolve(
            hasKey: { $0 == AssistantProvider.gemini.keyAccount }, usesAccount: { _ in false }, accountReady: [],
            localModels: [], rememberedModel: Model(.gemini, "gemini-4-argon"), defaults: defaults
        )
        #expect(gemini.readyProviders == [.gemini])
        #expect(gemini.preferredModel == Model(.gemini, "gemini-4-argon"))
        #expect(AssistantComposer.needsKey(.aimlAPI, usesAccount: false, hasKey: false))
        #expect(AssistantSettings.model(defaults) == .opus)

        // With its key it is ready, after those already set up, and the remembered model stays.
        let both = WelcomeAIStatus.resolve(
            hasKey: { $0 == AssistantProvider.gemini.keyAccount || $0 == AIKeys.aimlAPI }, usesAccount: { _ in false },
            accountReady: [], localModels: [], rememberedModel: Model(.gemini, "gemini-4-argon"), defaults: defaults
        )
        #expect(both.readyProviders == [.gemini, .aimlAPI])
        #expect(both.preferredModel == Model(.gemini, "gemini-4-argon"))
        #expect(both.models(for: .aimlAPI).map(\.rawValue) == AIMLAPICatalog.models.map(\.id))

        // Only its key: a chat starts on the first model it offers.
        let alone = WelcomeAIStatus.resolve(
            hasKey: { $0 == AIKeys.aimlAPI }, usesAccount: { _ in false }, accountReady: [],
            localModels: [], rememberedModel: .opus, defaults: defaults
        )
        #expect(alone.readyProviders == [.aimlAPI])
        #expect(alone.preferredModel == Model(.aimlAPI, "anthropic/claude-sonnet-5-5"))
        #expect(!AssistantComposer.needsKey(.aimlAPI, usesAccount: false, hasKey: true))
    }
}
