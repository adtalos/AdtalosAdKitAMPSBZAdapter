import AdtalosAdKit
import AMPSAdSDK
import UIKit

@objc(AdtalosAMPSNativeTemplateAdapter)
public final class AdtalosAMPSNativeTemplateAdapter: AdtalosAMPSBaseAdapter,
  AMPSCustomNativeManagerProtocol, Listener, VideoListener
{
  @objc public weak var customDelegate: AMPSCustomNativeDelegate?
  @objc public var viewsArray: [AMPSCustomNativeViewProtocol] = []
  private var nativeView: AdtalosAMPSNativeTemplateView?

  public override func loadAd(withSpaceId spaceId: String, adConfiguration: AMPSAdConfiguration) {
    loadAfterSDKInitialization(configuration: adConfiguration) { [weak self] in
      guard let self else { return }
      let fallback = CGSize(width: UIScreen.main.bounds.width, height: 0)
      let size = AdtalosAMPSCustomConfigAdapter.nativeTemplateAdSize
        ?? (adConfiguration.adSize == .zero ? fallback : adConfiguration.adSize)
      let useFixedHeight: Bool
      // App 配置优先读取 parameter，其次读取 customExtraDict；均未配置时使用自适应高度。
      switch adConfiguration.parameter["adtalos_use_fixed_height"]
        ?? (adConfiguration.customExtraDict["adtalos"] as? [String: Any])?["adtalos_use_fixed_height"]
      {
      case let value as Bool:
        useFixedHeight = value
      case let value as String:
        useFixedHeight = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "true"
      default:
        useFixedHeight = false
      }
      let ad = FeedAd(
        frame: CGRect(
          x: 0, y: 0, width: size.width,
          height: useFixedHeight && size.height > 0 ? size.height : 0
        ),
        unitID: spaceId
      )
      self.prepare(ad, configuration: adConfiguration)
      ad.listener = self
      ad.videoListener = self
      ad.load()
    }
  }

  @MainActor override func reportLoadSuccess() {
    customDelegate?.nativeAdManagerLoadSuccess?(self, ext: adConfiguration?.ext ?? [:])
  }

  override func reportLoadFailure(_ error: Error) {
    customDelegate?.nativeAdManagerLoadFail?(self, error: error, ext: adConfiguration?.ext ?? [:])
  }

  public override func removeAd() {
    nativeView?.removeAd()
    nativeView = nil
    viewsArray = []
    super.removeAd()
  }

  public func onLoaded() {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      guard let feedAd = self.ad as? FeedAd, let view = feedAd.view else {
        self.didFail(
          AdtalosAMPSAdapterSupport.error("Native template material is invalid", code: -5001))
        return
      }
      let wrapper = AdtalosAMPSNativeTemplateView(ad: feedAd, contentView: view, adapter: self)
      self.nativeView = wrapper
      self.viewsArray = [wrapper]
      self.didLoad()
    }
  }
  public func onFailedToLoad(_ error: Error) {
    didFail(error)
  }
  public func onShown() {
    AdtalosAMPSAdapterSupport.reportEvent(.ampsbzShow, ad: ad)
    nativeView?.viewDelegate?.nativeViewExposured?(nativeView!)
  }
  public func onClicked() {
    nativeView?.viewDelegate?.nativeViewDidClick?(nativeView!)
  }
  public func onClosed() {
    if let nativeView { nativeView.viewDelegate?.nativeViewDidClose?(nativeView) }
  }
}

private final class AdtalosAMPSNativeTemplateView: UIView, AMPSCustomNativeViewProtocol {
  @objc var adapterModel: Any = NSObject()
  @objc weak var viewDelegate: AMPSCustomNativeViewAdapterDelegate?
  @objc weak var viewController: UIViewController?

  private weak var ad: FeedAd?
  private weak var adapter: AdtalosAMPSNativeTemplateAdapter?
  private var frameObserver: NSKeyValueObservation?
  private var isRenderRequested = false

  init(
    ad: FeedAd,
    contentView: UIView,
    adapter: AdtalosAMPSNativeTemplateAdapter
  ) {
    self.ad = ad
    self.adapter = adapter
    super.init(frame: contentView.frame)
    contentView.frame = bounds
    contentView.autoresizingMask = [.flexibleWidth]
    addSubview(contentView)
    observeHeightIfNeeded(of: contentView)
  }

  required init?(coder: NSCoder) { nil }

  private func observeHeightIfNeeded(of feedView: UIView) {
    frameObserver = feedView.observe(\.frame, options: [.new, .initial]) {
      [weak self] feedView, change in
      guard let self, let newFrame = change.newValue, newFrame.height > 0 else { return }
      DispatchQueue.main.async { [weak self, weak feedView] in
        guard let self, let feedView else { return }
        var containerFrame = self.frame
        if abs(containerFrame.height - newFrame.height) > 0.1 {
          containerFrame.size.height = newFrame.height
          self.frame = containerFrame
        }

        if abs(feedView.frame.width - containerFrame.width) > 0.1 {
          var feedFrame = feedView.frame
          feedFrame.origin.x = 0
          feedFrame.size.width = containerFrame.width
          feedView.frame = feedFrame
        }

        self.syncContainerHeight()
        if self.isRenderRequested {
          self.reportRenderSuccess()
        }
      }
    }
  }

  @objc func render() {
    isRenderRequested = true
    if frame.height > 0 {
      reportRenderSuccess()
    }
  }

  private func reportRenderSuccess() {
    guard isRenderRequested else { return }
    isRenderRequested = false
    syncContainerHeight()
    viewDelegate?.nativeViewRenderSuccess?(self, ext: [:])
  }

  private func syncContainerHeight() {
    if let containerView = superview, abs(containerView.frame.height - frame.height) > 0.5 {
      var containerFrame = containerView.frame
      containerFrame.size.height = frame.height
      containerView.frame = containerFrame
    }
  }

  @objc func isValid() -> Bool { ad?.isLoaded ?? false }
  @objc func eCPM() -> Int { Int(ad?.price ?? 0) }
  @objc func sendWinNotification(withInfo info: [AnyHashable: Any]) {
    if let price = AdtalosAMPSAdapterSupport.int64(info[AMPS_WIN_PRICE]), price > 0 {
      ad?.sendWinNotice(price)
    } else {
      ad?.sendWinNotice()
    }
  }
  @objc func sendLossNotification(withInfo info: [AnyHashable: Any]) {
    ad?.sendLossNotice(AdtalosAMPSAdapterSupport.lossReason(info[AMPS_LOSS_REASON]))
  }
  @objc func removeAd() {
    frameObserver?.invalidate()
    frameObserver = nil
    adapter = nil
    removeFromSuperview()
    viewDelegate = nil
  }
}
