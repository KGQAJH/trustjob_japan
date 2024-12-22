package com.example.trustjob_real

import android.os.Bundle
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.navercorp.nid.NaverIdLoginSDK
import com.navercorp.nid.log.NidLog
import com.navercorp.nid.oauth.OAuthLoginCallback
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.trustjob_real/naver_login"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "loginWithNaver" -> {
                    loginWithNaver(result)
                }
                "logoutFromNaver" -> {
                    logoutFromNaver(result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun loginWithNaver(result: MethodChannel.Result) {
        // Initialize the Naver SDK
        NaverIdLoginSDK.initialize(this, "YOUR_CLIENT_ID", "YOUR_CLIENT_SECRET", "YOUR_APP_NAME")

        NaverIdLoginSDK.authenticate(this, object : OAuthLoginCallback {
            override fun onSuccess() {
                // Get the access token
                val accessToken = NaverIdLoginSDK.getAccessToken()
                result.success(accessToken)
            }

            override fun onFailure(httpStatus: Int, message: String) {
                result.error("LOGIN_FAILED", "Login failed: $message", null)
            }

            override fun onError(errorCode: Int, message: String) {
                // 로그 출력 수정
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
