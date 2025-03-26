import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/components/infomation_check.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/textedit_txt.dart';
import 'components/textedit_check.dart';
import 'components/textedit_btn.dart';
import 'components/sns_btn.dart';
import 'api/address_search.dart'; // 주소 가져오기 api
import 'package:http/http.dart' as http;
import 'signup.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [애플 로그인 전용] 개인회원 가입 화면
class AccountSnsFormApple extends StatelessWidget {
  const AccountSnsFormApple({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const AccountAppleScreen();
  }
}

class AccountAppleScreen extends StatefulWidget {
  const AccountAppleScreen({Key? key}) : super(key: key);

  @override
  State<AccountAppleScreen> createState() => _AccountAppleScreenState();
}

class _AccountAppleScreenState extends State<AccountAppleScreen> {
  // 약관 동의 상태
  bool _allAgreed = false;
  bool _is15YearsOld = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;
  String? _appleUid;

  // 컨트롤러 관리 (이메일, 이름, 생년월일, 주소, 상세주소 등)
  final Map<String, TextEditingController> _controllers = {
    '이메일': TextEditingController(),
    '이름': TextEditingController(),
    '생년월일': TextEditingController(),
    '주소': TextEditingController(),
    '상세주소': TextEditingController(),
  };
  // 필드별 서브 텍스트
  final Map<String, String> _placeholders = {
    '이메일': '애플 이메일',
    '이름': '이름 입력',
    '생년월일': 'YYYYMMDD (- 제외)',
    '주소': '클릭해서 주소 찾기',
    '상세주소': '상세주소 입력',
  };

  @override
  void initState() {
    super.initState();
    _loadAppleArgumentsIfExists();
  }

  /// 라우트 arguments에서 appleEmail, appleDisplayName, appleUid 등을 꺼내 세팅
  void _loadAppleArgumentsIfExists() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      debugPrint('가입 폼 들어온 arguments: $args');

      if (args is Map) {
        final appleEmail = args['appleEmail'] as String?;
        final appleDisplayName = args['appleDisplayName'] as String?;
        final appleUid = args['appleUid'] as String?;

        // 이메일, 이름 필드에 설정
        if (appleEmail != null && appleEmail.isNotEmpty) {
          _controllers['이메일']?.text = appleEmail;
        }
        if (appleDisplayName != null && appleDisplayName.isNotEmpty) {
          _controllers['이름']?.text = appleDisplayName;
        }
        // userIdentifier(appleUid) 저장
        if (appleUid != null && appleUid.isNotEmpty) {
          _appleUid = appleUid;
          debugPrint('받은 appleUid: $_appleUid');
        }
      }
    });
  }

  @override
  void dispose() {
    // 페이지 제거 시 컨트롤러 해제
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // 가입하기 버튼 클릭 시 필수필드 검증
  void _validateAndProceed() {
    final requiredFields = ['이름', '생년월일', '주소', '상세주소'];

    // 누락된 필드 체크
    final missingFields = requiredFields
        .where((field) => _controllers[field]?.text.trim().isEmpty ?? true)
        .toList();

    if (missingFields.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('모든 정보를 입력해주세요.')),
      );
      return;
    }

    // 서버 전송용 데이터
    final data = {
      'email': _controllers['이메일']?.text.trim() ?? '',
      'name': _controllers['이름']?.text.trim() ?? '',
      'birthdate': _controllers['생년월일']?.text.trim() ?? '',
      'address': _controllers['주소']?.text.trim() ?? '',
      'detailedAddress': _controllers['상세주소']?.text.trim() ?? '',
      'appleUid': _appleUid ?? '', // 여기서 ''가 아닌 실제 값이 들어가야 함
    };

    _sendRegisterRequest(data);

    // 가입 완료 후 페이지 이동 (예시: SignUpScreen)
    // 실제로는 학력/경력 입력 페이지나 메인 페이지 등
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SignUpScreen(),
      ),
    );
  }

  // 서버에 가입 데이터 전송
  Future<void> _sendRegisterRequest(Map<String, dynamic> data) async {
    debugPrint('최종 가입 요청 data: $data');

    final apiUrl = 'http://43.203.226.194:3000/login_apple/register_apple_user';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        final responseBody = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseBody['message'] ?? '가입 성공')),
        );

        // userId 저장
        final userId = responseBody['id'];
        if (userId != null) {
          await _saveUserId(userId.toString());
        }
      } else {
        final error = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('회원가입 실패: ${error['message']}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('서버 요청 실패: $e')),
      );
    }
  }

  Future<void> _saveUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', userId);
    debugPrint("유저 ID 저장 완료: $userId");
  }

  // -----------------------------
  // 약관 동의 관련 함수들
  // -----------------------------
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          // 상단 타이틀 "애플 회원가입"
          const TopNavigationBarNomalForm(title: "애플 회원가입"),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    // (1) 이메일
                    _buildTextEdit('이메일'),

                    // (2) 이름
                    _buildTextEdit('이름'),

                    // (3) 생년월일
                    _buildTextEdit('생년월일'),

                    // (4) 성별/국적 (예시)
                    const TextEditCheck(
                      mainText: "성별",
                      domesticText: "남자",
                      overseasText: "여자",
                    ),
                    const TextEditCheck(
                      mainText: "국적",
                      domesticText: "국내",
                      overseasText: "외국인",
                    ),

                    // (5) 주소
                    _buildAddressEditBtn('주소', '찾기'),

                    // (6) 상세주소
                    _buildTextEdit('상세주소'),
                    const SizedBox(height: 30),

                    // 약관 동의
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

                    const SizedBox(height: 20),

                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      child: ElevatedButton(
                        onPressed: _validateAndProceed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7851A9),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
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
      subText: _placeholders[label] ?? '',
      privacy: privacy,
      group: group,
      controller: _controllers[label],
    );
  }

  // 주소 검색 버튼
  Widget _buildAddressEditBtn(String label, String buttonText) {
    return TextEditBtn(
      labelText: label,
      hintText: _placeholders[label] ?? '',
      buttonText: buttonText,
      controller: _controllers[label],
      onPressed: () => _openAddressSearch(label),
    );
  }

  void _openAddressSearch(String label) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddressSearchScreen(
          onAddressSelected: (selectedAddress) {
            setState(() {
              _controllers[label]?.text = selectedAddress;
            });
          },
        ),
      ),
    );
  }
}

/// 상단 공백 영역
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
