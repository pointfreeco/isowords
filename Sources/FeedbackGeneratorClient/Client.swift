import DependenciesMacros

@DependencyClient
public struct FeedbackGeneratorClient: Sendable {
  public var prepare: @Sendable () async -> Void
  public var selectionChanged: @Sendable () async -> Void
}
