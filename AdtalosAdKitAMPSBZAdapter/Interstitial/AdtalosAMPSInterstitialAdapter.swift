import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSInterstitialAdapter)
public final class AdtalosAMPSInterstitialAdapter: AdtalosAMPSBaseAdapter,
  AMPSCustomInterstitialProtocol, Listener, VideoListener
{
  @objc public weak var customDelegate: AMPSCustomInterstitialAdapterDelegate?

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let ad = InterstitialAd(unitID: spaceId)
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.videoListener = self
      ad.load()
    }
  }

  @objc public func showInterstitialAd(in viewController: UIViewController) {
    guard let ad = ad as? InterstitialAd else {
      reportShowFailure()
      return
    }
    let presentingViewController = viewController as UIViewController?
    DispatchQueue.main.async { [weak self] in
      let didShow: Bool
      if let presentingViewController {
        didShow = ad.show(
          viewController: presentingViewController,
          frame: .zero,
          autoCloseViewController: false
        )
      } else {
        didShow = ad.show()
      }
      if !didShow {
        self?.reportShowFailure()
      }
    }
  }

  private func reportShowFailure() {
    customDelegate?.interstitialAdShowFail?(
      self,
      error: AdtalosAMPSAdapterSupport.error("Interstitial not ready", code: -1001),
      ext: adConfiguration?.ext ?? [:]
    )
  }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.interstitialAdLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.interstitialAdLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public func onLoaded() { DispatchQueue.main.async { [weak self] in self?.didLoad() } }
  public func onFailedToLoad(_ error: Error) { didFail(error) }
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    customDelegate?.interstitialAdDidShow?(self)
  }
  public func onClicked() { customDelegate?.interstitialAdDidClick?(self) }
  public func onClosed() {
    customDelegate?.interstitialAdDidClose?(self)
    removeAd()
  }
}
