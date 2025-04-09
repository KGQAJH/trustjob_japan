import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/components/infomation_check.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/textedit_txt.dart';
import 'components/textedit_check.dart';
import 'components/textedit_btn.dart';
import 'components/member_select.dart';
import 'components/sns_btn.dart';
import 'api/corp_number_check.dart'; // 사업자 번호 체크 기능 호출
import 'api/address_search.dart'; // 주소 가져오기 api
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'signup.dart';
import 'account_corp.dart';
import 'package:shared_preferences/shared_preferences.dart';

void logDebug(String message) {
  debugPrint("[DEBUG] $message");
}

class AccountForm extends StatelessWidget {
  const AccountForm({super.key});

  @override
  Widget build(BuildContext context) {
    return const AccountScreen();
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  // 회원 유형 및 체크박스 상태
  bool _isPersonal = true;
  bool _allAgreed = false;
  bool _is15YearsOld = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;

  // Firebase SMS 인증 관련 상태
  String? _verificationId; // 인증 ID
  String? _selectedGender;
  String? _selectedNationality;
  final bool _isCodeSent = false; // 인증 코드 전송 여부
  final TextEditingController _smsCodeController =
      TextEditingController(); // 인증번호 입력 컨트롤러

  // 컨트롤러 관리
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _initializeFirebase();
  }

  Future<void> _initializeFirebase() async {
    try {
      logDebug("Firebase 초기화를 시작합니다...");
      await Firebase.initializeApp();
      logDebug("Firebase 초기화 성공");
    } catch (e) {
      logDebug("Firebase 초기화 실패: $e");
      _showSnackBar('Firebase 초기화 실패: $e');
    }
  }

  @override
  void dispose() {
    _controllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }

  // 컨트롤러 초기화
  void _initializeControllers() {
    for (final field in _placeholders.keys) {
      if (!_controllers.containsKey(field)) {
        _controllers[field] = TextEditingController();
        debugPrint('컨트롤러 초기화: $field');
      }
    }
  }

  // 필드별 서브 텍스트
  final Map<String, String> _placeholders = {
    '아이디': '8~16자 영문, 숫자, 특수문자',
    '암호': '6~16자 영문소문자, 숫자',
    '암호 확인': '동일한 비밀번호 입력',
    '이름': '이름 입력',
    '생년월일': 'YYYYMMDD (- 제외)',
    '휴대전화': '- 제외하고 번호만 입력',
    '인증번호': '인증번호 4자리 입력',
    '주소': '클릭해서 주소 찾기',
    '상세주소': '상세주소 입력',
  };

  final _phoneNumber = TextEditingController();
  final _authNumber = TextEditingController();

  // Firebase Auth
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 핸드폰 번호 인증 완료 여부
  bool? phoneVerify;

  // 코드 인증 완료 여부
  bool? codeVerify = false;

  // 인증 요청 ID
  String? _smsVerificationId;

