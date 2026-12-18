import ComposableArchitecture
import XCTest

@testable import MultiplayerFeature

class MultiplayerFeatureTests: XCTestCase {
  @MainActor
  func testStartGame_GameCenterAuthenticated() async {
    let didPresentMatchmakerViewController = LockIsolated(false)
    let store = TestStore(initialState: Multiplayer.State(hasPastGames: false)) {
      Multiplayer()
    } withDependencies: {
      $0.gameCenter.localPlayer.localPlayer = { .authenticated }
      $0.gameCenter.turnBasedMatchmakerViewController.present = { @Sendable _ in
        didPresentMatchmakerViewController.setValue(true)
      }
    }

    await store.send(.startButtonTapped)
    didPresentMatchmakerViewController.withValue { XCTAssertTrue($0) }
  }

  @MainActor
  func testStartGame_GameCenterNotAuthenticated() async {
    let didPresentAuthentication = LockIsolated(false)
    let store = TestStore(
      initialState: Multiplayer.State(hasPastGames: false)
    ) {
      Multiplayer()
    } withDependencies: {
      $0.gameCenter.localPlayer.localPlayer = { .notAuthenticated }
      $0.gameCenter.localPlayer.presentAuthenticationViewController = {
        didPresentAuthentication.setValue(true)
      }
    }

    await store.send(.startButtonTapped)
    didPresentAuthentication.withValue { XCTAssertTrue($0) }
  }

  @MainActor
  func testNavigateToPastGames() async {
    let store = TestStore(
      initialState: Multiplayer.State(hasPastGames: true)
    ) {
      Multiplayer()
    }

    await store.send(.pastGamesButtonTapped) {
      $0.destination = .pastGames(.init(pastGames: []))
    }
    await store.send(.destination(.dismiss)) {
      $0.destination = nil
    }
  }
}
