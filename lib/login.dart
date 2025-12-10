import 'package:flutter/material.dart';
import 'dart:io'; // ✅ Platform 체크를 위해 추가
import 'package:trustjob/api/googlelogin.dart';
import 'package:trustjob/api/applelogin.dart';
import 'package:trustjob/api/naverlogin.dart';
import 'package:trustjob/api/kakaologin.dart';
import 'components/big_ads3.dart'; // AdSlider3 import
import 'function/account_act_btn.dart'; // 회원가입 버튼 import
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/member_select.dart';
import 'dart:convert'; // JSON 처리를 위한 import
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'main_container.dart'; // ✅ 바텀바 고정 컨테이너
import 'input_data/user/0_upload_shape.dart';
import 'input_data/corp/0_upload_shape.dart';
import 'components/sns_login_btn.dart';
import 'components/popup/msgbox.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'services/find_account_page.dart'; // 아이디/비밀번호 찾기 페이지 import
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

void main() {
  runApp(const LoginApp());
}

class LoginApp extends StatelessWidget {
  const LoginApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(),
      home: const LoginScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/user_career_input_0': (context) => UserCareerImage(userId: ''),
        '/home_data_user': (context) => const MainPage(),
        '/corp_career_input_0': (context) => CorpCareerImage(corpId: ''),
        // MainContainer 사용으로 인해 개별 페이지 라우트는 제거
      },
    );
  }
}

String get baseUrl => AppConfig.apiBaseUrl;

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

enum MemberType { personal, corporate }

class _LoginScreenState extends State<LoginScreen> {
  MemberType _selectedMemberType = MemberType.personal; // 기본값: 개인회원
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (_scrollController.hasClients) {
      final bool scrolled = _scrollController.offset > 10;
      if (scrolled != _isScrolled) {
        setState(() {
          _isScrolled = scrolled;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area

    return Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // 스크롤 컨텐츠
            Positioned.fill(
              child: Column(
                children: [
                  SizedBox(height: navHeight),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: 680.w),
                        child: Column(
                          children: [
                            SizedBox(height: 25.h),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                              child: AdSlider3(horizontalPadding: 10),
                            ),
                            SizedBox(height: 5.h),
                            MemberTypeSelector(
                              personalText: '개인회원',
                              businessText: '기업회원',
                              onSelectionChanged: (isPersonal) {
                                setState(() {
                                  _selectedMemberType = isPersonal
                                      ? MemberType.personal
                                      : MemberType.corporate;
                                });
                              },
                            ),
                            LoginForm(selectedMemberType: _selectedMemberType),
                            SizedBox(height: 25.h),
                            SnsLogin(selectedMemberType: _selectedMemberType),
                            SizedBox(height: 25.h),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 그라데이션 오버레이 (스크롤 시에만 표시)
            if (_isScrolled)
              Positioned(
                top: navHeight,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFEAB349).withOpacity(0.15),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // 네비게이션 바 (최상단에 덮어씌우기)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: TopNavigationBarNomalForm(
                title: "로그인",
                isScrolled: _isScrolled,
              ),
            ),
          ],
        ));
  }
}

class LoginForm extends StatefulWidget {
  final MemberType selectedMemberType;

  const LoginForm({Key? key, required this.selectedMemberType})
      : super(key: key);

  @override
  _LoginFormState createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _pwController = TextEditingController();
  final FocusNode _idFocusNode = FocusNode();
  final FocusNode _pwFocusNode = FocusNode();
  bool _isIdFocused = false;
  bool _isPwFocused = false;

