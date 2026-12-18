import DependenciesMacros
import SharedModels

@DependencyClient
public struct DictionaryClient: Sendable {
  public var contains: @Sendable (String, Language) -> Bool = { _, _ in false }
  public var load: @Sendable (Language) throws -> Bool
  public var lookup: (@Sendable (String, Language) -> Lookup?)?
  public var randomCubes: @Sendable (Language) -> Puzzle = { _ in .mock }
  public var unload: @Sendable (Language) -> Void

  public enum Lookup: Equatable {
    case prefix
    case word
  }
}
