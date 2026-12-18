import ComposableArchitecture
import GameOverFeature
import SharedModels

extension Game {
  func gameOver(state: inout State, action: Action) -> Effect<Action> {
    var allCubesRemoved: Bool {
      state.cubes.allSatisfy {
        $0.allSatisfy {
          $0.allSatisfy { !$0.isInPlay }
        }
      }
    }

    var timesUp: Bool {
      state.gameMode == .timed && state.secondsPlayed >= state.gameMode.seconds
    }

    guard
      !state.isGameOver
        && action.is(\.destination.alert.forfeitButtonTapped)
        || action.is(\.destination.bottomMenu.endGameButtonTapped)
        || timesUp
        || allCubesRemoved
    else { return .none }

    state.destination = .gameOver(
      GameOver.State(
        completedGame: CompletedGame(gameState: state),
        isDemo: state.isDemo
      )
    )

    switch state.gameContext {
    case .dailyChallenge, .shared, .solo:
      return .run { [state] _ in
        try await self.saveGame(.init(gameState: state))
      }

    case let .turnBased(turnBasedMatch):
      state.$destination[case: \.gameOver]?.turnBasedContext = turnBasedMatch
      return .none
    }
  }
}
