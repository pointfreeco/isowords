import SwiftUI

public enum AdaptiveSize {
  case small
  case medium
  case large

  public func pad(_ other: CGFloat, by scale: CGFloat = 1) -> CGFloat {
    self.padding * scale + other
  }

  public var padding: CGFloat {
    switch self {
    case .small:
      return 0
    case .medium:
      return .grid(1)
    case .large:
      return .grid(2)
    }
  }
}

extension EnvironmentValues {
  @MainActor
  public var adaptiveSize: AdaptiveSize {
    get { self[AdaptiveSizeKey.self] }
    set { self[AdaptiveSizeKey.self] = newValue }
  }
}

private struct AdaptiveSizeKey: @MainActor EnvironmentKey {
  @MainActor
  static var defaultValue: AdaptiveSize {
    switch UIScreen.main.bounds.width {
    case ..<375:
      return .small
    case ..<428:
      return .medium
    default:
      return .large
    }
  }
}
