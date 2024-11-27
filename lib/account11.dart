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
  bool _isCodeSent = false; // 인증 코드 전송 여부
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
      _controllers[field] = TextEditingController();
      debugPrint('컨트롤러 초기화: $field');
    }
  }

  // 필드별 서브 텍스트
  final Map<String, String> _placeholders = {
    '아이디': '8~16자 영문, 숫자, 특수문자',
    '암호': '6~16자 영문소문자, 숫자',
    '암호 확인': '동일한 비밀번호 입력',
    '이름': '이름 입력',
    '생년월일': 'YYYYMMDD (- 제외)',
    '업체명': '업체명을 입력해주세요',
    '사업자 번호': '사업자 등록번호 10자리 입력',
    '휴대전화': '- 제외하고 번호만 입력',
    '인증번호': '인증번호 4자리 입력',
    '주소': '클릭해서 주소 찾기',
    '상세주소': '상세주소 입력',
    '업체주소': '클릭해서 업체 주소 찾기',
    '대표이름': '업체 대표 이름 입력'
  };

// SMS 전송 버튼 클릭 시 실행
  Future<void> _sendSmsCode() async {
    final phoneNumber = _controllers['휴대전화']?.text.trim();

    // 전화번호가 입력되지 않았을 경우 에러 처리
    if (phoneNumber == null || phoneNumber.isEmpty) {
      _showSnackBar('휴대전화 번호를 입력해주세요.');
      return;
    }

    // 전화번호를 국제 표준 형식(E.164)으로 변환
    final formattedPhoneNumber =
        '+82${phoneNumber.startsWith('0') ? phoneNumber.substring(1) : phoneNumber}';

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formattedPhoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          _showSnackBar('자동 인증 완료');
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('인증 실패: ${e.code}, ${e.message}');
          _showSnackBar('인증 실패: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          setState(() {
            _verificationId = verificationId;
            _isCodeSent = true;
          });
          _showSnackBar('인증 코드가 전송되었습니다.');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('자동 인증 시간 초과: $verificationId');
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      _showSnackBar('SMS 전송 실패: $e');
    }
  }

  void _handleFirebaseError(FirebaseAuthException e) {
    logDebug("FirebaseAuthException 발생 - 코드: ${e.code}, 메시지: ${e.message}");
    String message;
    switch (e.code) {
      case 'invalid-phone-number':
        message = '휴대전화 번호가 잘못되었습니다.';
        break;
      case 'too-many-requests':
        message = '인증 요청이 너무 많습니다. 나중에 다시 시도하세요.';
        break;
      default:
        message = '알 수 없는 오류: ${e.message}';
        break;
    }
    _showSnackBar(message);
  }

  // 인증번호 확인 버튼 클릭 시 실행
  Future<void> _verifySmsCode() async {
    final smsCode = _smsCodeController.text.trim();
    logDebug("입력된 SMS 코드: $smsCode");
    logDebug("현재 verificationId: $_verificationId");

    if (_verificationId == null) {
      _showSnackBar('인증 코드가 전송되지 않았습니다. 다시 시도해주세요.');
      logDebug("verificationId가 null입니다.");
      return;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      logDebug("생성된 Credential: $credential");

      await FirebaseAuth.instance.signInWithCredential(credential);
      logDebug("SMS 인증 성공");
      _showSnackBar('휴대전화 인증 완료');
    } catch (e) {
      logDebug("SMS 인증 실패: $e");
      _showSnackBar('인증 실패: $e');
    }
  }

  // 스낵바 메시지 표시
  void _showSnackBar(String message) {
    logDebug("스낵바 메시지: $message");
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // 사업자 번호 확인 버튼 로직
  Future<void> _handleBusinessCheck() async {
    final controller = _controllers['사업자 번호'];

    debugPrint('사업자 번호 컨트롤러 상태: ${controller?.toString()}');
    debugPrint('입력된 값: ${controller?.text}');

    if (controller == null || controller.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('사업자 등록번호를 입력해주세요.')),
      );
      return;
    }

    final businessNumber = controller.text.trim();
    debugPrint('사업자 번호 입력값: $businessNumber');

    await checkBusinessRegistration(
      businessNumber: businessNumber,
      onSuccess: (message) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
      onError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      },
    );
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
    final allFieldsValid = _controllers.entries.every(
      (entry) =>
          entry.value.text.trim().isNotEmpty &&
          entry.value.text != _placeholders[entry.key], // placeholder와 다른지 확인
    );

    if (!allFieldsValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('모든 정보를 입력해주세요.')),
      );
      return;
    }

    Navigator.pushNamed(context, '/signup');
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
                      const TextEditCheck(
                          mainText: "성별",
                          domesticText: "남자",
                          overseasText: "여자"),
                      const TextEditCheck(
                          mainText: "국적",
                          domesticText: "국내",
                          overseasText: "외국인"),
                      TextEditBtn(
                        labelText: "휴대전화",
                        hintText: "- 제외하고 입력",
                        buttonText: "전송",
                        timer: 300,
                        guideText: "제한시간 내 입력해주세요.",
                        controller: _controllers['휴대전화'], // 컨트롤러 연결
                        onPressed: () async {
                          final phoneNumber = _controllers['휴대전화']?.text.trim();

                          // 전화번호 유효성 검사
                          if (phoneNumber == null || phoneNumber.isEmpty) {
                            _showSnackBar('휴대전화 번호를 입력해주세요.');
                            return;
                          }

                          // 전화번호 형식 검증 (한국 번호만 허용)
                          final regex = RegExp(r'^\d{9,11}$'); // 9~11자리 숫자만 허용
                          if (!regex.hasMatch(phoneNumber)) {
                            _showSnackBar('유효하지 않은 전화번호입니다. 숫자만 입력해주세요.');
                            return;
                          }

                          // 전화번호를 국제 표준 형식으로 변환
                          final formattedPhoneNumber =
                              '+82${phoneNumber.startsWith('0') ? phoneNumber.substring(1) : phoneNumber}';

                          try {
                            await FirebaseAuth.instance.verifyPhoneNumber(
                              phoneNumber: formattedPhoneNumber,
                              timeout: const Duration(seconds: 60),
                              verificationCompleted:
                                  (PhoneAuthCredential credential) async {
                                _showSnackBar('자동 인증 완료');
                              },
                              verificationFailed: (FirebaseAuthException e) {
                                _handleFirebaseError(e);
                              },
                              codeSent:
                                  (String verificationId, int? resendToken) {
                                setState(() {
                                  _verificationId = verificationId;
                                  _isCodeSent = true;
                                });
                                _showSnackBar('인증 코드가 전송되었습니다.');
                              },
                              codeAutoRetrievalTimeout:
                                  (String verificationId) {
                                debugPrint('자동 인증 시간 초과: $verificationId');
                                _verificationId = verificationId;
                              },
                            );
                          } catch (e) {
                            _showSnackBar('SMS 전송 실패: $e');
                          }
                        },
                      ),
                      // 인증번호 입력 필드 및 버튼 항상 노출
                      TextEditBtn(
                        labelText: "인증번호",
                        hintText: "인증번호를 입력하세요",
                        buttonText: "확인",
                        timer: 300,
                        guideText: "제한시간 내 입력해주세요.",
                        controller: _smsCodeController, // 인증번호 컨트롤러 연결
                        onPressed: () async {
                          final smsCode = _smsCodeController.text.trim();

                          if (smsCode.isEmpty) {
                            _showSnackBar("인증번호를 입력해주세요.");
                            return;
                          }

                          if (_verificationId == null) {
                            _showSnackBar("인증 코드가 전송되지 않았습니다. 다시 시도해주세요.");
                            return;
                          }

                          try {
                            final credential = PhoneAuthProvider.credential(
                              verificationId: _verificationId!,
                              smsCode: smsCode,
                            );

                            await FirebaseAuth.instance
                                .signInWithCredential(credential);
                            _showSnackBar("휴대전화 인증 완료");
                          } catch (e) {
                            _showSnackBar("인증 실패: $e");
                          }
                        },
                      ),
                      _buildAddressEditBtn('주소', '찾기'),
                    ],
                    if (!_isPersonal) ...[
                      _buildTextEdit('대표이름'),
                      _buildTextEdit('업체명'),
                      _buildTextEditBtn('사업자 번호', '확인',
                          onPressed: _handleBusinessCheck),
                      _buildAddressEditBtn('업체주소', '찾기')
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
  Widget _buildTextEdit(String label, {bool privacy = false, String? group}) {
    return TextEdit(
      mainText: label,
      subText: _placeholders[label] ?? '', // _placeholders에서 서브 텍스트 전달
      privacy: privacy,
      group: group,
      controller: _controllers[label],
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
