package com.itlab.saet

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.GeneratedPluginRegistrant

import androidx.annotation.NonNull
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.util.Log
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat

// 네이버 로그인용 import
import io.flutter.plugin.common.MethodChannel
import com.navercorp.nid.NaverIdLoginSDK
import com.navercorp.nid.log.NidLog
import com.navercorp.nid.oauth.OAuthLoginCallback
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterFragmentActivity() {

    private val CHANNEL = "com.itlab.saet/naver_login"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Edge-to-edge 모드 활성화 (시스템 바 뒤로 콘텐츠 확장)
        WindowCompat.setDecorFitsSystemWindows(window, false)

        // 시스템 네비게이션 바 숨기기 (Immersive Sticky Mode)
        window.decorView.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            or View.SYSTEM_UI_FLAG_FULLSCREEN
            or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        )

        Log.d("MainActivity", "✅ Edge-to-edge mode enabled, navigation bar hidden")
    }

    /** 플러그인 자동 등록 및 커스텀 채널 설정 */
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        GeneratedPluginRegistrant.registerWith(flutterEngine)

        super.configureFlutterEngine(flutterEngine)

        // 네이버 지도 클라이언트 ID 확인 로그 추가
        checkNaverMapClientId()
        
        // 모든 메타데이터 확인
        checkAllMetaData()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loginWithNaver"  -> loginWithNaver(result)
                    "logoutFromNaver" -> logoutFromNaver(result)
                    else              -> result.notImplemented()
                }
            }
    }

    /**
     * 네이버 지도 클라이언트 ID 확인 로그
     */
    private fun checkNaverMapClientId() {
        Log.d("NaverMapDebug", "🔍 checkNaverMapClientId function started")
        println("🔍 checkNaverMapClientId function started")
        
        try {
            val ai: ApplicationInfo = packageManager.getApplicationInfo(
                packageName, 
                PackageManager.GET_META_DATA
            )
            
            Log.d("NaverMapDebug", "📦 Package name: $packageName")
            println("📦 Package name: $packageName")
            
            val mapClientId = ai.metaData?.getString("com.naver.maps.map.CLIENT_ID")
            
            Log.d("NaverMapDebug", "🔍 Raw mapClientId: '$mapClientId'")
            println("🔍 Raw mapClientId: '$mapClientId'")
            
            if (mapClientId != null && mapClientId.isNotEmpty()) {
                Log.d("NaverMapDebug", "✅ Naver Map Client ID found: ${mapClientId.take(15)}...")
                Log.d("NaverMapDebug", "✅ Map Client ID length: ${mapClientId.length}")
                println("✅ Naver Map Client ID found: ${mapClientId.take(15)}...")
                println("✅ Map Client ID length: ${mapClientId.length}")
                
                // 클라이언트 ID 형식 검증
                if (mapClientId.length < 10) {
                    Log.w("NaverMapDebug", "⚠️ Warning: Map Client ID seems too short!")
                    println("⚠️ Warning: Map Client ID seems too short!")
                }
            } else {
                Log.e("NaverMapDebug", "❌ Naver Map Client ID NOT found!")
                Log.e("NaverMapDebug", "❌ Check: AndroidManifest.xml meta-data")
                Log.e("NaverMapDebug", "❌ Check: strings.xml -> ncp_map_client_id")
                println("❌ Naver Map Client ID NOT found!")
                println("❌ Check: AndroidManifest.xml meta-data")
                println("❌ Check: strings.xml -> ncp_map_client_id")
            }
            
        } catch (e: PackageManager.NameNotFoundException) {
            Log.e("NaverMapDebug", "❌ Package not found: ${e.message}")
            println("❌ Package not found: ${e.message}")
        } catch (e: Exception) {
            Log.e("NaverMapDebug", "❌ Error checking map client ID: ${e.message}")
            println("❌ Error checking map client ID: ${e.message}")
        }
    }

    /**
     * 모든 메타데이터 확인 (디버깅용)
     */
    private fun checkAllMetaData() {
        try {
            val ai: ApplicationInfo = packageManager.getApplicationInfo(
                packageName, 
                PackageManager.GET_META_DATA
            )
            
            Log.d("NaverMapDebug", "📋 === ALL META-DATA ===")
            ai.metaData?.let { metaData ->
                for (key in metaData.keySet()) {
                    val value = metaData.get(key)
                    when {
                        key.contains("naver") -> {
                            Log.d("NaverMapDebug", "🔑 $key: $value")
                        }
                        key.contains("kakao") -> {
                            Log.d("NaverMapDebug", "🟡 $key: $value")
                        }
                        else -> {
                            Log.d("NaverMapDebug", "📄 $key: $value")
                        }
                    }
                }
            } ?: Log.w("NaverMapDebug", "⚠️ No meta-data found")
            Log.d("NaverMapDebug", "📋 === END META-DATA ===")
            
        } catch (e: Exception) {
            Log.e("NaverMapDebug", "❌ Error checking all meta-data: ${e.message}")
        }
    }

    private fun loginWithNaver(result: MethodChannel.Result) {
        Log.d("NaverLoginDebug", "🚀 Starting Naver Login...")

        // ⚠️ 임시: 네이버 네이티브 SDK 사용 (추후 웹 OAuth로 전환 예정)
        CoroutineScope(Dispatchers.IO).launch {
            try {
                // Naver SDK 초기화 (AndroidManifest.xml meta-data에서 자동 로드)
                val clientId = getString(R.string.client_id)
                val clientSecret = getString(R.string.client_secret)
                val clientName = getString(R.string.client_name)

                Log.d("NaverLoginDebug", "📋 Initializing Naver SDK...")
                Log.d("NaverLoginDebug", "   clientId: ${clientId.take(10)}...")
                Log.d("NaverLoginDebug", "   clientName: $clientName")

                NaverIdLoginSDK.initialize(this@MainActivity, clientId, clientSecret, clientName)
                NidLog.init(true) // 디버그 로그 활성화

                // 로그인 실행
                Log.d("NaverLoginDebug", "🔐 Requesting authentication...")
                NaverIdLoginSDK.authenticate(this@MainActivity, object : OAuthLoginCallback {
                    override fun onSuccess() {
                        val accessToken = NaverIdLoginSDK.getAccessToken()
                        Log.d("NaverLoginDebug", "✅ Login success! Token: ${accessToken?.take(20)}...")
                        result.success(accessToken)
                    }

                    override fun onFailure(httpStatus: Int, message: String) {
                        Log.e("NaverLoginDebug", "❌ Login failed: $message (HTTP $httpStatus)")
                        result.error("LOGIN_FAILED", "Login failed: $message", null)
                    }

                    override fun onError(errorCode: Int, message: String) {
                        Log.e("NaverLoginDebug", "❌ Login error: $message (Code $errorCode)")
                        result.error("LOGIN_ERROR", "Login error: $message", null)
                    }
                })
            } catch (e: Exception) {
                Log.e("NaverLoginDebug", "❌ Exception: ${e.message}")
                e.printStackTrace()
                result.error("EXCEPTION", "Exception: ${e.message}", null)
            }
        }
    }

    private fun logoutFromNaver(result: MethodChannel.Result) {
        Log.d("NaverLoginDebug", "🚪 Starting Naver Logout...")
        
        CoroutineScope(Dispatchers.IO).launch {
            try {
                NaverIdLoginSDK.logout()
                Log.d("NaverLoginDebug", "✅ Naver logout success!")
                result.success("LOGOUT_SUCCESS")
            } catch (e: Exception) {
                Log.e("NaverLoginDebug", "❌ Logout failed: ${e.message}")
                result.error("LOGOUT_FAILED", "Logout failed: ${e.message}", null)
            }
        }
    }
}