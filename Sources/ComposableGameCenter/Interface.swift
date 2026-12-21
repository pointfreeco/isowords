import Combine
import ComposableArchitecture
import GameKit
import Tagged

@DependencyClient
public struct GameCenterClient: Sendable {
  public var gameCenterViewController: GameCenterViewControllerClient
  public var localPlayer: LocalPlayerClient
  public var reportAchievements: @Sendable ([GKAchievement]) async throws -> Void
  public var showNotificationBanner: @Sendable (NotificationBannerRequest) async -> Void
  public var turnBasedMatch: TurnBasedMatchClient
  public var turnBasedMatchmakerViewController: TurnBasedMatchmakerViewControllerClient

  public struct NotificationBannerRequest: Equatable, Sendable {
    public var message: String?
    public var title: String?

    public init(title: String?, message: String?) {
      self.title = title
      self.message = message
    }
  }
}

@DependencyClient
public struct GameCenterViewControllerClient: Sendable {
  public var present: @Sendable () async -> Void
  public var dismiss: @Sendable () async -> Void
}

@DependencyClient
public struct LocalPlayerClient: Sendable {
  public var authenticate: @Sendable () async throws -> Void
  public var listener: @Sendable () -> AsyncStream<ListenerEvent> = { .finished }
  public var localPlayer: @Sendable () -> LocalPlayer = { .mock }
  public var presentAuthenticationViewController: @Sendable () async -> Void

  @CasePathable
  public enum ListenerEvent: Equatable, Sendable {
    case challenge(ChallengeEvent)
    case invite(InviteEvent)
    case savedGame(SavedGameEvent)
    case turnBased(TurnBasedEvent)

    @CasePathable
    public enum ChallengeEvent: Equatable, @unchecked Sendable {
      case didComplete(GKChallenge, issuedByFriend: GKPlayer)
      case didReceive(GKChallenge)
      case issuedChallengeWasCompleted(GKChallenge, byFriend: GKPlayer)
      case wantsToPlay(GKChallenge)
    }

    @CasePathable
    public enum InviteEvent: Equatable, @unchecked Sendable {
      case didAccept(GKInvite)
      case didRequestMatchWithRecipients([GKPlayer])
    }

    @CasePathable
    public enum SavedGameEvent: Equatable, @unchecked Sendable {
      case didModifySavedGame(GKSavedGame)
      case hasConflictingSavedGames([GKSavedGame])
    }

    @CasePathable
    public enum TurnBasedEvent: Equatable, @unchecked Sendable {
      case didRequestMatchWithOtherPlayers([GKPlayer])
      case matchEnded(TurnBasedMatch)
      case receivedExchangeCancellation(GKTurnBasedExchange, match: TurnBasedMatch)
      case receivedExchangeReplies([GKTurnBasedExchangeReply], match: TurnBasedMatch)
      case receivedExchangeRequest(GKTurnBasedExchange, match: TurnBasedMatch)
      case receivedTurnEventForMatch(TurnBasedMatch, didBecomeActive: Bool)
      case wantsToQuitMatch(TurnBasedMatch)
    }
  }
}

@DependencyClient
public struct TurnBasedMatchClient: Sendable {
  public var endMatchInTurn: @Sendable (EndMatchInTurnRequest) async throws -> Void
  public var endTurn: @Sendable (EndTurnRequest) async throws -> Void
  public var load: @Sendable (TurnBasedMatch.Id) async throws -> TurnBasedMatch
  public var loadMatches: @Sendable () async throws -> [TurnBasedMatch]
  public var participantQuitInTurn: @Sendable (TurnBasedMatch.Id, Data) async throws -> Void
  public var participantQuitOutOfTurn: @Sendable (TurnBasedMatch.Id) async throws -> Void
  public var rematch: @Sendable (TurnBasedMatch.Id) async throws -> TurnBasedMatch
  public var remove: @Sendable (TurnBasedMatch) async throws -> Void
  public var saveCurrentTurn: @Sendable (TurnBasedMatch.Id, Data) async throws -> Void
  public var sendReminder: @Sendable (SendReminderRequest) async throws -> Void

  public struct EndMatchInTurnRequest: Equatable {
    public var localPlayerMatchOutcome: GKTurnBasedMatch.Outcome
    public var localPlayerId: Player.Id
    public var matchId: TurnBasedMatch.Id
    public var matchData: Data
    public var message: String?

    public init(
      for matchId: TurnBasedMatch.Id,
      matchData: Data,
      localPlayerId: Player.Id,
      localPlayerMatchOutcome: GKTurnBasedMatch.Outcome,
      message: String?
    ) {
      self.localPlayerMatchOutcome = localPlayerMatchOutcome
      self.localPlayerId = localPlayerId
      self.matchId = matchId
      self.matchData = matchData
      self.message = message
    }
  }

  public struct EndTurnRequest: Equatable, Sendable {
    public var matchId: TurnBasedMatch.Id
    public var matchData: Data
    public var message: String

    public init(
      for matchId: TurnBasedMatch.Id,
      matchData: Data,
      message: String
    ) {
      self.matchId = matchId
      self.matchData = matchData
      self.message = message
    }
  }

  public struct SendReminderRequest: Equatable {
    public var arguments: [String]
    public var key: String
    public var matchId: TurnBasedMatch.Id
    public var participantsAtIndices: [Int]

    public init(
      for matchId: TurnBasedMatch.Id,
      to participantsAtIndices: [Int],
      localizableMessageKey key: String,
      arguments: [String]
    ) {
      self.arguments = arguments
      self.key = key
      self.matchId = matchId
      self.participantsAtIndices = participantsAtIndices
    }
  }
}

@DependencyClient
public struct TurnBasedMatchmakerViewControllerClient: Sendable {
  public var present: @Sendable (_ showExistingMatches: Bool) async throws -> Void
  public var dismiss: @Sendable () async -> Void
}
