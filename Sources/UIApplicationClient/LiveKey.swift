import Dependencies
import UIKit

@available(iOSApplicationExtension, unavailable)
extension UIApplicationClient: DependencyKey {
  public static let liveValue = Self(
    alternateIconName: { UIApplication.shared.alternateIconName },
    alternateIconNameAsync: { await UIApplication.shared.alternateIconName },
    open: { await openURL($0, options: $1) },
    openSettingsURLString: { UIApplication.openSettingsURLString },
    setAlternateIconName: { @MainActor in try await UIApplication.shared.setAlternateIconName($0) },
    setUserInterfaceStyle: { userInterfaceStyle in
      await MainActor.run {
        guard
          let scene = UIApplication.shared.connectedScenes.first(where: { $0 is UIWindowScene })
            as? UIWindowScene
        else { return }
        scene.keyWindow?.overrideUserInterfaceStyle = userInterfaceStyle
      }
    },
    supportsAlternateIconsAsync: { await UIApplication.shared.supportsAlternateIcons }
  )
}

@MainActor
private func openURL(
  _ url: URL,
  options: sending [UIApplication.OpenExternalURLOptionsKey: Any]
) async -> Bool {
  await UIApplication.shared.open(url, options: options)
}
