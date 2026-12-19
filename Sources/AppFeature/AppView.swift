import ClientModels
import ComposableArchitecture
import ComposableGameCenter
import ComposableStoreKit
import ComposableUserNotifications
import CubeCore
import FileClient
import GameCore
import HomeFeature
import NotificationHelpers
import OnboardingFeature
import RemoteNotificationsClient
import ServerConfig
import SharedModels
import Styleguide
import SwiftUI
import Tagged
import UserDefaultsClient

@Reducer
public struct AppReducer: Sendable {
  @Reducer
  public enum Destination {
    case game(Game)
    case onboarding(Onboarding)
  }

  @ObservableState
  public struct State: Equatable, Sendable {
    public var appDelegate: AppDelegateReducer.State
    @Presents public var destination: Destination.State?
    public var home: Home.State

    public init(
      appDelegate: AppDelegateReducer.State = AppDelegateReducer.State(),
      destination: Destination.State? = nil,
      home: Home.State = Home.State()
    ) {
      self.appDelegate = appDelegate
      self.destination = destination
      self.home = home
    }
  }

  public enum Action {
    case appDelegate(AppDelegateReducer.Action)
    case destination(PresentationAction<Destination.Action>)
    case didChangeScenePhase(ScenePhase)
    case gameCenter(GameCenterAction)
    case home(Home.Action)
    case paymentTransaction(StoreKitClient.PaymentTransactionObserverEvent)
    case savedGamesLoaded(Result<SavedGamesState, Error>)
    case verifyReceiptResponse(Result<ReceiptFinalizationEnvelope, Error>)
  }

  @Dependency(\.fileClient) var fileClient
  @Dependency(\.gameCenter.turnBasedMatch.load) var loadTurnBasedMatch
  @Dependency(\.database.migrate) var migrate
  @Dependency(\.mainRunLoop.now.date) var now
  @Dependency(\.dictionary.randomCubes) var randomCubes
  @Dependency(\.remoteNotifications) var remoteNotifications
  @Dependency(\.serverConfig.refresh) var refreshServerConfig
  @Dependency(\.userDefaults) var userDefaults
  @Dependency(\.userNotifications) var userNotifications

  public init() {}

  public var body: some ReducerOf<Self> {
    self.core
      .onChange(of: \.destination?.game?.moves) { _, state in
        guard let game = state.destination?.game, game.isSavable
        else { return .none }

        switch (game.gameContext, game.gameMode) {
        case (.dailyChallenge, .unlimited):
          state.home.savedGames.dailyChallengeUnlimited = InProgressGame(gameState: game)
        case (.shared, .unlimited), (.solo, .unlimited):
          state.home.savedGames.unlimited = InProgressGame(gameState: game)
        case (.turnBased, _), (_, .timed):
          return .none
        }
        return .none
      }
      .onChange(of: \.home.savedGames) { _, state in
        .run { [savedGames = state.home.savedGames] _ in
          try await self.fileClient.save(games: savedGames)
        }
      }

    Reduce { state, action in
      guard case let .savedGamesLoaded(.success(savedGames)) = action
      else { return .none }
      state.home.savedGames = savedGames
      return .none
    }

    GameCenterLogic()
    StoreKitLogic()
  }

