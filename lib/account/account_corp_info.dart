import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/top_nv_account.dart';
import '../components/animated_text_lines.dart';
import '../components/popup/popup_address.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async'; // ✅ Timer 클래스가 여기 정의됨
import 'package:http/http.dart' as http;
import '../components/popup/msgbox.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'account_fold_scope.dart';

class AccountCorpInfo extends StatefulWidget {
  const AccountCorpInfo({super.key});

  @override
  State<AccountCorpInfo> createState() => _AccountCorpInfoState();
}

class _AccountCorpInfoState extends State<AccountCorpInfo> {
  int stepIndex = 0;

  final idController = TextEditingController();
  final FocusNode idFocusNode = FocusNode();
  final pwController = TextEditingController();
  final FocusNode pwFocusNode = FocusNode();
  final repwController = TextEditingController();
  final FocusNode repwFocusNode = FocusNode();
  final addressController = TextEditingController();
  final FocusNode addressFocusNode = FocusNode();
  final detailaddressController = TextEditingController();
  final FocusNode detailaddressFocusNode = FocusNode();

  bool showError = false;
  bool isAuthCompleted = false;
  bool _showPassword = false;
  Timer? _debounce;
  String? lastCheckedId;
  bool? isIdDuplicate;
  String? duplicateCheckMessage;
  final nameController = TextEditingController();
  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;
  String? selectedCarrier;
  final phoneController = TextEditingController();

