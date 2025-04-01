import 'package:flutter/material.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/home_data_corp.dart';
import 'package:trustjob/home_data_user.dart';
import 'package:trustjob/home_no_data_user.dart';
import 'popup/popup_access.dart';
import 'popup/popup_noti.dart';
import 'popup/popup_login.dart';
import 'home_belogin.dart'; // HomeScreen
import 'signup.dart'; // SignUpScreen
import 'account.dart'; // AccountForm
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // Firebase 설정 파일
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart'; // Kakao SDK
import 'user_career_input_all.dart'; // 사용자 경력 입력 페이지
import 'corp_career_input_all.dart'; // 기업 경력 입력 페이지
import 'login.dart'; // 로그인 화면
import 'match_card_all_list.dart'; // 매칭 카드 리스트 (사용자)
import 'match_card_all_list_corp.dart'; // 매칭 카드 리스트 (기업)
import 'nearmap.dart'; // 네이버 지도 사용자용
import 'nearmap_corp.dart'; // 네이버 지도 기업용
import 'package:flutter_naver_map/flutter_naver_map.dart'; // 네이버 지도 SDK
import 'package:intl/date_symbol_data_local.dart';


// RouteObserver 인스턴스 생성
final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 날짜 포맷 로케일 초기화
  await initializeDateFormatting('ko_KR', null);

  // 네이버 지도 SDK 초기화
  await NaverMapSdk.instance.initialize(clientId: "uuywra4cwo");

  // Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Kakao SDK 초기화
  KakaoSdk.init(
    nativeAppKey: "ed69126b87625ccd6f432cbc1635c95f",
  );

  runApp(const FigmaToCodeApp());
}


class FigmaToCodeApp extends StatelessWidget {
  const FigmaToCodeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color.fromARGB(255, 18, 32, 47),
      ),
      navigatorObservers: [routeObserver], // RouteObserver 등록
      initialRoute: '/login',
      routes: {
        '/loading': (context) => const AppEntryScreen(),
        '/nearmap': (context) => NaverMapApp(),
        '/nearmap_corp': (context) => NaverMapAppCorp(),
        '/user_career_input_all': (context) => CombinedCareerPage(),
        '/corp_career_input_all': (context) => CombinedCorpCareerPage(),
        '/home_belogin': (context) => HomeScreen(),
        '/home_no_data_user': (context) => HomeScreenNoDataUser(),
        '/home_data_user': (context) => HomeScreenDataUser(userId: ''),
        '/home_data_corp': (context) => HomeScreenDataCorp(corpId: ''),
        '/signup': (context) => const SignUpScreen(),
        '/account': (context) => const AccountForm(),
        '/login': (context) => const LoginScreen(),
        '/match_card_all_list': (context) =>
            MatchCardAllList(title: '', userId: ''),
        '/match_card_all_list_corp': (context) =>
            MatchCardAllListCorp(title: '', corpId: ''),
      },
    );
  }
}

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({super.key});

  @override
  _AppEntryScreenState createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool? isLoggedIn;
  bool? isFirstRun;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkFirstRun();
      checkLoginStatus();
    });
  }

  Future<void> checkFirstRun() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool firstRun = prefs.getBool('first_run') ?? true;

    if (firstRun) {
      await showPermissionPopups();
      await prefs.setBool('first_run', false);
    }
  }

  Future<void> showPermissionPopups() async {
    await showDialog(
      context: context,
      builder: (context) => PopupAccess(
        onConfirm: () {
          Navigator.of(context).pop();
        },
      ),
    );

    await showDialog(
      context: context,
      builder: (context) => MarketingConsentPopup(
        onAccept: () {
          Navigator.of(context).pop();
        },
        onDecline: () {
          Navigator.of(context).pop();
        },
      ),
    );

    await showDialog(
      context: context,
      builder: (context) => LoginPopup(
        onConfirm: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> checkLoginStatus() async {
  final prefs = await SharedPreferences.getInstance();
  final bool loggedIn = prefs.getBool('isLoggedIn') ?? false;
  final bool eventPopupActive = prefs.getBool('event_popup_active') ?? false;

  if (eventPopupActive) {
    debugPrint("⛔ 이벤트 팝업 중이므로 자동 이동 중지");
    return; // ✅ 자동 이동 중단
  }

  setState(() {
    isLoggedIn = loggedIn;
  });

  if (!loggedIn) {
    navigateToMainBeLoginScreen();
  } else {
    navigateToHomeScreen();
  }
}


  Future<void> navigateToMainBeLoginScreen() async {
    Navigator.of(context).pushReplacementNamed('/login');
  }

  Future<void> navigateToHomeScreen() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MatchCardAllList(title: "내 매칭 리스트", userId: userId)));
    } else if (corpId != null && corpId != "-1") {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MatchCardAllListCorp(title: "기업 매칭 리스트", corpId: corpId)));
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoggedIn == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }
    return const Scaffold(
      body: AosRun(), // 초기 화면 구성
    );
  }
}

class AosRun extends StatelessWidget {
  const AosRun({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      width: screenWidth,
      height: screenHeight,
      color: const Color(0xFF2F2043),
      child: Stack(
        children: [
          Positioned(
            left: screenWidth * 0.12,
            top: screenHeight * 0.28,
            child: Container(
              width: screenWidth * 0.75,
              height: screenHeight * 0.27,
              decoration:
                  const ShapeDecoration(color: Colors.white, shape: OvalBorder()),
            ),
          ),
          Positioned(
            left: screenWidth * 0.31,
            top: screenHeight * 0.35,
            child: Text(
              "TRUST\nJOB",
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: Color(0xFF7851A9), fontSize: screenWidth * 0.11),
            ),
          ),
          Positioned(
            left: screenWidth * 0.2,
            top: screenHeight * 0.64,
            child:
                Text("AI 기반 채용 매칭!\nTRUST JOB!", style:
                    TextStyle(color:
                        Colors.white)),
          )
        ]
      )
    );
  }
}
