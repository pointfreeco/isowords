import ComposableArchitecture
@testable import SettingsFeature
import SnapshotTesting
import Styleguide
import UserSettingsClient
import XCTest

class SettingsViewTests: XCTestCase {
  override func invokeTest() {
    withSnapshotTesting(diffTool: .ksdiff) {
      super.invokeTest()
    }
  }

  override func setUpWithError() throws {
    try super.setUpWithError()
    try XCTSkipIf(!Styleguide.registerFonts())
//    isRecording = true
  }

  @MainActor
  func testBasics() {
    assertSnapshot(
      of: SettingsView(
        store: .init(
          initialState: .init()
        ) {
        },
        navPresentationStyle: .navigation
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: SettingsView(
        store: .init(
          initialState: .init(fullGameProduct: .success(.fullGame))
        ) {
        },
        navPresentationStyle: .navigation
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: SettingsView(
        store: .init(
          initialState: .init(fullGamePurchasedAt: .mock)
        ) {
        },
        navPresentationStyle: .navigation
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testNotifications() {
    assertSnapshot(
      of: NotificationsSettingsView(
        store: .init(
          initialState: .init()
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: NotificationsSettingsView(
        store: .init(
          initialState: .init()
        ) {
        } withDependencies: {
          $0.userSettings = .mock(initialUserSettings: UserSettings(enableNotifications: true))
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testSound() {
    assertSnapshot(
      of: SoundsSettingsView(
        store: .init(
          initialState: .init()
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: SoundsSettingsView(
        store: Store(
          initialState: Settings.State()
        ) {
        } withDependencies: {
          $0.userSettings = .mock(
            initialUserSettings: UserSettings(musicVolume: 0, soundEffectsVolume: 0)
          )
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testAppearance() {
    assertSnapshot(
      of: AppearanceSettingsView(
        store: .init(
          initialState: .init()
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testAccessibility() {
    assertSnapshot(
      of: AccessibilitySettingsView(
        store: .init(
          initialState: .init()
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }

  @MainActor
  func testPurchases() {
    assertSnapshot(
      of: PurchasesSettingsView(
        store: .init(
          initialState: .init()
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: PurchasesSettingsView(
        store: .init(
          initialState: .init(fullGameProduct: .success(.fullGame))
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )

    assertSnapshot(
      of: PurchasesSettingsView(
        store: .init(
          initialState: .init(fullGamePurchasedAt: .mock)
        ) {
        }
      ),
      as: .image(perceptualPrecision: 0.98, layout: .device(config: .iPhoneXsMax))
    )
  }
}
