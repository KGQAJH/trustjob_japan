import UIKit
import Flutter
import Firebase  // Firebase 초기화를 위해 추가
import NMapsMap   // 디버그용: SDK의 clientId 읽기 (없어도 빌드는 됨)
import NidThirdPartyLogin   // 네이버 로그인 플러그인
import AppTrackingTransparency  // ATT 프레임워크 추가


@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // Firebase 초기화 - 프로그래매틱 설정 방식
    if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
       let plist = NSDictionary(contentsOfFile: path),
       let googleAppID = plist["GOOGLE_APP_ID"] as? String,
       let gcmSenderID = plist["GCM_SENDER_ID"] as? String {

      let options = FirebaseOptions(googleAppID: googleAppID, gcmSenderID: gcmSenderID)
      if let apiKey = plist["API_KEY"] as? String {
        options.apiKey = apiKey
      }
      if let projectID = plist["PROJECT_ID"] as? String {
        options.projectID = projectID
      }
      if let bundleID = plist["BUNDLE_ID"] as? String {
        options.bundleID = bundleID
      }
      if let clientID = plist["CLIENT_ID"] as? String {
        options.clientID = clientID
      }
      if let storageBucket = plist["STORAGE_BUCKET"] as? String {
        options.storageBucket = storageBucket
      }
      FirebaseApp.configure(options: options)
    } else {
      // 기본 방식으로 시도
      FirebaseApp.configure()
    }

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

    // ✅ 네이버 로그인 SDK는 Info.plist에서 자동으로 설정을 읽음
    // NidClientID, NidClientSecret, NidUrlScheme, NidAppName이 Info.plist에 있으면 자동 초기화됨
    let naverClientId = Bundle.main.object(forInfoDictionaryKey: "NidClientID") as? String ?? ""
    let naverUrlScheme = Bundle.main.object(forInfoDictionaryKey: "NidUrlScheme") as? String ?? ""
    print("DEBUG Naver SDK Config: clientId=\(naverClientId), urlScheme=\(naverUrlScheme)")

    GeneratedPluginRegistrant.register(with: self)

    // ATT (App Tracking Transparency) 권한 요청
    // iOS 14.5 이상에서 앱이 시작되고 UI가 표시된 후 권한 요청
    if #available(iOS 14.5, *) {
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
        ATTrackingManager.requestTrackingAuthorization { status in
          switch status {
          case .authorized:
            print("ATT: 사용자가 추적을 허용했습니다")
          case .denied:
            print("ATT: 사용자가 추적을 거부했습니다")
          case .notDetermined:
            print("ATT: 사용자가 아직 결정하지 않았습니다")
          case .restricted:
            print("ATT: 추적이 제한되어 있습니다")
          @unknown default:
            print("ATT: 알 수 없는 상태입니다")
          }
        }
      }
    }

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