  final ValueNotifier<String> focusLabel = ValueNotifier('아이디를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    idFocusNode.requestFocus();
    pwController.addListener(() => setState(() {}));

    idController.addListener(() {
      final input = idController.text.trim().toLowerCase(); // ✅ 반드시 소문자로 통일
      if (_debounce?.isActive ?? false) _debounce?.cancel();

      _debounce = Timer(const Duration(milliseconds: 500), () {
        if (input.isEmpty || input == lastCheckedId) return;
        lastCheckedId = input;
        _checkUsernameDuplicate(input);
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();

    idController.dispose();
    pwController.dispose();
    repwController.dispose();
    addressController.dispose();
    detailaddressController.dispose();
    nameController.dispose();
    phoneController.dispose();

    idFocusNode.dispose();
    pwFocusNode.dispose();
    repwFocusNode.dispose();
    addressFocusNode.dispose();
    detailaddressFocusNode.dispose();

    super.dispose();
  }

  late Map<String, dynamic> userInfoData;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args != null) {
      userInfoData = args;
    } else {
      // 예외 처리
      userInfoData = {};
    }
  }

  bool _isValidPassword(String pw) {
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    final hasLength = pw.length >= 8;
    return hasAlphabet && hasSpecial && hasNumber;
  }

  Widget _buildPasswordValidationText(String pw) {
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasLength = pw.length >= 8;
    final isEmpty = pw.isEmpty;

    final validRule = hasAlphabet && hasSpecial && hasNumber;
    final icon = isEmpty
        ? const Text('-',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                fontFamily: 'NotoSansKR'))
        : Icon(validRule ? Icons.check : Icons.close,
            color: validRule ? Colors.green : Colors.red, size: 16.sp);

    final icon2 = isEmpty
        ? const Text('-',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                fontFamily: 'NotoSansKR'))
        : Icon(hasLength ? Icons.check : Icons.close,
            color: hasLength ? Colors.green : Colors.red, size: 16.sp);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          icon,
          SizedBox(width: 12.w),
          Text(
            '영문, 특수기호, 숫자 포함',
            style: TextStyle(
                fontSize: 16.sp,
                color: isEmpty
                    ? Colors.grey
                    : (validRule ? Colors.green : Colors.red)),
          ),
        ]),
        SizedBox(height: 8.h),
        Row(children: [
          icon2,
          SizedBox(width: 12.w),
          Text(
            '8~16자리 이상 입력',
            style: TextStyle(
                fontSize: 16.sp,
                color: isEmpty
                    ? Colors.grey
                    : (hasLength ? Colors.green : Colors.red)),
          ),
        ]),
      ],
    );
  }

  Future<void> _checkUsernameDuplicate(String username) async {
    // ✅ 최소 길이 검증 (6글자 미만이면 중복 체크 안함)
    if (username.length < 6) {
      setState(() {
        isIdDuplicate = null;
        duplicateCheckMessage = '아이디는 6글자 이상 입력해주세요.';
      });
      return;
    }

    try {
      final uri =
          Uri.parse('${AppConfig.apiBaseUrl}/company/check-username?username=$username');
      final response = await http.get(uri); // ✅ 수정된 부분
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final isDup = decoded['duplicate'] == true;

        setState(() {
          isIdDuplicate = isDup;
          duplicateCheckMessage = isDup ? '이미 사용 중인 아이디입니다.' : '사용 가능한 아이디입니다.';
        });
      } else {
        throw Exception('응답 오류');
      }
    } catch (e) {
      setState(() {
        isIdDuplicate = null;
        duplicateCheckMessage = '중복 확인 실패 (네트워크/서버 오류)';
      });
    }
  }

  Future<Map<String, dynamic>> registerCorp() async {
    final prefs = await SharedPreferences.getInstance();
    final uri = Uri.parse("${AppConfig.apiBaseUrl}/company");

    final body = {
      // 약관
      "service_terms": prefs.getBool("service_terms") ?? false,
      "information_terms": prefs.getBool("information_terms") ??
          prefs.getBool("infomation_terms") ??
          false,
      "gps_terms": prefs.getBool("gps_terms") ?? false,
      "marketing_terms": prefs.getBool("marketing_terms") ?? false,
      "terms_agree_time": prefs.getString("terms_agree_time") ??
          DateTime.now().toIso8601String(),

      // 업체
      "corp_name": prefs.getString("corp_name") ?? "",
      "representative_name": prefs.getString("representative_name") ??
          prefs.getString("owner_name") ??
          "",
      "business_number": prefs.getString("business_number") ?? "",
      "address": prefs.getString("corp_address") ?? "",
      "detailed_address": prefs.getString("corp_address_detail") ?? "",

      // OCR 파일 (※ s3Key를 넣습니다!)
      "proof_file": prefs.getString("proof_file_s3key") ?? "",

      // ✅ 사업자등록증 인증 상태 (0: 미인증, 2: 부분인증, 3: 완전인증)
      "proof_ok": prefs.getInt("proof_ok") ?? 0,

      // 담당자
      "contact_name":
          prefs.getString("contact_name") ?? prefs.getString("name") ?? "",
      "contact_phone":
          (prefs.getString("phone") ?? "").replaceAll(RegExp(r'\D'), ""),
      "contact_birthdate": prefs.getString("birthdate") ?? "",

      // 계정
      "username": idController.text.trim().toLowerCase(),
      "password": pwController.text, // 실제 서비스는 반드시 해시하세요
    };

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json', // 서버 404/500도 JSON이면 파싱이 쉬움
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      // 200(업데이트) 또는 201(신규) 모두 성공 처리
      if (response.statusCode == 200 || response.statusCode == 201) {
        Map<String, dynamic>? data;
        try {
          data = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (_) {}
        return {"success": true, "data": data};
      } else {
        // HTML 등 비-JSON 에러 응답 방어
        Map<String, dynamic>? err;
        try {
          err = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (_) {}
        return {
          "success": false,
          "phoneDuplicate": err?['phoneDuplicate'] ?? false,
          "message":
              (err?['message'] as String?) ?? '등록 실패 (${response.statusCode})',
          "raw": response.body,
        };
      }
    } catch (e) {
      return {"success": false, "message": '네트워크 오류 또는 응답 파싱 실패: $e'};
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNavigationAccount(
              title: "필수정보",
              highlightedStep: 5, // 현재 2단계 (0~totalSteps)
              totalSteps: 6, // 전체 5단계
              showBackButton: true, // 백 버튼 보이게
              onBack: () {
                Navigator.pop(context);
              },
            ),
            SizedBox(height: 20.h), // ✅ 이렇게만 쓰면 됩니다
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 22.h),
              child: ValueListenableBuilder<String>(
                valueListenable: focusLabel,
                builder: (context, value, _) => AnimatedTextLines(
                  key: ValueKey(value),
                  lines: [value],
                  fontSize: 26.sp,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  textAlign: TextAlign.left,
                ),
              ),
            ),
            SizedBox(height: 20.h),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: _buildStepContent(),
              ),
            ),
            _buildBottomButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        focusLabel.value = '사잇에서 사용할\n아이디를 입력해주세요!';
        final idText = idController.text.trim();
        final isIdValid = RegExp(r'^[a-z0-9]{6,}$').hasMatch(idText);
        final isIdEmpty = idText.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: idController,
              focusNode: idFocusNode,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: const InputDecoration(labelText: '아이디'),
              textInputAction: TextInputAction.done,
              onChanged: (value) {
                idController.value = idController.value.copyWith(
                  text: value.toLowerCase(),
                  selection: TextSelection.collapsed(offset: value.length),
                );
                setState(() {}); // 입력 즉시 리렌더링
              },
              onSubmitted: (_) => setState(() => stepIndex++),
            ),
            SizedBox(height: 8.h),
            Text(
              () {
                if (duplicateCheckMessage != null)
                  return duplicateCheckMessage!;
                if (isIdEmpty) return '영문 소문자&숫자로 구성된 아이디를 입력해주세요.';
                if (!isIdValid) return '영문 소문자, 숫자로 6자 이상 입력해야합니다!';
                return '';
              }(),
              style: TextStyle(
                color: () {
                  if (duplicateCheckMessage != null) {
                    if (isIdDuplicate == true) return Colors.red;
                    if (isIdDuplicate == false) return Colors.green;
                    return Colors.grey;
                  }
                  return isIdEmpty
                      ? Colors.grey
                      : (isIdValid ? Colors.green : Colors.red);
                }(),
                fontSize: 16.sp,
              ),
            ),
          ],
        );

      case 1:
        focusLabel.value = '8자 이상의\n비밀번호를 입력해주세요!';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: pwController,
              focusNode: pwFocusNode,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              obscureText: !_showPassword,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                    RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: InputDecoration(
                labelText: '비밀번호',
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => setState(() => stepIndex++),
            ),
            SizedBox(height: 8.h),
            _buildPasswordValidationText(pwController.text),
          ],
        );

      case 2:
        focusLabel.value = '입력하신 비밀번호를\n다시 입력해주세요!';
        final repwText = repwController.text;
        final isEmpty = repwText.isEmpty;
        final isMatch = repwText == pwController.text && !isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: repwController,
              focusNode: repwFocusNode,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              obscureText: !_showPassword,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                    RegExp(r'[a-zA-Z0-9!@#\$%^&*(),.?":{}|<>]')),
                LengthLimitingTextInputFormatter(16),
              ],
              decoration: InputDecoration(
                labelText: '비밀번호 확인',
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {},
            ),
            SizedBox(height: 8.h),
            Text(
              isEmpty
                  ? '비밀번호를 다시 입력해주세요!'
                  : (isMatch ? '입력하신 비밀번호가 일치합니다!' : '입력하신 비밀번호가 일치하지 않습니다!'),
              style: TextStyle(
                color: isEmpty
                    ? Colors.grey
                    : (isMatch ? Colors.green : Colors.red),
                fontSize: 16.sp,
              ),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> debugDumpCache(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in keys) {
      // Cache dump removed
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 2;

    final isPasswordValid = _isValidPassword(pwController.text);
    final isRepasswordValid = repwController.text == pwController.text &&
        repwController.text.isNotEmpty;
    final idText = idController.text.trim();
    final isIdValid = RegExp(r'^(?=.*[a-z0-9])[a-z0-9]{6,}$').hasMatch(idText);

    final isSubmitEnabled = (stepIndex == 0)
        ? isIdValid && isIdDuplicate == false
        : (stepIndex == 1)
            ? isPasswordValid
            : (stepIndex == 2)
                ? isRepasswordValid
                : false;

    final buttonText = isLastStep ? '완료' : '다음';

    // ✅ 키보드 포커싱 시 버튼과 키보드 간 간격 제거
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0  // 키보드가 올라왔을 때는 추가 패딩 없음
        : mediaQuery.viewPadding.bottom.toDouble(); // 키보드가 없을 때만 시스템 패딩 적용

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed:
                  stepIndex > 0 ? () => setState(() => stepIndex--) : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade300;
                  }
                  return Colors.grey.shade300;
                }),
                foregroundColor: MaterialStateProperty.all(Colors.black),
                elevation: MaterialStateProperty.all(0),
                shadowColor: MaterialStateProperty.all(Colors.transparent),
                surfaceTintColor: MaterialStateProperty.all(Colors.transparent),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text('이전',
                  style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontFamily: 'NotoSansKR')),
            ),
          ),
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () async {
                      if (isLastStep) {
                        // ✅ 정부 API 조회 (사업자등록번호)
                        final prefs = await SharedPreferences.getInstance();
                        final businessNumber = prefs.getString("business_number") ?? "";
                        
                        if (businessNumber.isNotEmpty) {
                          try {
                            final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/check-business-number');
                            final response = await http.post(
                              uri,
                              headers: {'Content-Type': 'application/json'},
                              body: jsonEncode({'businessNumber': businessNumber}),
                            );

                            if (response.statusCode == 200) {
                              final result = jsonDecode(response.body) as Map<String, dynamic>;
                              final status = result['status'] as String?;
                              
                              if (status != 'registered') {
                                // 정부 API에서 조회되지 않으면 회원가입 불가
                                await msgbox(context, '등록 실패', '등록되지 않은 사업자등록번호입니다. 정확한 사업자등록번호를 입력해주세요.', true, () async {});
                                return;
                              }
                            } else {
                              // API 호출 실패 시에도 회원가입 불가
                              await msgbox(context, '등록 실패', '사업자등록번호 확인 중 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.', true, () async {});
                              return;
                            }
                          } catch (e) {
                            // API 호출 실패 시에도 회원가입 불가
                            await msgbox(context, '등록 실패', '사업자등록번호 확인 중 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.', true, () async {});
                            return;
                          }
                        }
                        
                        // 최종 제출
                        final result = await registerCorp();
                        final success = result["success"] == true;
                        if (success) {
                          if (!mounted) return;

                          // ✅ 서버에서 반환된 corp_id 저장
                          final prefs = await SharedPreferences.getInstance();
                          final data = result["data"] as Map<String, dynamic>?;
                          if (data != null && data["id"] != null) {
                            final corpId = data["id"].toString();
                            await prefs.setString('corpId', corpId);
                          }

                          await Future.delayed(
                              const Duration(milliseconds: 100));
                          await debugDumpCache([
                            'service_terms',
                            'information_terms',
                            'gps_terms',
                            'terms_agree_time',
                            'corp_name',
                            'owner_name',
                            'corp_address',
                            'corp_address_detail',
                            'business_number',
                            'proof_file_url',
                            'name',
                            'phone',
                            'proof_ok'
                          ]);

                          // ✅ proof_ok 값에 따라 페이지 분기
                          final proofOk = prefs.getInt('proof_ok') ?? 0;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (proofOk >= 2) {
                              // 2개 이상 일치: 정상 가입 완료 페이지
                              Navigator.pushNamed(
                                  context, '/account_corp_complete');
                            } else {
                              // 미인증 또는 1개 이하 일치: 제한된 서비스 안내 페이지
                              Navigator.pushNamed(
                                  context, '/account_corp_noncomplete');
                            }
                          });
                        } else {
                          final isPhoneDup = result["phoneDuplicate"] == true;
                          String dupMessage = '';
                          if (isPhoneDup) dupMessage += '휴대폰 번호가 이미 사용 중입니다.\n';
                          if (dupMessage.isEmpty) {
                            dupMessage = result["message"]?.toString() ??
                                '회원가입 중 문제가 발생했습니다.\n다시 시도해주세요.';
                          }
                          // raw HTML/본문의 앞부분만 스니펫으로 참고하고 싶다면:
                          // if (result["raw"] is String) dupMessage += '\n\n[서버 응답]\n${(result["raw"] as String).substring(0, 200)}';

                          await msgbox(context, '가입 실패', dupMessage.trim(),
                              true, () async {});
                        }
                      } else {
                        setState(() => stepIndex++);
                        // 다음 포커스만 처리
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (stepIndex == 1) {
                            pwFocusNode.requestFocus();
                          } else if (stepIndex == 2) {
                            repwFocusNode.requestFocus();
                          }
                        });
                      }
                    }
                  : null,
              style: ButtonStyle(
                backgroundColor:
                    MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled))
                    return Colors.grey.shade400;
                  return const Color.fromARGB(255, 234, 179, 73);
                }),
                elevation: MaterialStateProperty.all(0),
                shadowColor: MaterialStateProperty.all(Colors.transparent),
                surfaceTintColor: MaterialStateProperty.all(Colors.transparent),
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                    EdgeInsets.symmetric(vertical: 16.h)),
              ),
              child: Text(buttonText,
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18.sp,
                      fontFamily: 'NotoSansKR')),
            ),
          ),
        ],
      ),
    );
  }
}
