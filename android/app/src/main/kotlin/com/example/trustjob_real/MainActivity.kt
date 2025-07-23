package com.need4u.jobting

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant  // 👈 자동 플러그인 등록

import androidx.annotation.NonNull

// (필요하다면) 커스텀 네이버 채널용 import
import io.flutter.plugin.common.MethodChannel
import com.navercorp.nid.NaverIdLoginSDK
import com.navercorp.nid.log.NidLog
import com.navercorp.nid.oauth.OAuthLoginCallback
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterFragmentActivity() {

    private val CHANNEL = "com.need4u.jobting/naver_login"

    /** 플러그인 자동 등록  커스텀 채널 설정 */
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        GeneratedPluginRegistrant.registerWith(flutterEngine)

        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loginWithNaver"  -> loginWithNaver(result)
                    "logoutFromNaver" -> logoutFromNaver(result)
                    else              -> result.notImplemented()
                }
            }
    }

    private fun loginWithNaver(result: MethodChannel.Result) {
        // ⚠️ 반드시 res/values/string.xml 등에서 안전하게 관리
        val clientId = "YOUR_CLIENT_ID"
        val clientSecret = "YOUR_CLIENT_SECRET"
        val appName = "YOUR_APP_NAME"

        NaverIdLoginSDK.initialize(this, clientId, clientSecret, appName)

        NaverIdLoginSDK.authenticate(this, object : OAuthLoginCallback {
            override fun onSuccess() {
                val accessToken = NaverIdLoginSDK.getAccessToken()
                result.success(accessToken)
            }

            override fun onFailure(httpStatus: Int, message: String) {
                result.error("LOGIN_FAILED", "Login failed: $message", null)
            }

            override fun onError(errorCode: Int, message: String) {
                NidLog.e("NaverLogin", "Error Code: $errorCode, Message: $message")
                result.error("LOGIN_ERROR", "Error occurred during login: $message", null)
            }
        })
    }

    private fun logoutFromNaver(result: MethodChannel.Result) {
        CoroutineScope(Dispatchers.IO).launch {
            try {
                NaverIdLoginSDK.logout()
                result.success("LOGOUT_SUCCESS")
            } catch (e: Exception) {
                result.error("LOGOUT_FAILED", "Logout failed: ${e.message}", null)
            }
        }
    }
}
