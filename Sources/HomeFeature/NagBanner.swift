import ComposableArchitecture
import SwiftUI
import UpgradeInterstitialFeature

@Reducer
public struct NagBanner: Sendable {
  @ObservableState
  public struct State: Equatable, Sendable {
    @Presents var upgradeInterstitial: UpgradeInterstitial.State? = nil

    public init(upgradeInterstitial: UpgradeInterstitial.State? = nil) {
      self.upgradeInterstitial = upgradeInterstitial
    }
  }

  public enum Action {
    case tapped
    case upgradeInterstitial(PresentationAction<UpgradeInterstitial.Action>)
  }

  @Dependency(\.dismiss) var dismiss

  public init() {}

  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .tapped:
        state.upgradeInterstitial = .init(isDismissable: true)
        return .none

      case .upgradeInterstitial(.presented(.delegate(.fullGamePurchased))):
        return .run { _ in
          await self.dismiss()
        }

      case .upgradeInterstitial:
        return .none
      }
    }
    .ifLet(\.$upgradeInterstitial, action: \.upgradeInterstitial) {
      UpgradeInterstitial()
    }
  }
}

public struct NagBannerView: View {
  @Bindable var store: StoreOf<NagBanner>

  public init(store: StoreOf<NagBanner>) {
    self.store = store
  }

  public var body: some View {
    Button {
      store.send(.tapped)
    } label: {
      Marquee(duration: TimeInterval(messages.count) * 9) {
        ForEach(messages, id: \.self) { message in
          Text(message)
            .adaptiveFont(.matterMedium, size: 14)
            .foregroundColor(.isowordsRed)
        }
      }
    }
    .buttonStyle(PlainButtonStyle())
    .frame(maxWidth: .infinity, alignment: .center)
    .frame(height: 56)
    .background(Color.white.edgesIgnoringSafeArea(.bottom))
    .sheet(
      item: $store.scope(\.$upgradeInterstitial, action: \.upgradeInterstitial)
    ) { store in
      UpgradeInterstitialView(store: store)
    }
  }
}

let messages = [
  "Remove this annoying banner.",
  "Please, we don’t like it either.",
  "We could put an ad here, but ads suck.",
  "Seriously, we are sorry about this.",
]

#if DEBUG
  struct NagBanner_Previews: PreviewProvider {
    static var previews: some View {
      NavigationView {
        ZStack(alignment: .bottomLeading) {
          NagBannerView(
            store: Store(initialState: NagBanner.State()) {
              NagBanner()
            }
          )
        }
      }
    }
  }
#endif
