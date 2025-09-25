import 'dart:convert';

import 'package:flutter/material.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/textedit_txt.dart';
import '../components/textedit_check.dart';
import '../components/textedit_btn.dart';
import '../components/member_select_corp.dart';
import '../components/sns_btn.dart';
import '../api/corp_number_check.dart'; // 사업자 번호 체크 기능 호출
import '../api/address_search.dart'; // 주소 가져오기 api
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import '../signup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/components/infomation_check.dart' hide AccountForm;
import 'package:trustjob/none_used/account(%EB%A6%AC%EB%89%B4%EC%96%BC%EC%A0%84).dart'
    as account;

/// 디버그 메시지 로깅 (필요 없다면 제거 가능)
void logDebug(String message) {
  debugPrint("[DEBUG] $message");
}

/// 기업 회원가입 메인 위젯
class AccountCorpForm extends StatelessWidget {
  const AccountCorpForm({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const AccountCorpScreen();
  }
}

/// 실제 기업 회원가입 페이지 State
class AccountCorpScreen extends StatefulWidget {
  const AccountCorpScreen({Key? key}) : super(key: key);

  @override
  State<AccountCorpScreen> createState() => _AccountCorpScreenState();
}

class _AccountCorpScreenState extends State<AccountCorpScreen> {
  // 약관 동의 체크박스 상태
  bool _isPersonal = false;
  bool _allAgreed = false;
  bool _is15YearsOld = false;
  bool _termsAgreed = false;
  bool _privacyAgreed = false;

  // 텍스트필드 컨트롤러
  final Map<String, TextEditingController> _controllers = {};

  // 필드별 힌트/placeholder
  final Map<String, String> _placeholders = {
    '아이디': '8~16자 영문, 숫자, 특수문자',
    '암호': '6~16자 영문소문자, 숫자',
    '암호 확인': '동일한 비밀번호 입력',
    '업체명': '업체명을 입력해주세요',
    '사업자 번호': '사업자 등록번호 10자리 입력',
    '업체주소': '클릭해서 업체 주소 찾기',
    '상세주소': '상세주소 입력',
    '대표이름': '업체 대표 이름 입력',
    '대표번호': '업체 대표 전화번호 입력',
  };

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  /// 각 필드에 대응하는 컨트롤러 초기화
  void _initializeControllers() {
    for (final field in _placeholders.keys) {
      _controllers[field] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// 스낵바 메시지 표시
  void _showSnackBar(String message) {
    logDebug("스낵바 메시지: $message");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// 사업자 번호 확인 버튼 로직
  Future<void> _handleBusinessCheck() async {
    final controller = _controllers['사업자 번호'];
    if (controller == null || controller.text.trim().isEmpty) {
      _showSnackBar('사업자 등록번호를 입력해주세요.');
      return;
    }

    final businessNumber = controller.text.trim();
    logDebug('사업자 번호 입력값: $businessNumber');

    await checkBusinessRegistration(
      businessNumber: businessNumber,
      onSuccess: (message) {
        _showSnackBar(message);
      },
      onError: (error) {
        _showSnackBar(error);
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

  /// 개별 체크박스 선택 시 전체 체크 여부 동기화
  void _updateIndividualCheckboxes() {
    setState(() {
      _allAgreed = _is15YearsOld && _termsAgreed && _privacyAgreed;
    });
  }

  /// 가입하기 버튼 클릭 시: 필수값 검증 후 서버 전송
  void _validateAndProceed() {
    // 필수 필드
    final requiredFields = [
      '아이디',
      '암호',
      '암호 확인',
      '업체명',
      '사업자 번호',
      '대표이름',
      '대표번호',
      '업체주소',
      '상세주소',
    ];

    // 누락된 필드 체크
    final missingFields = requiredFields
        .where((field) => _controllers[field]?.text.trim().isEmpty ?? true)
        .toList();

    if (missingFields.isNotEmpty) {
      _showSnackBar('모든 정보를 입력해주세요.');
      return;
    }

    // 비밀번호 확인
    final password = _controllers['암호']?.text.trim() ?? '';
    final passwordConfirm = _controllers['암호 확인']?.text.trim() ?? '';
    if (password != passwordConfirm) {
      _showSnackBar('암호와 암호 확인이 일치하지 않습니다.');
      return;
    }

    // JSON 데이터 구성
    final data = {
      'username': _controllers['아이디']?.text.trim() ?? '',
      'password': password,
      'businessName': _controllers['업체명']?.text.trim() ?? '',
      'businessNumber': _controllers['사업자 번호']?.text.trim() ?? '',
      'representativeName': _controllers['대표이름']?.text.trim() ?? '',
      'companyphonenumber': _controllers['대표번호']?.text.trim() ?? '',
      'address': _controllers['업체주소']?.text.trim() ?? '',
      'detailedAddress': _controllers['상세주소']?.text.trim() ?? '',
    };

    // 서버 전송
    _sendRegisterRequest(data);

    // 페이지 이동 추가 (signup.dart로)
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SignUpScreen(), // signup.dart에 구현된 페이지로 이동
      ),
    );
  }

  /// 서버 요청: /register-company
  Future<void> _sendRegisterRequest(Map<String, dynamic> data) async {
    const apiUrl = 'http://15.165.253.125:3000/register-company';

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        final responseBody = jsonDecode(response.body);
        _showSnackBar(responseBody['message']);
        logDebug("회원가입 성공: ${responseBody['message']}");

        // 서버에서 반환된 corpId 저장
        final corpId = responseBody['id'];
        await _savecorpId(corpId.toString());
        logDebug("기업 회원가입 후 저장된 corpId: $corpId");

        // 업체명, 주소, 상세주소를 SharedPreferences에 저장 (추가)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'businessName', _controllers['업체명']?.text.trim() ?? '');
        await prefs.setString(
            'address', _controllers['업체주소']?.text.trim() ?? '');
        await prefs.setString(
            'detailedAddress', _controllers['상세주소']?.text.trim() ?? '');
        print(
            "저장된 업체정보: ${prefs.getString('businessName')}, ${prefs.getString('address')}, ${prefs.getString('detailedAddress')}");

        // 가입 완료 후 다음 화면 이동 (예: SignUpScreen)
        logDebug("Navigating to SignUpScreen...");
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SignUpScreen(),
          ),
        );
      } else {
        final error = jsonDecode(response.body);
        _showSnackBar('회원가입 실패: ${error['message']}');
        logDebug("회원가입 실패: ${error['message']}");
      }
    } catch (e) {
      logDebug("서버 요청 실패: $e");
      _showSnackBar('서버 요청 실패: $e');
    }
  }

