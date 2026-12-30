import Foundation

/// One block of a message, kept as the exact JSON of the Claude API.
/// Blocks this app does not know, such as thinking, survive storage and go back unchanged.
nonisolated public struct LLMBlock: Hashable, Sendable {
    public let json: JSONValue

    public init(json: JSONValue) {
        self.json = json
    }

    public static func text(_ text: String) -> LLMBlock {
        LLMBlock(json: ["type": "text", "text": .string(text)])
    }

    public static func image(_ data: Data, mediaType: String) -> LLMBlock {
        LLMBlock(json: ["type": "image", "source": source(data, mediaType)])
    }

    public static func pdf(_ data: Data) -> LLMBlock {
        LLMBlock(json: ["type": "document", "source": source(data, "application/pdf")])
    }

    public static func toolResult(for callID: String, content: [LLMBlock], isError: Bool = false) -> LLMBlock {
        LLMBlock(json: ["type": "tool_result", "tool_use_id": .string(callID),
                        "content": .array(content.map(\.json)), "is_error": .bool(isError)])
    }

    /// The text of a text block. Nil for every other block.
    public var text: String? {
        json["type"]?.string == "text" ? json["text"]?.string : nil
    }

    public var toolCall: LLMToolCall? {
        guard json["type"]?.string == "tool_use", let id = json["id"]?.string, let name = json["name"]?.string,
              let input = json["input"] else { return nil }
        return LLMToolCall(id: id, name: name, input: input)
    }

    private static func source(_ data: Data, _ mediaType: String) -> JSONValue {
        ["type": "base64", "media_type": .string(mediaType), "data": .string(data.base64EncodedString())]
    }
}

nonisolated extension LLMBlock: Codable {
    public init(from decoder: any Decoder) throws {
        json = try JSONValue(from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try json.encode(to: encoder)
    }
}

nonisolated public struct LLMToolCall: Hashable, Sendable {
    public let id: String
    public let name: String
    public let input: JSONValue

    public init(id: String, name: String, input: JSONValue) {
        self.id = id
        self.name = name
        self.input = input
    }
}

nonisolated public struct LLMMessage: Hashable, Codable, Sendable {
    public enum Role: String, Codable, Sendable {
        case user, assistant
    }

    public let role: Role
    public let content: [LLMBlock]

    public init(role: Role, content: [LLMBlock]) {
        self.role = role
        self.content = content
    }
}

nonisolated public struct LLMTool: Hashable, Sendable {
    public var name: String
    public var description: String
    /// A JSON Schema. The client sends it as a strict tool.
    public var inputSchema: JSONValue

    public init(name: String, description: String, inputSchema: JSONValue) {
        self.name = name
        self.description = description
        self.inputSchema = inputSchema
    }
}

nonisolated public struct LLMRequest: Sendable {
    public enum Effort: String, Codable, CaseIterable, Sendable {
        case low, medium, high, xhigh, max
    }

    /// A part of the system prompt.
    public struct SystemPart: Hashable, Sendable {
        public var text: String
        /// Ends the cached prefix after this part.
        public var endsCachedPrefix: Bool

        public init(_ text: String, endsCachedPrefix: Bool = false) {
            self.text = text
            self.endsCachedPrefix = endsCachedPrefix
        }
    }

    public var model: String
    public var maxTokens: Int
    public var effort: Effort
    public var system: [SystemPart]
    /// Keep the order fixed. A different order misses the prompt cache.
    public var tools: [LLMTool]
    public var messages: [LLMMessage]
    /// A JSON Schema for the answer. Nil for free text.
    public var outputSchema: JSONValue?

    public init(model: String, maxTokens: Int, effort: Effort = .medium, system: [SystemPart] = [],
                tools: [LLMTool] = [], messages: [LLMMessage], outputSchema: JSONValue? = nil) {
        self.model = model
        self.maxTokens = maxTokens
        self.effort = effort
        self.system = system
        self.tools = tools
        self.messages = messages
        self.outputSchema = outputSchema
    }
}

/// Why the model stopped. An unknown reason from the API keeps its name.
nonisolated public struct LLMStopReason: RawRepresentable, Hashable, Codable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let endTurn = Self(rawValue: "end_turn")
    public static let toolUse = Self(rawValue: "tool_use")
    public static let maxTokens = Self(rawValue: "max_tokens")
    public static let refusal = Self(rawValue: "refusal")
    public static let schemaEnforcementFailed = Self(rawValue: "schema_enforcement_failed")
}

nonisolated public struct LLMUsage: Hashable, Codable, Sendable {
    /// Input that was neither read from nor written to the cache.
    public var inputTokens: Int
    public var cacheWriteTokens: Int
    public var cacheReadTokens: Int
    public var outputTokens: Int

    public init(inputTokens: Int = 0, cacheWriteTokens: Int = 0, cacheReadTokens: Int = 0, outputTokens: Int = 0) {
        self.inputTokens = inputTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.cacheReadTokens = cacheReadTokens
        self.outputTokens = outputTokens
    }
}

/// Read `stopReason` before the content: only `endTurn` and `toolUse` carry a complete answer.
nonisolated public struct LLMResponse: Hashable, Sendable {
    /// The model that answered, which differs from the request after a fallback.
    public let model: String
    public let content: [LLMBlock]
    public let stopReason: LLMStopReason
    public let usage: LLMUsage

    public init(model: String, content: [LLMBlock], stopReason: LLMStopReason, usage: LLMUsage) {
        self.model = model
        self.content = content
        self.stopReason = stopReason
        self.usage = usage
    }

    /// Append this to the conversation as it is.
    public var message: LLMMessage { LLMMessage(role: .assistant, content: content) }

    public var text: String { content.compactMap(\.text).joined() }

    /// Empty unless the model stopped to use tools, because a call cut short must not run.
    public var toolCalls: [LLMToolCall] {
        stopReason == .toolUse ? content.compactMap(\.toolCall) : []
    }
}

nonisolated public enum LLMStreamEvent: Hashable, Sendable {
    /// More of the visible answer.
    case text(String)
    /// The model started to write a call to this tool.
    case toolStarted(name: String)
    /// Always the last event of a stream that did not throw.
    case finished(LLMResponse)
}

nonisolated public enum LLMError: Error, Hashable, Sendable {
    case missingKey
    case invalidKey
    case offline
    case rateLimited(retryAfter: TimeInterval?)
    case overloaded
    /// The API rejected the request. Sending it again does not help.
    case rejected(message: String)
    /// The API failed or sent something unreadable.
    case failed(message: String)
}

nonisolated public struct LLMBatchItem: Sendable {
    /// Names the answer, because answers arrive in any order.
    public var id: String
    public var request: LLMRequest

    public init(id: String, request: LLMRequest) {
        self.id = id
        self.request = request
    }
}

nonisolated public enum LLMBatchState: Sendable {
    case processing
    /// Keyed by item id. An item that failed or expired carries its error.
    case finished([String: Result<LLMResponse, LLMError>])
}

/// The only way to a language model. Every method throws `LLMError`, or `CancellationError` when cancelled.
/// The client retries rate limits and overload by itself before it throws.
nonisolated public protocol LLMClient: Sendable {
    func send(_ request: LLMRequest) async throws -> LLMResponse
    func stream(_ request: LLMRequest) -> AsyncThrowingStream<LLMStreamEvent, any Error>

    /// Half the price, and answers can take hours. Returns the id of the batch.
    func submitBatch(_ items: [LLMBatchItem]) async throws -> String
    func batch(_ id: String) async throws -> LLMBatchState
}
