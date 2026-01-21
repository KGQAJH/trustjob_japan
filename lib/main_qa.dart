/// QA 환경 진입점
///
/// 실행 방법:
///   flutter run --flavor=qa -t lib/main_qa.dart
///
/// 또는 Android Studio/VS Code에서:
///   - Run Configuration에 --flavor=qa 추가
///   - Target file: lib/main_qa.dart

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ✅ 한국어 로케일 지원
import 'main_common.dart';
import 'app_routes.dart';
import 'utils/http_client.dart';
import 'services/app_navigator.dart';
import 'config/app_config.dart';

void main() async {
  // QA 환경 강제 설정
  AppConfigOverride.setOverride(
    apiBaseUrl: 'http://52.79.203.61:3000',
    environment: 'qa',
  );

  // 공통 초기화 실행
  await initializeApp();

  // 앱 실행
  runApp(
    SecureGuard(
      child: Builder(
        builder: (context) {
          // ✅ 폴드 디바이스 대응: 가로 기준 스케일만 사용하도록 설정
          final screenWidth = MediaQuery.of(context).size.width;
          final screenHeight = MediaQuery.of(context).size.height;

          // 가로 스케일 계산 (디자인 가로 390 기준)
          final widthScale = screenWidth / 390;

          // 세로는 가로 스케일을 따라가도록 가상 높이 계산
          // 이렇게 하면 .h도 .w와 동일한 비율로 스케일됨
          final virtualHeight = screenHeight / widthScale;

          return ScreenUtilInit(
            designSize: Size(390, virtualHeight),
            minTextAdapt: true,
            splitScreenMode: true,
            useInheritedMediaQuery: true,
            // ✅ 폴드 디바이스에서 폰트 크기가 과도하게 커지지 않도록 제한
            fontSizeResolver: (fontSize, instance) {
              final scale = instance.scaleText;
              // 폰트 스케일이 1.3 이상이면 1.3으로 제한
              final limitedScale = scale > 1.3 ? 1.3 : scale;
              return fontSize * limitedScale;
            },
            builder: (context, child) => const FigmaToCodeApp(),
          );
        },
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
      // ✅ 한국어 로케일 설정
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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