  // 유저 ID 저장 함수
  Future<void> _savecorpId(String corpId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('corpId', corpId);
    print("유저 ID 저장 완료: $corpId");
  }

// 저장된 유저 ID 확인
  Future<void> _checkStoredUserId() async {
    final prefs = await SharedPreferences.getInstance();
    print("현재 저장된 유저 ID: ${prefs.getString('corpId')}");
  }

  /// 주소 검색 화면 열기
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

  /// TextEditBtn (버튼 있는 TextField) 생성
  Widget _buildTextEditBtn(String label, String buttonText,
      {VoidCallback? onPressed}) {
    return TextEditBtn(
      labelText: label,
      hintText: _placeholders[label] ?? '',
      buttonText: buttonText,
      controller: _controllers[label],
      onPressed: onPressed,
    );
  }

  /// 주소 검색용 TextEditBtn
  Widget _buildAddressEditBtn(String label, String buttonText) {
    return TextEditBtn(
      labelText: label,
      hintText: _placeholders[label] ?? '',
      buttonText: buttonText,
      controller: _controllers[label],
      onPressed: () => _openAddressSearch(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 네비게이션 바 (타이틀)
          const TopNavigationBarNomalForm(title: "회원가입"),
          // 메인 컨텐츠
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
                    builder: (context) => account.AccountForm(), // prefix 사용
                  ),
                );
              } else {
                // 기업회원 선택 시: 기업회원 페이지로 이동
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => account.AccountForm(), // prefix 사용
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
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    // 아이디, 암호, 암호 확인
                    _buildTextEdit('아이디'),
                    _buildTextEdit('암호', privacy: true, group: "main"),
                    _buildTextEdit('암호 확인', privacy: true, group: "sub"),
                    const SizedBox(height: 20),

                    // 업체(기업) 정보
                    _buildTextEdit('대표이름'),
                    _buildTextEdit('업체명'),
                    _buildTextEdit('대표번호'),
                    _buildTextEditBtn('사업자 번호', '확인',
                        onPressed: _handleBusinessCheck),
                    _buildAddressEditBtn('업체주소', '찾기'),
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
                        _is15YearsOld = value ?? false;
                        _updateIndividualCheckboxes();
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
                        _termsAgreed = value ?? false;
                        _updateIndividualCheckboxes();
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
                        _privacyAgreed = value ?? false;
                        _updateIndividualCheckboxes();
                      },
                      isChecked: _privacyAgreed,
                    ),
                    // 선택 동의 항목 (필요시 유지)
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
                    const SizedBox(height: 20),

                    // 가입하기 버튼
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
}

/// 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
