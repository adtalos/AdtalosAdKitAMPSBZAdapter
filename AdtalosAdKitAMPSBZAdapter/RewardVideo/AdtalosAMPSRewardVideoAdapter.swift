import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSRewardVideoAdapter)
public final class AdtalosAMPSRewardVideoAdapter: AdtalosAMPSBaseAdapter,
  AMPSCustomRewardedVideoProtocol, RewardVideoListener, VideoListener
{
  @objc public weak var customDelegate: AMPSCustomRewardedVideoAdapterDelegate?

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let ad = RewardVideoAd(unitID: spaceId)
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.videoListener = self
      ad.load()
    }
  }

  @objc public func showRewardedVideo(in viewController: UIViewController) {
    guard let ad = ad as? RewardVideoAd else {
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
    customDelegate?.rewardedVideoAdShowFail?(
      self,
      error: AdtalosAMPSAdapterSupport.error("Reward video not ready", code: -2001),
      ext: adConfiguration?.ext ?? [:]
    )
  }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.rewardedVideoAdLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
    customDelegate?.rewardedVideoAdRenderSuccess?(self)
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.rewardedVideoAdLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public func onLoaded() { DispatchQueue.main.async { [weak self] in self?.didLoad() } }
  public func onFailedToLoad(_ error: Error) { didFail(error) }
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    customDelegate?.rewardedVideoAdDidShow?(self)
  }
  public func onClicked() {
    customDelegate?.rewardedVideoAdDidClick?(self, ext: adConfiguration?.ext ?? [:])
  }
  public func onClosed() {
    customDelegate?.rewardedVideoAdDidClose?(self)
    removeAd()
  }
  public func onRewarded(_ data: String) {
    customDelegate?.rewardedVideoAdDidRewardEffective?(
      self, rewardInfo: data, ext: adConfiguration?.ext ?? [:])
  }
  public func onVideoEnd() {
    customDelegate?.rewardedVideoAdDidPlayFinish?(self, error: nil)
  }
  public func onVideoError() {
    customDelegate?.rewardedVideoAdDidPlayFinish?(
      self, error: AdtalosAMPSAdapterSupport.error("Reward video playback failed", code: -2002))
  }
}
