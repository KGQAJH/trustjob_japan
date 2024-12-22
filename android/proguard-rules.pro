# 네이버 로그인 SDK 예외 처리
-keep class com.nhn.android.naverlogin.** { *; }
-keepclassmembers class com.nhn.android.naverlogin.** { *; }
-dontwarn com.nhn.android.naverlogin.**

# Firebase 관련 규칙
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