  @override
  void initState() {
    super.initState();
    _idFocusNode.addListener(() {
      setState(() {
        _isIdFocused = _idFocusNode.hasFocus;
      });
    });
    _pwFocusNode.addListener(() {
      setState(() {
        _isPwFocused = _pwFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _idController.dispose();
    _pwController.dispose();
    _idFocusNode.dispose();
    _pwFocusNode.dispose();
    super.dispose();
  }

  // 로그인 요청 처리 함수
  Future<void> _login() async {
    final username = _idController.text;
    final password = _pwController.text;

    String loginEndpoint;

    if (widget.selectedMemberType == MemberType.personal) {
      loginEndpoint = '$baseUrl/login';
    } else {
      loginEndpoint = '$baseUrl/login/corp';
    }

    if (username.isEmpty || password.isEmpty) {
      _showErrorDialog("아이디와 비밀번호를 입력해주세요.");
      return;
    }

    print('Sending login request to $loginEndpoint with username: $username');

    try {
      final response = await http.post(
        Uri.parse(loginEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      print('Received response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['success'] == true) {
          print('로그인 성공');

          final prefs = await SharedPreferences.getInstance();
          if (widget.selectedMemberType == MemberType.personal) {
            final userId = responseData['user']['id']?.toString() ?? "-1";
            print('저장된 유저 ID: $userId');
            await prefs.setString('userId', userId);
            await prefs.setString('username', responseData['user']['username']);
            await prefs.setString(
                'currentUserType', 'user'); // 🔹 currentUserType 설정 추가
            await checkSubscription(userId); // ← ✅ 여기에 호출
            await _sendFCMTokenToServer('user', userId, '');
          } else {
            // 서버 응답은 "user" 키에 기업회원 데이터가 담겨 있음
            final corpId = responseData['user']['id']?.toString() ?? "-1";
            print('저장된 기업 ID: $corpId');
            await prefs.setString('corpId', corpId);
            await prefs.setString('corpname', responseData['user']['username']);
            await prefs.setString(
                'currentUserType', 'corp'); // 🔹 currentUserType 설정 추가
            // 로그인 시 바로 업체 정보도 SharedPreferences에 저장합니다.
            await prefs.setString(
                'businessName', responseData['user']['business_name'] ?? "");
            await prefs.setString(
                'address', responseData['user']['address'] ?? "");
            await prefs.setString('detailedAddress',
                responseData['user']['detailed_address'] ?? "");
            await _sendFCMTokenToServer('corp', '', corpId);
          }

          // 자동 로그인 플래그를 저장 (추가된 부분)
          await prefs.setBool('isLoggedIn', true);

          await _checkUserDataAndNavigate();
        }
        /* ───────── ② 로그인 실패(탈퇴‧삭제 계정 포함) ───────── */
        else {
          final code = (responseData['code'] ?? '') as String;

          if (code == 'ACCOUNT_HIDDEN') {
            _showErrorDialog('신고가 되어서 카드가 보이지 않습니다.\n자세한 문의는 문의사항을 이용해주세요.');
            return;
          }
          if (code == 'ACCOUNT_PENDING_DELETE') {
            _showErrorDialog('탈퇴 요청이 접수된 계정입니다.\n계정 삭제를 취소하려면\n고객센터에 문의해주세요');
            return;
          }
          if (code == 'ACCOUNT_DELETED') {
            _showErrorDialog('이미 삭제된 계정입니다.\n새로 가입해 주세요.');
            return;
          }

          _showErrorDialog(responseData['message'] ?? '로그인 실패');
        }
      } else {
        _showErrorDialog('서버 오류: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      print('❌ 예외 발생: $e');
      print('📌 Stack trace:\n$stackTrace');
      _showErrorDialog('로그인 요청 중 오류 발생');
    }
  }

  // ✅ FCM 토큰을 서버에 전송하는 함수 추가
  Future<void> _sendFCMTokenToServer(
      String userType, String userId, String corpId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fcmToken = prefs.getString('fcm_token');

      print('🔍 FCM 토큰: ${fcmToken?.substring(0, 20)}...');
      print('🔍 User Type: $userType');
      print('🔍 User ID: $userId');
      print('🔍 Corp ID: $corpId');

      if (fcmToken != null && fcmToken.isNotEmpty) {
        final url = '${AppConfig.apiBaseUrl}/fcm_token/register';
        print('🔍 요청 URL: $url');

        // ✅ 서버 파라미터에 맞게 수정
        final requestBody = {
          'target_type': userType, // 'user' 또는 'corp'
          'target_id': userType == 'user' ? userId : corpId, // 해당 ID
          'token': fcmToken, // FCM 토큰
          'device_id':
              'flutter_app_${userType == 'user' ? userId : corpId}', // 기기 구분용
        };
        print('🔍 요청 본문: ${jsonEncode(requestBody)}');

        final response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(requestBody),
        );

        print('🔍 응답 상태: ${response.statusCode}');
        print('🔍 응답 내용: ${response.body}');

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          if (responseData['success'] == true) {
            print('✅ FCM 토큰 서버 등록 성공');
          } else {
            print('❌ FCM 토큰 서버 등록 실패: ${responseData['message']}');
          }
        } else {
          print('❌ FCM 토큰 서버 등록 실패: ${response.statusCode}');
        }
      } else {
        print('❌ FCM 토큰이 없음 - SharedPreferences에서 fcm_token 확인 필요');
      }
    } catch (e) {
      print('❌ FCM 토큰 전송 실패: $e');
    }
  }

  // 유저 데이터 조회 및 페이지 이동 함수
  Future<void> _checkUserDataAndNavigate() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // ─────────────────────────────────────────────
      // 1) 기업 회원
      // ─────────────────────────────────────────────
      if (widget.selectedMemberType == MemberType.corporate) {
        final corpId = prefs.getString('corpId') ?? "-1";
        print("[기업] 데이터 조회 요청 - corpId: $corpId");

        final uri = Uri.parse('$baseUrl/corp-data?corpId=$corpId');
        final response = await http.get(uri).timeout(
              const Duration(seconds: 10),
              onTimeout: () => throw Exception("서버 응답 지연 - 타임아웃 발생"),
            );
        await checkSubscription(corpId); // ← ✅ 여기에 호출

        print("[기업] 상태 코드: ${response.statusCode}");
        print("[기업] 응답: ${response.body}");

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final hasCorpInfo = data['hasCorpinformation'] == true; // ← API 키 확인!

          if (!hasCorpInfo) {
            print("기업 정보 없음 → 입력 페이지로 이동");
            Navigator.of(context, rootNavigator: true).pushReplacement(
              MaterialPageRoute(
                  builder: (_) => CorpCareerImage(corpId: corpId)),
            );
            return; // ★ 더 실행하지 말고 즉시 종료
          }

          // 기업 정보가 이미 있으면 메인 컨테이너로
          print("기업 정보 있음 → 메인 컨테이너로 이동");
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const MainContainer(
                currentUserType: 'corp',
                initialIndex: 0, // 데일리 탭
              ),
            ),
          );
          return;
        }

        _showErrorDialog("기업 정보 조회 실패");
        return;
      }

      // ─────────────────────────────────────────────
      // 2) 개인 회원
      // ─────────────────────────────────────────────
      final userId = prefs.getString('userId') ?? "-1";
      print("[유저] 데이터 조회 요청 - userId: $userId");

      final uri = Uri.parse('$baseUrl/user-data?userId=$userId');
      final response = await http.get(uri).timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception("서버 응답 지연 - 타임아웃 발생"),
          );

