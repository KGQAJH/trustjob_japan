/// Production (Real) 환경 진입점
/// 
/// 실행 방법:
///   flutter run --flavor=real -t lib/main_real.dart
/// 
/// 또는 Android Studio/VS Code에서:
///   - Run Configuration에 --flavor=real 추가
///   - Target file: lib/main_real.dart

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'main_common.dart';
import 'app_routes.dart';
import 'utils/http_client.dart';
import 'services/app_navigator.dart';
import 'config/app_config.dart';

void main() async {
  // Production 환경 설정 (기본값 사용, 필요시 오버라이드 가능)
  // Flavor를 Real로 설정 (Android/iOS 빌드 시 자동 설정됨)
  // 명시적으로 설정하려면: --dart-define=FLAVOR=real
  
  // ✅ 디버그: 설정된 API URL 확인
  print('🔧 [REAL] API Base URL: ${AppConfig.apiBaseUrl}');
  print('🔧 [REAL] Environment: ${AppConfig.environment}');
  print('🔧 [REAL] Is Production: ${AppConfig.isProduction}');
  
  // 공통 초기화 실행
  await initializeApp();

  // 앱 실행
  runApp(
    SecureGuard(
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => const FigmaToCodeApp(),
      ),
    ),
  );
}

class FigmaToCodeApp extends StatelessWidget {
  const FigmaToCodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: AppNavigator.key,
      builder: (context, child) {
        AppHttpClient.setContext(context);
        return child ?? const SizedBox.shrink();
      },
      theme: ThemeData.light().copyWith(
        primaryColor: const Color.fromARGB(255, 234, 179, 73),
        colorScheme: ColorScheme.light(
          primary: const Color.fromARGB(255, 234, 179, 73),
          secondary: const Color.fromARGB(255, 234, 179, 73),
        ),
        textTheme: ThemeData.light().textTheme.apply(
              fontFamily: 'NotoSansKR',
            ),
        progressIndicatorTheme:
            const ProgressIndicatorThemeData(color: Colors.black),
        scaffoldBackgroundColor: const Color.fromARGB(255, 18, 32, 47),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: TextStyle(
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w500,
            fontFamily: 'NotoSansKR',
          ),
          floatingLabelStyle: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.black, width: 2),
          ),
        ),
      ),
      navigatorObservers: [routeObserver],
      initialRoute: '/splash',
      routes: getAppRoutes(),
    );
  }
}

