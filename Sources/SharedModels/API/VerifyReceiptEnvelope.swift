public struct VerifyReceiptEnvelope: Codable, Equatable, Sendable {
  public let verifiedProductIds: [String]

  public init(verifiedProductIds: [String]) {
    self.verifiedProductIds = verifiedProductIds
  }
}
