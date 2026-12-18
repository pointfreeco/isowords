import Either
import Tagged

public typealias EndpointArn = Tagged<((), endpointArn: ()), String>
public typealias PlatformArn = Tagged<((), platformArn: ()), String>

public struct SnsClient: Sendable {
  public var createPlatformEndpoint:
    @Sendable (CreatePlatformRequest) -> EitherIO<Error, CreatePlatformEndpointResponse>
  public var deleteEndpoint: @Sendable (EndpointArn) -> EitherIO<Error, DeleteEndpointResponse>
  public var _publish:
    @Sendable (_ targetArn: EndpointArn, _ payload: AnyEncodable) -> EitherIO<Error, PublishResponse>

  public init(
    createPlatformEndpoint: @escaping @Sendable (CreatePlatformRequest) -> EitherIO<
      Error, CreatePlatformEndpointResponse
    >,
    deleteEndpoint: @escaping @Sendable (EndpointArn) -> EitherIO<Error, DeleteEndpointResponse>,
    publish: @escaping @Sendable (_ targetArn: EndpointArn, _ payload: AnyEncodable) -> EitherIO<
      Error, PublishResponse
    >
  ) {
    self.createPlatformEndpoint = createPlatformEndpoint
    self.deleteEndpoint = deleteEndpoint
    self._publish = publish
  }

  public func publish<Content: Encodable>(
    targetArn: EndpointArn,
    payload: ApsPayload<Content>
  ) -> EitherIO<Error, PublishResponse> {
    self._publish(targetArn, AnyEncodable(payload))
  }

  public struct CreatePlatformRequest: Equatable {
    public let apnsToken: String
    public let platformApplicationArn: PlatformArn

    public init(
      apnsToken: String,
      platformApplicationArn: PlatformArn
    ) {
      self.apnsToken = apnsToken
      self.platformApplicationArn = platformApplicationArn
    }
  }
}
