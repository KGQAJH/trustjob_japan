import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:trustjob/components/infomation_check.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/textedit_txt.dart';
import '../../components/textedit_check.dart';
import '../../components/textedit_btn.dart';
import '../../components/sns_btn.dart';
import '../../api/address_search.dart'; // 주소 가져오기 api
import 'package:http/http.dart' as http;
import '../../account/sns/signup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_config.dart'; // ✅ 환경 설정 import

/// [구글 로그인 전용] 개인회원 가입 화면
class AccountSnsFormKakao extends StatelessWidget {
  const AccountSnsFormKakao({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const AccountGoogleScreen();
  }
}

class AccountGoogleScreen extends StatefulWidget {
  const AccountGoogleScreen({Key? key}) : super(key: key);

  @override
  State<AccountGoogleScreen> createState() => _AccountGoogleScreenState();
}

class _AccountGoogleScreenState extends State<AccountGoogleScreen> {
  // 약관 동의 상태
  bool _allAgreed = false;
  bool _is15YearsOld = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;

  String? _selectedGender;
  String? _selectedNationality;

  // 컨트롤러 관리 (이메일, 이름, 생년월일, 주소, 상세주소 등)
  final Map<String, TextEditingController> _controllers = {
    '이메일': TextEditingController(), // ★ 이메일 필드 추가
    '이름': TextEditingController(),
    '생년월일': TextEditingController(),
    '휴대전화': TextEditingController(),
    '주소': TextEditingController(),
    '상세주소': TextEditingController(),
  };

  // 필드별 서브 텍스트
  final Map<String, String> _placeholders = {
    '이메일': '카카오 이메일',
    '이름': '이름 입력',
    '생년월일': 'YYYYMMDD (- 제외)',
    '휴대전화': '- 제외하고 번호만 입력',
    '주소': '클릭해서 주소 찾기',
    '상세주소': '상세주소 입력',
  };

  @override
  void initState() {
    super.initState();
    _loadKakaoInfoIfExists();
  }

  /// 라우트 arguments에서 카카오 로그인 정보가 넘어온 경우 자동 적용
  void _loadKakaoInfoIfExists() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map) {
        debugPrint('========================================');
        debugPrint('🟡 [카카오 회원가입] 전달받은 정보:');
        debugPrint('args: $args');
        debugPrint('========================================');

        // 이메일
        final email = args['email'] as String?;
        if (email != null && email.isNotEmpty) {
          _controllers['이메일']?.text = email;
        }

        // 이름 (실명 우선, 없으면 닉네임)
        final name = args['name'] as String?;
        if (name != null && name.isNotEmpty) {
          _controllers['이름']?.text = name;
        } else {
          final displayName = args['googleDisplayName'] as String?;
          if (displayName != null && displayName.isNotEmpty) {
            _controllers['이름']?.text = displayName;
          }
        }

        // 생년월일 (birthyear + birthday 조합)
        final birthyear = args['birthyear'] as String?;
        final birthday = args['birthday'] as String?; // MMDD 형식
        if (birthyear != null && birthyear.isNotEmpty) {
          if (birthday != null && birthday.isNotEmpty) {
            // YYYYMMDD 형식으로 조합
            _controllers['생년월일']?.text = '$birthyear$birthday';
          } else {
            _controllers['생년월일']?.text = birthyear;
          }
        }

        // 성별 ('male' -> '0', 'female' -> '1')
        final gender = args['gender'] as String?;
        if (gender != null && gender.isNotEmpty) {
          setState(() {
            if (gender.toLowerCase() == 'male') {
              _selectedGender = '0';
            } else if (gender.toLowerCase() == 'female') {
              _selectedGender = '1';
            }
          });
        }

        // 휴대전화 (국가코드 제거 및 하이픈 제거)
        final phone = args['phone'] as String?;
        if (phone != null && phone.isNotEmpty) {
          // +82 10-1234-5678 형식에서 01012345678 형식으로 변환
          String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
          if (cleanPhone.startsWith('82')) {
            cleanPhone = '0${cleanPhone.substring(2)}';
          }
          _controllers['휴대전화']?.text = cleanPhone;
        }

        setState(() {}); // UI 업데이트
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

  // 약관 관련 체크박스 제어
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

  // 가입하기 버튼 클릭 시 필수필드 검증
  void _validateAndProceed() {
    // ★ 이메일도 포함
    final requiredFields = ['이메일', '이름', '생년월일', '주소'];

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

    // 0) 라우트에서 전달된 카카오 정보
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    final String kakaoId = args?['snsId']?.toString() ?? '';
    final String kakaoNickname = args?['googleDisplayName'] ?? '';

    // 1) 서버 전송용 데이터
    final data = {
      'kakaoId': kakaoId, // ✅ 필수
      'nickname': kakaoNickname, // ✅ 필수

      'email': _controllers['이메일']?.text.trim() ?? '',
      'name': _controllers['이름']?.text.trim() ?? '',
      'birthdate': _controllers['생년월일']?.text.trim() ?? '',
      'phone': _controllers['휴대전화']?.text.trim() ?? '',
      'address': _controllers['주소']?.text.trim() ?? '',
      'detailedAddress': _controllers['상세주소']?.text.trim() ?? '',
      'gender': _selectedGender, // ★ 추가
      'nationality': _selectedNationality, // ★ 추가
      // 필요 시 googleUid, googleAccessToken 등도 포함 가능
    };

    _sendRegisterRequest(data);

    // 가입 완료 후 페이지 이동 (임의 예시: signup.dart)
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SignUpScreen(),
      ),
    );
  }

  // 서버에 가입 데이터 전송
  Future<void> _sendRegisterRequest(Map<String, dynamic> data) async {
    // AppConfig에서 API 서버 주소 가져오기
    final apiUrl = '${AppConfig.apiBaseUrl}/login_kakao/register_kakao_user';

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
            color: isSelected ? Colors.black : Colors.white,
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
          const SizedBox(height: 30),
          const TopNavigationBarNomalForm(title: "카카오 회원가입"),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    // (0) 이메일
                    _buildTextEdit('이메일'),

                    // (1) 이름
                    _buildTextEdit('이름'),

                    // (2) 생년월일
                    _buildTextEdit('생년월일'),

                    // (3) 성별 / 국적 등 필요한 항목 있으면 추가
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
                            _buildToggleButton('남자', '0', _selectedGender,
                                (val) {
                              setState(() => _selectedGender = val);
                            }),
                            _buildToggleButton('여자', '1', _selectedGender,
                                (val) {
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
                            _buildToggleButton('국내', '0', _selectedNationality,
                                (val) {
                              setState(() => _selectedNationality = val);
                            }),
                            _buildToggleButton('외국인', '1', _selectedNationality,
                                (val) {
                              setState(() => _selectedNationality = val);
                            }),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // (4) 휴대전화
                    _buildTextEdit('휴대전화'),
                    // (4) 주소
                    _buildAddressEditBtn('주소', '찾기'),

                    // (5) 상세주소
                    _buildTextEdit('상세주소'),
                    const SizedBox(height: 30),

                    // (필요하면) 약관 동의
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

                    // 선택 항목은 필요 시 추가
                    const SizedBox(height: 20),

                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      child: ElevatedButton(
                        onPressed: _validateAndProceed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color.fromARGB(255, 0, 0, 0),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text(
                          '가입하기',
                          style: TextStyle(
                            fontFamily: 'NotoSansKR',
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