  @ReducerBuilder<State, Action>
  var core: some ReducerOf<Self> {
    Scope(\.appDelegate, action: \.appDelegate) {
      AppDelegateReducer()
    }
    Scope(\.home, action: \.home) {
      Home()
    }
    Reduce { state, action in
      switch action {
      case .appDelegate(.didFinishLaunching):
        if !self.userDefaults.hasShownFirstLaunchOnboarding {
          state.destination = .onboarding(Onboarding.State(presentationStyle: .firstLaunch))
        }

        return .run { send in
          async let migrate: Void = self.migrate()
          if self.userDefaults.installationTime <= 0 {
            await self.userDefaults.setInstallationTime(
              self.now.timeIntervalSinceReferenceDate
            )
          }
          await send(
            .savedGamesLoaded(
              Result { try await self.fileClient.loadSavedGames() }
            )
          )
          _ = try await migrate
        }

      case let .appDelegate(.userNotifications(.didReceiveResponse(response, completionHandler))):
        if let data =
          try? JSONSerialization
          .data(withJSONObject: response.notification.request.content.userInfo),
          let pushNotificationContent = try? JSONDecoder()
            .decode(PushNotificationContent.self, from: data)
        {
          switch pushNotificationContent {
          case .dailyChallengeEndsSoon:
            if let inProgressGame = state.home.savedGames.dailyChallengeUnlimited {
              state.destination = .game(Game.State(inProgressGame: inProgressGame))
            } else {
              // TODO: load/retry
            }

          case .dailyChallengeReport:
            state.destination = nil
            state.home.destination = .dailyChallenge(.init())
          }
        }

        return .run { _ in completionHandler() }

      case .appDelegate:
        return .none

      case .destination(
        .presented(.game(.destination(.presented(.bottomMenu(.endGameButtonTapped)))))
      ),
        .destination(.presented(.game(.destination(.presented(.gameOver(.task)))))):

        guard let game = state.destination?.game else { return .none }
        switch (game.gameContext, game.gameMode) {
        case (.dailyChallenge, .unlimited):
          state.home.savedGames.dailyChallengeUnlimited = nil
        case (.solo, .unlimited):
          state.home.savedGames.unlimited = nil
        default:
          break
        }
        return .none

      case .destination(.presented(.game(.activeGames(.dailyChallengeTapped)))),
        .home(.activeGames(.dailyChallengeTapped)):
        guard let inProgressGame = state.home.savedGames.dailyChallengeUnlimited
        else { return .none }

        state.resumeGame(inProgressGame)
        return .none

      case .destination(.presented(.game(.activeGames(.soloTapped)))),
        .home(.activeGames(.soloTapped)):
        guard let inProgressGame = state.home.savedGames.unlimited
        else { return .none }

        state.resumeGame(inProgressGame)
        return .none

      case let .destination(.presented(.game(.activeGames(.turnBasedGameTapped(matchId))))),
        let .home(.activeGames(.turnBasedGameTapped(matchId))):
        return .run { send in
          do {
            let match = try await self.loadTurnBasedMatch(matchId)
            await send(
              .gameCenter(
                .listener(.turnBased(.receivedTurnEventForMatch(match, didBecomeActive: true)))
              ),
              animation: .default
            )
          } catch {}
        }

      case .destination(
        .presented(.game(.destination(.presented(.gameOver(.delegate(.startSoloGame(.timed)))))))
      ),
        .home(.destination(.presented(.solo(.gameButtonTapped(.timed))))):
        state.destination = .game(
          Game.State(
            cubes: self.randomCubes(.en),
            gameContext: .solo,
            gameCurrentTime: self.now,
            gameMode: .timed,
            gameStartTime: self.now,
            isGameLoaded: state.destination?.game?.isGameLoaded == .some(true)
          )
        )
        return .none

      case .destination(
        .presented(
          .game(.destination(.presented(.gameOver(.delegate(.startSoloGame(.unlimited))))))
        )
      ),
        .home(.destination(.presented(.solo(.gameButtonTapped(.unlimited))))):
        state.destination = .game(
          state.home.savedGames.unlimited
            .map { Game.State(inProgressGame: $0) }
            ?? Game.State(
              cubes: self.randomCubes(.en),
              gameContext: .solo,
              gameCurrentTime: self.now,
              gameMode: .unlimited,
              gameStartTime: self.now,
              isGameLoaded: state.destination?.game?.isGameLoaded == .some(true)
            )
        )
        return .none

      case let .destination(.presented(.onboarding(.delegate(action)))):
        switch action {
        case .getStarted:
          state.destination = nil
          return .none
        }

      case .destination:
        return .none

      case let .home(
        .destination(.presented(.dailyChallenge(.delegate(.startGame(inProgressGame)))))
      ):
        state.destination = .game(Game.State(inProgressGame: inProgressGame))
        return .none

      case let .home(.dailyChallengeResponse(.success(dailyChallenges))):
        if dailyChallenges.unlimited?.dailyChallenge.id
          != state.home.savedGames.dailyChallengeUnlimited?.gameContext.dailyChallenge
        {
          state.home.savedGames.dailyChallengeUnlimited = nil
          return .run { [savedGames = state.home.savedGames] _ in
            try await self.fileClient.save(games: savedGames)
          }
        }
        return .none

      case .home(.howToPlayButtonTapped):
        state.destination = .onboarding(Onboarding.State(presentationStyle: .help))
        return .none

      case .didChangeScenePhase(.active):
        return .run { _ in
          async let register: Void = registerForRemoteNotificationsAsync(
            remoteNotifications: self.remoteNotifications,
            userNotifications: self.userNotifications
          )
          async let refresh = self.refreshServerConfig()
          _ = try await (register, refresh)
        } catch: { _, _ in
        }

      case .didChangeScenePhase:
        return .none

      case .gameCenter:
        return .none

      case .home:
        return .none

      case .paymentTransaction:
        return .none

      case .savedGamesLoaded:
        return .none

      case .verifyReceiptResponse:
        return .none
      }
    }
    .ifLet(\.$destination, action: \.destination) {
      Destination.body
    }
  }
}

extension AppReducer.Destination.State: Equatable, Sendable {}
extension AppReducer.Destination.State.DebugSnapshot: Sendable {}

extension AppReducer.State {
  fileprivate mutating func resumeGame(_ inProgressGame: InProgressGame) {
    var game = Game.State(inProgressGame: inProgressGame)
    if let currentGame = self.destination?.game {
      game.activeGames = currentGame.activeGames
      game.isGameLoaded = currentGame.isGameLoaded
    }
    self.destination = .game(game)
  }
}

public struct AppView: View {
  let store: StoreOf<AppReducer>
  @Environment(\.deviceState) var deviceState

  public init(store: StoreOf<AppReducer>) {
    self.store = store
  }

  public var body: some View {
    Group {
      switch store.scope(\.destination, action: \.destination.presented)?.case {
      case .none:
        NavigationStack {
          HomeView(store: store.scope(\.home, action: \.home))
        }
        .zIndex(0)

      case let .game(store):
        GameView(
          content: CubeView(
            store: store,
            state: \.cubeScene,
            action: CubeSceneView.ViewAction.to(gameAction:)
          ),
          store: store
        )
        .transition(.game)
        .zIndex(1)

      case let .onboarding(store):
        OnboardingView(store: store)
          .zIndex(2)
      }
    }
    .modifier(DeviceStateModifier())
  }
}

#Preview {
  AppView(
    store: Store(initialState: AppReducer.State()) {
      AppReducer()
    }
  )
}
