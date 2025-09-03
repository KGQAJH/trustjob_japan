import UIKit
import Flutter
import NMapsMap   // 디버그용: SDK의 clientId 읽기 (없어도 빌드는 됨)
import NidThirdPartyLogin   // 네이버 로그인 플러그인


@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // Flutter 채널 등록
    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(name: "naver.debug",
                                       binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "iosInfo":
        let bundleId = Bundle.main.bundleIdentifier ?? ""
        let plistClient = (Bundle.main.object(forInfoDictionaryKey: "NMFNcpKeyId") as? String)
                        ?? (Bundle.main.object(forInfoDictionaryKey: "NMFClientId") as? String)
                        ?? ""
        // ✅ 최신 SDK 프로퍼티
        let sdkClient = NMFAuthManager.shared().ncpKeyId ?? ""
        result([
          "bundleId": bundleId,
          "plistClientId": plistClient,
          "sdkClientId": sdkClient
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // 디버그 로그 (문자열 보간 안전하게 분리)
    let bId = Bundle.main.bundleIdentifier ?? ""
    let pId = (Bundle.main.object(forInfoDictionaryKey: "NMFNcpKeyId") as? String)
            ?? (Bundle.main.object(forInfoDictionaryKey: "NMFClientId") as? String)
            ?? ""
    print("DEBUG iOS bundleId=\(bId) plist(NMFNcpKeyId)=\(pId)")

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
    // ✅ 네이버 로그인 URL 스킴 처리 추가
  override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
    if (NidOAuth.shared.handleURL(url) == true) {
      return true
    }
    return super.application(app, open: url, options: options)
  }
}
