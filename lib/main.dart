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
import 'home_data_user.dart'; // HomeScreen
import 'home_data_corp.dart'; // HomeScreen
import 'home_no_data_user.dart'; // HomeScreen
import 'home_no_data_corp.dart'; // HomeScreen
import 'signup.dart'; // SignUpScreen
import 'account.dart'; // AccountForm
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:kakao_flutter_sdk_auth/kakao_flutter_sdk_auth.dart'; // Kakao SDK
import 'package:google_sign_in/google_sign_in.dart'; // Google Sign-In
import 'user_career_input_1.dart';
import 'user_career_input_2.dart';
import 'user_career_input_3.dart';
import 'user_career_input_4.dart';
import 'corp_career_input_1.dart';
import 'corp_career_input_2.dart';
import 'corp_career_input_3.dart';
import 'corp_career_input_4.dart';
import 'login.dart';
//import 'match_result_user.txt';
import 'account_corp.dart';
import 'popup/popup_complete.dart';
import 'match_card_corp.dart';
import 'match_card_user.dart';
import 'info_page_corp.dart';
import 'info_page_user.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  String? savedUserId = prefs.getString('userId'); // ✅ 저장된 userId 가져오기

  // Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Kakao SDK 초기화
  KakaoSdk.init(
    nativeAppKey: 'ed69126b87625ccd6f432cbc1635c95f', // 카카오 네이티브 앱 키로 교체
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
      initialRoute: '/home_data_user', // 작업할 화면 설정
      routes: {
        '/loading': (context) => const AppEntryScreen(), // 로딩 화면
        '/career_user_input_1': (context) =>
            const UserCareerInput(), // 이력서 관리 1페이지 (정보 입력)
        '/career_user_input_2': (context) =>
            const UserCareerInputJob(), // 이력서 2페이지
        '/career_user_input_3': (context) =>
            const UserCareerInputKeyWord(), // 이력서 3페이지
        '/career_user_input_4': (context) =>
            const UserCareerUploadFile(), // 이력서 4페이지
        '/career_corp_input_1': (context) =>
            const CorpCareerInput(), // 회사 정보 1페이지 (업체 정보)
        '/career_corp_input_2': (context) =>
            const CorpCareerInputData(), // 회사 정보 2페이지
        '/career_corp_input_3': (context) =>
            const CorpCareerInputTarget(), // 회사 정보 3페이지
        '/career_corp_input_4': (context) =>
            const CorpCareerInputKeyWord(), // 회사 정보 4페이지
        //'/match_result_user': (context) => MatchResultUser(),
        '/home_belogin': (context) => HomeScreen(), // 메인 화면 (메인)
        '/home_no_data_user': (context) => HomeScreenNoDataUser(), // 메인 화면 (메인)
        '/home_data_user': (context) => HomeScreenDataUser(userId: ''),
        '/home_data_corp': (context) =>
            HomeScreenDataCorp(corpId: ''), // 메인 화면 (메인)
        '/signup': (context) => const SignUpScreen(), // 가입 완료 화면
        '/account': (context) => const AccountForm(), // 회원가입 폼 화면
        '/account_corp': (context) => const AccountCorpForm(), // 회원가입 폼 화면
        '/login': (context) => const LoginScreen(), // 회원가입 폼 화면
        '/match_card_corp': (context) => MatchCorpCardInfo(), //회사에게 유저 매치
        '/match_card_user': (context) => MatchUserCardInfo(), //유저에게 회사 매치
        '/info_page_user': (context) => InfoPageUser(), //
        '/info_page_corp': (context) => InfoPageCorp(), //유저에게 회사 매치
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
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool loggedIn = prefs.getBool('isLoggedIn') ?? false;
    setState(() {
      isLoggedIn = loggedIn;
    });

    if (isLoggedIn == false) {
      navigateToMainBeLoginScreen();
    } else {
      navigateToHomeScreen();
    }
  }

  Future<void> navigateToMainBeLoginScreen() async {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => HomeScreen()),
    );
  }

  Future<void> navigateToHomeScreen() async {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoggedIn == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return const Scaffold(
      body: SingleChildScrollView(
        child: AosRun(), // 화면 전체에 표시되도록 구성
      ),
    );
  }
}

class LoginApp extends StatelessWidget {
  const LoginApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/home_data_user': (context) =>
            HomeScreenDataUser(userId: 'defaultUserId'),
        '/career_input': (context) => const UserCareerInput(),
      },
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
          // White Oval Decoration
          Positioned(
            left: screenWidth * 0.12,
            top: screenHeight * 0.28,
            child: Container(
              width: screenWidth * 0.75,
              height: screenHeight * 0.27,
              decoration: const ShapeDecoration(
                color: Colors.white,
                shape: OvalBorder(),
              ),
            ),
          ),
          // TRUST JOB Title
          Positioned(
            left: screenWidth * 0.31,
            top: screenHeight * 0.35,
            child: Text(
              'TRUST\nJOB',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF7851A9),
                fontSize: screenWidth * 0.11,
                fontFamily: 'NotoSansKR-Bold',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          // AI Matching Subtitle
          Positioned(
            left: screenWidth * 0.2,
            top: screenHeight * 0.64,
            child: Text(
              'AI 기반 채용 매칭!\nTRUST JOB!',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: Colors.white,
                fontSize: screenWidth * 0.09,
                fontFamily: 'NotoSansKR-Bold',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