      print("[유저] 상태 코드: ${response.statusCode}");
      print("[유저] 응답: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final hasCareer = data['hasCareer'] == true;
        final hasEducation = data['hasEducation'] == true;

        if (!hasCareer && !hasEducation) {
          print("경력·학력 정보 없음 → 입력 페이지로 이동");
          Navigator.of(context, rootNavigator: true).pushReplacement(
            MaterialPageRoute(builder: (_) => UserCareerImage(userId: userId)),
          );
          return;
        }

        print("경력 또는 학력 정보 있음 → 메인 컨테이너로 이동");
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const MainContainer(
              currentUserType: 'user',
              initialIndex: 0, // 데일리 탭
            ),
          ),
        );
        return;
      }

      _showErrorDialog("유저 정보 조회 실패");
    } catch (e) {
      print('데이터 조회 중 오류 발생: $e');
      _showErrorDialog("서버 응답 지연 또는 네트워크 오류 발생");
    }
  }

  Future<void> checkSubscription(String userId) async {
    final url = Uri.parse('$baseUrl/api/check_subscription?user_id=$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('hasSubscription', result['hasSubscription']);
      prefs.setString('subscriptionType', result['productId']);
    }
  }

  void _showErrorDialog(String message) {
    msgbox(
      context,
      '오류', // 제목
      message, // 메시지 본문
      true, // yesOnly = true → 확인 버튼만
      () {}, // 확인 버튼 누를 때 아무 동작 없음 (필수 전달)
    );
  }

  Widget _buildTextField(
      String hint,
      IconData iconData,
      TextEditingController controller,
      FocusNode focusNode, // ✅ 추가
      bool isFocused, // ✅ 추가
      {double bottom = 16}) {
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      child: TextField(
        controller: controller,
        focusNode: focusNode, // ✅ 연결
        obscureText: hint == '비밀번호',
        style: TextStyle(
            fontFamily: 'NotoSansKR', fontSize: 15.sp, color: Colors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: 'NotoSansKR',
            color: Color(0xFF929292),
            fontSize: 14.sp,
          ),
          prefixIcon: Icon(
            iconData,
            color: focusNode.hasFocus
                ? Color(0xFFEAB349)
                : const Color(0xFF929292),
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 10.h),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r), // ✅ 기본 상태 둥글게
            borderSide: const BorderSide(color: Color(0xFFCCCCCC)), // 연한 회색 테두리
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r), // ✅ 포커스 없는 상태도 둥글게
            borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.r), // ✅ 포커스 시에도 동일하게 둥글게
            borderSide: BorderSide(color: Color(0xFFEAB349)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40.w),
      child: Column(
        children: [
          SizedBox(height: 20.h),
          _buildTextField(
              '아이디', Icons.person, _idController, _idFocusNode, _isIdFocused),
          _buildTextField(
              '비밀번호', Icons.lock, _pwController, _pwFocusNode, _isPwFocused,
              bottom: 6),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFEAB349),
                padding: EdgeInsets.symmetric(vertical: 15.h),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              child: Text(
                '로그인',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 16.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FindAccountPage(),
                    ),
                  );
                },
                child: const Text(
                  '아이디/비밀번호 찾기',
                  style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    color: Color(0xFF929292),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const AccountActBtn(),
            ],
          ),
        ],
      ),
    );
  }
}

