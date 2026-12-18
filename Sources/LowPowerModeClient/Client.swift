import DependenciesMacros

@DependencyClient
public struct LowPowerModeClient: Sendable {
  public var start: @Sendable () async -> AsyncStream<Bool> = { .finished }
}
