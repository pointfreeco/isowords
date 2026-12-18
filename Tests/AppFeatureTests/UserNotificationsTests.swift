import Combine
import ComposableArchitecture
import ComposableUserNotifications
import Overture
import UserNotifications
import XCTest

@testable import AppFeature

class UserNotificationsTests: XCTestCase {
  @MainActor
  func testReceiveBackgroundNotification() async {
    let delegate = AsyncStream<UserNotificationClient.DelegateEvent>.makeStream()
    let response = UserNotificationClient.Notification.Response(
      notification: UserNotificationClient.Notification(
        date: .mock,
        request: UNNotificationRequest(
          identifier: "deadbeef",
          content: UNNotificationContent(),
          trigger: nil
        )
      )
    )
    let didCallback = LockIsolated(false)

    let store = TestStore(initialState: AppReducer.State()) {
      AppReducer()
    } withDependencies: {
      $0.didFinishLaunching()
      $0.userNotifications.delegate = { delegate.stream }
    }

    let task = await store.send(.appDelegate(.didFinishLaunching))

    delegate.continuation.yield(
      .didReceiveResponse(response, completionHandler: { didCallback.setValue(true) })
    )

    await store.receive(\.appDelegate.userNotifications.didReceiveResponse)
    XCTAssertTrue(didCallback.value)

    await task.cancel()
  }

  @MainActor
  func testReceiveForegroundNotification() async {
    let delegate = AsyncStream<UserNotificationClient.DelegateEvent>.makeStream()
    let notification = UserNotificationClient.Notification(
      date: .mock,
      request: UNNotificationRequest(
        identifier: "deadbeef",
        content: UNNotificationContent(),
        trigger: nil
      )
    )
    let didCallbackWithOptions = LockIsolated<UNNotificationPresentationOptions?>(nil)

    let store = TestStore(initialState: AppReducer.State()) {
      AppReducer()
    } withDependencies: {
      $0.didFinishLaunching()
      $0.userNotifications.delegate = { delegate.stream }
    }

    let task = await store.send(.appDelegate(.didFinishLaunching))

    delegate.continuation.yield(
      .willPresentNotification(
        notification, completionHandler: { didCallbackWithOptions.setValue($0) }
      )
    )

    await store.receive(\.appDelegate.userNotifications.willPresentNotification)
    
    expectNoDifference(didCallbackWithOptions.value, .banner)

    await task.cancel()
  }
}
