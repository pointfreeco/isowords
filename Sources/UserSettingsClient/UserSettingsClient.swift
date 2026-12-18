import Combine
import Dependencies
import UIKit

@dynamicMemberLookup
public struct UserSettingsClient: Sendable {
  public var get: @Sendable () -> UserSettings
  public var set: @Sendable (UserSettings) async -> Void
  public var stream: @Sendable () -> AsyncStream<UserSettings>

  public subscript<Value>(dynamicMember keyPath: KeyPath<UserSettings, Value>) -> Value {
    self.get()[keyPath: keyPath]
  }

  @_disfavoredOverload
  public subscript<Value>(
    dynamicMember keyPath: KeyPath<UserSettings, Value>
  ) -> AsyncStream<Value> {
    // TODO: This should probably remove duplicates.
    self.stream().map { $0[keyPath: keyPath] }.eraseToStream()
  }

  public func modify(_ operation: (inout UserSettings) -> Void) async {
    var userSettings = self.get()
    operation(&userSettings)
    await self.set(userSettings)
  }
}

extension UserSettingsClient: DependencyKey {
  public static var liveValue: UserSettingsClient {
    let initialUserSettingsData = (try? Data(contentsOf: .userSettings)) ?? Data()
    let initialUserSettings =
      (try? JSONDecoder().decode(UserSettings.self, from: initialUserSettingsData))
      ?? UserSettings()

    let userSettings = LockIsolated(initialUserSettings)
    nonisolated(unsafe) let subject = PassthroughSubject<UserSettings, Never>()
    return Self(
      get: {
        userSettings.value
      },
      set: { updatedUserSettings in
        userSettings.withValue {
          $0 = updatedUserSettings
          subject.send(updatedUserSettings)
          try? JSONEncoder().encode(updatedUserSettings).write(to: .userSettings)
        }
      },
      stream: {
        subject.values.eraseToStream()
      }
    )
  }

  public static let testValue = Self.mock()

  public static func mock(initialUserSettings: UserSettings = UserSettings()) -> Self {
    let userSettings = LockIsolated<UserSettings>(initialUserSettings)
    nonisolated(unsafe) let subject = PassthroughSubject<UserSettings, Never>()
    return Self(
      get: { userSettings.value },
      set: { updatedUserSettings in
        userSettings.withValue {
          $0 = updatedUserSettings
          subject.send(updatedUserSettings)
        }
      },
      stream: {
        subject.values.eraseToStream()
      }
    )
  }
}

extension DependencyValues {
  public var userSettings: UserSettingsClient {
    get { self[UserSettingsClient.self] }
    set { self[UserSettingsClient.self] = newValue }
  }
}