class MainPage extends StatelessWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('메인 페이지'),
      ),
      body: const Center(
        child: Text('로그인 성공! 메인 페이지입니다.'),
      ),
    );
  }
}

class SnsLogin extends StatefulWidget {
  final MemberType selectedMemberType;

  const SnsLogin({Key? key, required this.selectedMemberType})
      : super(key: key);

  @override
  _SnsLoginState createState() => _SnsLoginState();
}

class _SnsLoginState extends State<SnsLogin> {
  final NaverLoginService _naverLoginService = NaverLoginService();
  final KakaoLoginService _kakaoLoginService = KakaoLoginService();
  final GoogleLoginService _googleLoginService = GoogleLoginService();
  final AppleLoginService _appleLoginService = AppleLoginService();

  @override
  Widget build(BuildContext context) {
    final memberType =
        widget.selectedMemberType == MemberType.corporate ? 'corp' : 'user';

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 40.h,
          left: 0.w,
          right: 0.w,
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 40.h),
            height: 1.h,
            color: const Color(0xFF909090),
          ),
        ),
        Column(
          children: [
            SizedBox(height: 30.h), // 여백 확보

            Container(
              color: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 5.w),
              child: Text(
                '간편 로그인',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 15.sp,
                  color: Color(0xFF364135),
                ),
              ),
            ),
            SizedBox(height: 15.h),

            Column(
              children: [
                // ✅ Google 로그인 버튼
                snsLoginButton(
                  asset: 'assets/login_icon/google.svg',
                  text: 'Google로 시작하기',
                  backgroundColor: Color(0xFFF2F2F2),
                  textColor: Color(0xFF1F1F1F),
                  iconSize: 36.sp, // ← 원하는 크기로 설정
                  onPressed: () => _googleLoginService.loginWithGoogle(context,
                      memberType: memberType),
                ),

                SizedBox(height: 12.h),

                // ✅ Apple 로그인 버튼 - iOS에서만 표시
                if (Platform.isIOS) ...[
                  snsLoginButton(
                    asset: 'assets/login_icon/apple.svg',
                    text: 'Apple로 시작하기',
                    backgroundColor: Colors.black, // Apple 가이드라인: 검정색 배경
                    textColor: Colors.white, // Apple 가이드라인: 흰색 텍스트
                    iconSize: 44.sp, // ← 원하는 크기로 설정
                    onPressed: () => _appleLoginService.loginWithApple(context,
                        memberType: memberType),
                  ),
                  SizedBox(height: 12.h),
                ],

                snsLoginButton(
                  asset: 'assets/login_icon/kakao.svg',
                  text: '카카오로 시작하기',
                  backgroundColor: Color(0xFFFEE500),
                  textColor: Colors.black,
                  iconSize: 18.sp, // ← 원하는 크기로 설정
                  onPressed: () => _kakaoLoginService.loginWithKakao(context,
                      memberType: memberType),
                ),
                SizedBox(height: 12.h),

                snsLoginButton(
                  asset: 'assets/login_icon/naver.svg',
                  text: '네이버로 시작하기',
                  backgroundColor: Color(0xFF03C75A),
                  textColor: Colors.white,
                  iconSize: 18.sp, // ← 원하는 크기로 설정
                  onPressed: () => _naverLoginService.loginWithNaver(context,
                      memberType: memberType),
                ),
                // Bottom safe area padding for Android navigation bar
                SizedBox(
                  height: MediaQuery.of(context).viewPadding.bottom + 20,
                ),
              ],
            )
          ],
        ),
      ],
    );
  }
}
