import ComposableArchitecture
import DailyChallengeFeature
import SharedModels
import SnapshotTesting
import Styleguide
import XCTest

class DailyChallengeViewTests: XCTestCase {
  override func invokeTest() {
    withSnapshotTesting(diffTool: .ksdiff) {
      super.invokeTest()
    }
  }

  override class func setUp() {
    super.setUp()
    Styleguide.registerFonts()
  }

  override func setUpWithError() throws {
    try super.setUpWithError()
    try XCTSkipIf(!Styleguide.registerFonts())
//    isRecording = true
  }

  @MainActor
  func testDefault() {
    assertSnapshot(
      of: DailyChallengeView(
        store: .init(initialState: .init()) {
        }
      )
      .environment(\.date) { .mock },
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testTimedGamePlayed_UnlimitedGameResumable() {
    assertSnapshot(
      of: DailyChallengeView(
        store: Store(
          initialState: DailyChallengeReducer.State(
            dailyChallenges: [
              .init(
                dailyChallenge: .init(
                  endsAt: .mock,
                  gameMode: .timed,
                  id: .init(rawValue: .dailyChallengeId),
                  language: .en
                ),
                yourResult: .init(outOf: 3_000, rank: 20, score: 2_000, started: true)
              ),
              .init(
                dailyChallenge: .init(
                  endsAt: .mock,
                  gameMode: .unlimited,
                  id: .init(rawValue: .dailyChallengeId),
                  language: .en
                ),
                yourResult: .init(outOf: 5_000, rank: nil, score: nil)
              ),
            ],
            inProgressDailyChallengeUnlimited: .init(
              cubes: .mock,
              gameContext: .dailyChallenge(.init(rawValue: .dailyChallengeId)),
              gameMode: .unlimited,
              gameStartTime: .mock,
              moves: [.mock],
              secondsPlayed: 0
            ),
            userNotificationSettings: .init(authorizationStatus: .notDetermined)
          )
        ) {
        }
      )
      .environment(\.date) { .mock },
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }
}
