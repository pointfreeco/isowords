import Foundation
import Tagged

public struct FetchDailyChallengeResultsResponse: Codable, Equatable, Sendable {
  public var results: [Result]

  public init(
    results: [Result]
  ) {
    self.results = results
  }

  public struct Result: Codable, Equatable, Sendable {
    public var isSupporter: Bool
    public var isYourScore: Bool
    public var outOf: Int
    public var playerDisplayName: String?
    public var playerId: Player.Id
    public var rank: Int
    public var score: Int

    public init(
      isSupporter: Bool,
      isYourScore: Bool,
      outOf: Int,
      playerDisplayName: String?,
      playerId: Player.Id,
      rank: Int,
      score: Int
    ) {
      self.isSupporter = isSupporter
      self.isYourScore = isYourScore
      self.outOf = outOf
      self.playerDisplayName = playerDisplayName
      self.playerId = playerId
      self.rank = rank
      self.score = score
    }
  }
}