  // SMS 인증번호 발송 및 확인
  void verifyPhoneNumber() async {
    // 휴대전화 값 가져오기
    final phoneNum = _controllers['휴대전화']?.text.trim() ?? '';

    if (phoneNum.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('휴대전화 번호를 입력하세요.')),
      );
      return;
    }

    // 국제 전화번호 형식으로 변환
    final formattedPhoneNum =
        phoneNum.startsWith('+') ? phoneNum : "+82${phoneNum.substring(1)}";

    // 유효성 검사
    if (!RegExp(r'^\+82\d{9,10}$').hasMatch(formattedPhoneNum)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('올바른 전화번호를 입력하세요.')),
      );
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhoneNum,
        timeout: const Duration(seconds: 60), // 인증 요청 타임아웃
        verificationCompleted: (PhoneAuthCredential credential) async {
          // 자동 인증 완료
          logDebug("자동 인증 완료: ${credential.smsCode}");
        },
        verificationFailed: (FirebaseAuthException e) {
          logDebug("인증 실패: ${e.message}");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('인증 실패: ${e.message}')),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _smsVerificationId = verificationId;
          });
          logDebug("SMS 발송 완료: verificationId = $verificationId");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('인증번호가 전송되었습니다.')),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          logDebug("SMS 인증 코드 자동 회수 시간 초과: $verificationId");
          setState(() {
            _smsVerificationId = verificationId;
          });
        },
      );
    } catch (e) {
      logDebug("Firebase 인증 오류: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('인증 요청 중 오류가 발생했습니다: $e')),
      );
    }
  }

  // 입력된 인증 번호를 사용해 인증 확인
  void verifyAuthCode() async {
    if (_smsVerificationId == null) {
      logDebug("인증 요청이 진행되지 않았습니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증 요청을 먼저 진행하세요.')),
      );
      return;
    }

    if (_authNumber.text.trim().isEmpty) {
      logDebug("인증 코드가 입력되지 않았습니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증 코드를 입력하세요.')),
      );
      return;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _smsVerificationId!, // 정상적으로 저장된 `verificationId` 사용
        smsCode: _authNumber.text.trim(), // 입력한 인증 코드 사용
      );

      // 인증 정보로 Firebase에 로그인 시도
      await _auth.signInWithCredential(credential);
      logDebug("인증 성공");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증이 완료되었습니다.')),
      );
      setState(() {
        codeVerify = true; // 인증 성공 상태 업데이트
      });
    } catch (e) {
      logDebug("인증 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증 실패. 인증번호를 다시 확인하세요.')),
      );
      setState(() {
        codeVerify = false; // 인증 실패 상태 업데이트
      });
    }
  }

  // 스낵바 메시지 표시
  void _showSnackBar(String message) {
    logDebug("스낵바 메시지: $message");
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // 체크박스 관련 업데이트
  void _updateAllCheckboxes(bool? value) {
    setState(() {
      final isChecked = value ?? false;
      _allAgreed = isChecked;
      _is15YearsOld = isChecked;
      _termsAgreed = isChecked;
      _privacyAgreed = isChecked;
    });
  }

  void _updateIndividualCheckboxes() {
    setState(() {
      _allAgreed = _is15YearsOld && _termsAgreed && _privacyAgreed;
    });
  }

  // 가입하기 버튼 클릭 시 공백 확인
  void _validateAndProceed() {
    // 디버깅: 입력된 모든 값 출력
    for (var entry in _controllers.entries) {
      debugPrint("필드: ${entry.key}, 값: '${entry.value.text}'");
    }

    // 필수 필드 정의
    final requiredFields = ['아이디', '암호', '주소', '상세주소'];

    // 회원 유형에 따른 추가 필드
    if (_isPersonal) {
      requiredFields.addAll(['이름', '생년월일', '휴대전화']);
    }

    // 누락된 필드 확인
    final missingFields = requiredFields
        .where(
          (field) => _controllers[field]?.text.trim().isEmpty ?? true,
        )
        .toList();

    if (missingFields.isNotEmpty) {
      for (final field in missingFields) {
        debugPrint("누락된 필드: $field");
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('모든 정보를 입력해주세요.')),
      );
      return;
    }

    // 회원 유형에 따른 데이터 생성
    final isPersonal = _isPersonal;
    final data = {
      if (isPersonal) ...{
        'username': _controllers['아이디']?.text.trim() ?? '',
        'password': _controllers['암호']?.text.trim() ?? '',
        'name': _controllers['이름']?.text.trim() ?? '',
        'birthdate': _controllers['생년월일']?.text.trim() ?? '',
        'phone': _controllers['휴대전화']?.text.trim() ?? '',
        'address': _controllers['주소']?.text.trim() ?? '',
        'detailedAddress': _controllers['상세주소']?.text.trim() ?? '',
        'gender': _selectedGender,
        'nationality': _selectedNationality,
      }
    };

    // 데이터 전송 후 페이지 전환
    _sendRegisterRequest(isPersonal, data);

    // 페이지 이동 추가 (signup.dart로)
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SignUpScreen(), // signup.dart에 구현된 페이지로 이동
      ),
    );
  }

  // 유저 ID 저장 함수
  Future<void> _saveUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', userId);
    print("유저 ID 저장 완료: $userId");
  }

