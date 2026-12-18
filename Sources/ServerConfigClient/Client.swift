import DependenciesMacros
@_exported import ServerConfig

@DependencyClient
public struct ServerConfigClient: Sendable {
  public var config: @Sendable () -> ServerConfig = { ServerConfig() }
  public var refresh: @Sendable () async throws -> ServerConfig
}