// 저장된 유저 ID 확인
  Future<void> _checkStoredUserId() async {
    final prefs = await SharedPreferences.getInstance();
    print("현재 저장된 유저 ID: ${prefs.getString('userId')}");
  }

  Future<void> _sendRegisterRequest(
      bool isPersonal, Map<String, dynamic> data) async {
    final apiUrl = 'http://43.203.226.194:3000/register';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'isPersonal': isPersonal,
          'data': data,
        }),
      );

      if (response.statusCode == 201) {
        final responseBody = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseBody['message'])),
        );
        debugPrint("회원가입 성공: ${responseBody['message']}");

        // 서버에서 반환된 userId 저장
        final userId = responseBody['id'];
        await _saveUserId(userId.toString());
        print("회원가입 후 유저 ID 저장 완료: $userId");

        // 회원가입 성공 시 SignUpScreen으로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SignUpScreen(),
          ),
        );
      } else {
        final error = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('회원가입 실패: ${error['message']}')),
        );
        debugPrint("회원가입 실패: ${error['message']}");
      }
    } catch (e) {
      debugPrint("서버 요청 실패: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('서버 요청 실패: $e')),
      );
    }
  }

  Widget _buildToggleButton(
    String label,
    String value,
    String? selectedValue,
    ValueChanged<String> onTap,
  ) {
    final bool isSelected = selectedValue == value;

    return Container(
      width: 80,
      height: 36,
      margin: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: () => onTap(value),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? Colors.purple : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isSelected ? Colors.white : Colors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "회원가입"),
          MemberTypeSelector(
            personalText: '개인회원',
            businessText: '기업회원',
            onSelectionChanged: (isPersonal) {
              setState(() {
                _isPersonal = isPersonal;
              });
              if (!isPersonal) {
                // 기업회원 선택 시 aa.dart 페이지로 이동
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountCorpForm(),
                  ),
                );
              }
            },
            horizontalPadding: 0,
            buttonMargin: 0,
            verticalPadding: 0,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 0),
                child: Column(
                  children: [
                    Container(
                      color: Colors.white,
                      child: const Column(
                        children: [
                          SizedBox(height: 10),
                          SnsBtn(
                            mainText: "간편 회원가입",
                            snsButtons: [
                              {
                                'icon': 'assets/icon_img/login/naver.svg',
                                'text': '네이버',
                                'onPressed': _handleNaverLogin,
                              },
                              {
                                'icon': 'assets/icon_img/login/kakao.svg',
                                'text': '카카오',
                                'onPressed': _handleKakaoLogin,
                              },
                              {
                                'icon': 'assets/icon_img/login/google.svg',
                                'text': '구글',
                                'onPressed': _handleGoogleLogin,
                              },
                              {
                                'icon': 'assets/icon_img/login/apple.svg',
                                'text': '애플',
                                'onPressed': _handleAppleLogin,
                              },
                            ],
                          ),
                          SizedBox(height: 10),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    _buildTextEdit('아이디'),
                    _buildTextEdit('암호', privacy: true, group: "main"),
                    _buildTextEdit('암호 확인', privacy: true, group: "sub"),
                    const SizedBox(height: 30),
                    if (_isPersonal) ...[
                      _buildTextEdit('이름'),
                      _buildTextEdit('생년월일'),
                      const SizedBox(height: 10),

                      /// 성별 선택 버튼
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text('성별',
                              style:
                                  TextStyle(fontSize: 16, color: Colors.black)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center, // ✅ 가운데 정렬
                            children: [
                              _buildToggleButton('남자', 'male', _selectedGender,
                                  (val) {
                                setState(() => _selectedGender = val);
                              }),
                              _buildToggleButton(
                                  '여자', 'female', _selectedGender, (val) {
                                setState(() => _selectedGender = val);
                              }),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      /// 국적 선택 버튼
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text('국적',
                              style:
                                  TextStyle(fontSize: 16, color: Colors.black)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.center, // ✅ 가운데 정렬
                            children: [
                              _buildToggleButton(
                                  '국내', 'domestic', _selectedNationality,
                                  (val) {
                                setState(() => _selectedNationality = val);
                              }),
                              _buildToggleButton(
                                  '외국인', 'foreigner', _selectedNationality,
                                  (val) {
                                setState(() => _selectedNationality = val);
                              }),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextEditBtn(
                        labelText: "휴대전화", // 필수 매개변수 추가
                        hintText: "- 제외하고 입력",
                        buttonText: "요청",
                        onPressed: verifyPhoneNumber, // 함수 연결
                        guideText: "제한시간 내 입력해주세요.",
                        timer: 300, // 300초 타이머
                        controller: _controllers['휴대전화'], // 컨트롤러 연결
                      ),
                      // 인증번호 입력 필드 및 버튼 항상 노출
                      TextEditBtn(
                        labelText: "인증번호",
                        hintText: "인증번호를 입력하세요",
                        buttonText: "확인",
                        onPressed: verifyAuthCode, // 함수 연결
                        timer: 300,
                        guideText: "제한시간 내 입력해주세요.",
                        controller: _authNumber, // 올바른 컨트롤러 연결
                      ),
                      _buildAddressEditBtn('주소', '찾기'),
                    ],
                    _buildTextEdit('상세주소'),
                    const SizedBox(height: 30),
                    GuideCheck(
                      isRequired: false,
                      label:
                          "필수동의 항목, 개인정보 수집, 이용동의(선택), 광고성 정보 수신(선택)에 모두 동의합니다.",
                      fontsize: 15,
                      bold: true,
                      onChecked: _updateAllCheckboxes,
                      isChecked: _allAgreed,
                    ),
                    GuideCheck(
                      isRequired: true,
                      label: "만 15세 이상입니다",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _is15YearsOld = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _is15YearsOld,
                    ),
                    GuideCheck(
                      isRequired: true,
                      label: "이용약관 동의",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _termsAgreed = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _termsAgreed,
                    ),
                    GuideCheck(
                      isRequired: true,
                      label: "개인정보 수집 및 이용 동의",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _privacyAgreed = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _privacyAgreed,
                    ),
                    GuideCheck(
                      isRequired: false,
                      label: "[선택] 개인정보 수집 및 이용 동의",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _privacyAgreed = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _privacyAgreed,
                    ),
                    GuideCheck(
                      isRequired: false,
                      label: "[선택] 광고성 정보 이메일 수신 동의",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _privacyAgreed = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _privacyAgreed,
                    ),
                    GuideCheck(
                      isRequired: false,
                      label: "[선택] 광고성 정보 SMS 수신 동의",
                      fontsize: 13,
                      bold: false,
                      guide: true,
                      onChecked: (value) {
                        setState(() {
                          _privacyAgreed = value ?? false;
                          _updateIndividualCheckboxes();
                        });
                      },
                      isChecked: _privacyAgreed,
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      child: ElevatedButton(
                        onPressed: _validateAndProceed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7851A9),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero),
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text(
                          '가입하기',
                          style: TextStyle(
                            fontFamily: 'NotoSans',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TextEdit 생성
  Widget _buildTextEdit(String label,
      {bool privacy = false,
      String? group,
      TextEditingController? controller}) {
    return TextEdit(
      mainText: label,
      subText: _placeholders[label] ?? '', // _placeholders에서 서브 텍스트 전달
      privacy: privacy,
      group: group,
      controller: controller ?? _controllers[label], // 잘못된 경우를 대비한 fallback
    );
  }

  // TextEditBtn 생성
  Widget _buildTextEditBtn(String label, String buttonText,
      {VoidCallback? onPressed}) {
    final controller = _controllers[label]; // 정확한 컨트롤러 가져오기
    if (controller == null) {
      debugPrint('컨트롤러가 초기화되지 않았습니다: $label');
    }

    return TextEditBtn(
      labelText: label,
      hintText: _placeholders[label] ?? '',
      buttonText: buttonText,
      controller: controller, // 컨트롤러 전달
      onPressed: onPressed,
    );
  }

// TextEditBtn 생성 - 주소 전용
  Widget _buildAddressEditBtn(String label, String buttonText) {
    return TextEditBtn(
      labelText: label,
      hintText: _placeholders[label] ?? '', // _placeholders에서 서브 텍스트 전달
      buttonText: buttonText,
      controller: _controllers[label],
      onPressed: () => _openAddressSearch(label), // 주소 검색 화면 열기
    );
  }

// 주소 검색 화면 열기
  void _openAddressSearch(String label) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddressSearchScreen(
          onAddressSelected: (selectedAddress) {
            setState(() {
              _controllers[label]?.text = selectedAddress; // 선택된 주소 반영
            });
          },
        ),
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}

// SNS 로그인 API 연결
void _handleNaverLogin() {
  print('네이버 로그인 API 호출');
}

void _handleKakaoLogin() {
  print('카카오 로그인 API 호출');
}

void _handleGoogleLogin() {
  print('구글 로그인 API 호출');
}

void _handleAppleLogin() {
  print('애플 로그인 API 호출');
}
