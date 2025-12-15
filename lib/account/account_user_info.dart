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

class AccountUserInfo extends StatefulWidget {
  const AccountUserInfo({super.key});

  @override
  State<AccountUserInfo> createState() => _AccountUserInfoState();
}

class _AccountUserInfoState extends State<AccountUserInfo> {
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

    detailaddressController.addListener(() {
      if (stepIndex == 4) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    idController.dispose();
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
                    : (validRule ? Colors.green : Colors.red),
                fontFamily: 'NotoSansKR'),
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
                    : (hasLength ? Colors.green : Colors.red),
                fontFamily: 'NotoSansKR'),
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
      final uri = Uri.parse(
          '${AppConfig.apiBaseUrl}/user/check-username?username=$username');
      final response = await http.get(uri); // ✅ 수정된 부분
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final isDup = decoded['duplicate'] == true;

        setState(() {
          isIdDuplicate = isDup;
          duplicateCheckMessage = isDup ? '이미 사용 중인 아이디입니다.' : '사용 가능한 아이디입니다.';
          print('[DEBUG] 중복 여부: $isDup / 메시지: $duplicateCheckMessage');
        });
      } else {
        throw Exception('응답 오류');
      }
    } catch (e) {
      setState(() {
        isIdDuplicate = null;
        duplicateCheckMessage = '중복 확인 실패 (네트워크 오류)';
      });
    }
  }

  Future<Map<String, dynamic>> registerUser() async {
    print('[DEBUG] ✅ registerUser() 진입');

    final uri = Uri.parse("${AppConfig.apiBaseUrl}/user/user");
    final prefs = await SharedPreferences.getInstance();

    final data = {
      "service_terms": prefs.getBool("service_terms") ?? false,
      "information_terms": prefs.getBool("information_terms") ?? false,
      "gps_terms": prefs.getBool("gps_terms") ?? false,
      "marketing_terms": prefs.getBool("marketing_terms") ?? false,
      "terms_agree_time": prefs.getString("terms_agree_time"),
      "name": prefs.getString("name"),
      "birthdate": prefs.getString("birthdate"),
      "gender": prefs.getString("gender"),
      "nationality": prefs.getString("nationality"),
      "news_agency": prefs.getString("news_agency"),
      "phone": prefs.getString("phone"),
      "certified_date": prefs.getString("certified_date"),
      "username": idController.text.trim(),
      "password": pwController.text,
      "address": addressController.text.trim(),
      "detailed_address": detailaddressController.text.trim(),
      "created_at": DateTime.now().toIso8601String(),
    };

    print('[DEBUG] 🔍 요청 데이터: $data');

    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('[DEBUG] 📬 응답 상태코드: ${response.statusCode}');
      print('[DEBUG] 📬 응답 바디: ${response.body}');

      final body = jsonDecode(response.body);

      if (response.statusCode == 201) {
        print('[DEBUG] ✅ 회원가입 성공');
        return {"success": true, "data": body};
      } else {
        return {
          "success": false,
          "phoneDuplicate": body['phoneDuplicate'] ?? false,
        };
      }
    } catch (e) {
      print('❌ 네트워크 오류: $e');
      return {"success": false};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TopNavigationAccount(
            title: '필수 정보',
            highlightedStep: 4,
            onBack: () => Navigator.pop(context),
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
                fontFamily: 'NotoSansKR',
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
              style: TextStyle(fontSize: 20.sp),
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
              style: TextStyle(fontSize: 20.sp),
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
              onSubmitted: (_) => setState(() => stepIndex++),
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
                fontFamily: 'NotoSansKR',
              ),
            ),
          ],
        );

      case 3:
        focusLabel.value = '매칭에 활용되는\n주소를 입력해주세요!';
        return TextFormField(
          controller: addressController,
          readOnly: true,
          style: TextStyle(fontSize: 20.sp),
          decoration: const InputDecoration(labelText: '주소'),
          onTap: () async {
            final result = await showPopupAddressSearch(context);
            if (result != null && result.isNotEmpty) {
              setState(() {
                addressController.text = result;
                stepIndex++;
              });
            }
          },
        );

      case 4:
        focusLabel.value = '상세 주소를\n입력해주세요!';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: detailaddressController,
              focusNode: detailaddressFocusNode,
              style: TextStyle(fontSize: 20.sp),
              decoration: const InputDecoration(labelText: '상세 주소'),
              textInputAction: TextInputAction.done,
            ),
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                '아파트/빌라 동, 호까지 입력해주세요!',
                style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16.sp,
                    fontFamily: 'NotoSansKR'),
              ),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 4;
    final isPasswordValid = _isValidPassword(pwController.text);
    final isRepasswordValid = repwController.text == pwController.text &&
        repwController.text.isNotEmpty;
    final idText = idController.text.trim();
    final isIdValid = RegExp(r'^(?=.*[a-z0-9])[a-z0-9]{6,}$').hasMatch(idText);

    final isSubmitEnabled = (stepIndex == 0)
        ? isIdValid && isIdDuplicate == false // ✅ 중복이 아니어야 다음 가능
        : (stepIndex == 1)
            ? isPasswordValid
            : (stepIndex == 2)
                ? isRepasswordValid
                : (stepIndex == 3)
                    ? addressController.text.trim().isNotEmpty
                    : detailaddressController.text.trim().isNotEmpty;

    final buttonText = isLastStep ? '완료' : '다음';

    // ✅ 시스템 네비게이션 바 높이 고려
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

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
              child: Text(
                '이전',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () async {
                      if (isLastStep) {
                        print('[DEBUG] 🔁 가입 완료 버튼 클릭됨');

                        final result =
                            await registerUser(); // Map<String, dynamic>
                        print('[DEBUG] 📬 registerUser 결과: $result');

                        final success = result["success"] == true;

                        if (success) {
                          if (!mounted) return;

                          // ✅ 서버에서 반환된 user_id 저장
                          final prefs = await SharedPreferences.getInstance();
                          final data = result["data"] as Map<String, dynamic>?;
                          if (data != null && data["id"] != null) {
                            final oduserId = data["id"].toString();
                            await prefs.setString('userId', oduserId);
                            print('✅ userId 저장 완료: $oduserId');
                          }

                          await Future.delayed(
                              const Duration(milliseconds: 100));
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            Navigator.pushNamed(
                                context, '/account_user_complete');
                          });
                        } else {
                          final isPhoneDup = result["phoneDuplicate"] == true;

                          String dupMessage = '';
                          if (isPhoneDup) dupMessage += '휴대폰 번호가 이미 사용 중입니다.\n';

                          if (dupMessage.isEmpty) {
                            dupMessage = '회원가입 중 문제가 발생했습니다.\n다시 시도해주세요.';
                          }

                          await msgbox(
                            context,
                            '가입 실패',
                            dupMessage.trim(),
                            true,
                            () async {
                              final prefs =
                                  await SharedPreferences.getInstance();

                              if (isPhoneDup) {
                                Navigator.pushNamed(
                                  context,
                                  '/account_user_certification',
                                  arguments: {
                                    'targetStep': 5,
                                    'preFilledPhone':
                                        prefs.getString('phone') ?? '',
                                  },
                                );
                              }
                            },
                          );
                        }
                      } else {
                        setState(() {
                          stepIndex++;
                        });

                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (stepIndex == 1) {
                            pwFocusNode.requestFocus();
                          } else if (stepIndex == 2) {
                            repwFocusNode.requestFocus();
                          } else if (stepIndex == 3) {
                            Future.delayed(const Duration(milliseconds: 300),
                                () async {
                              final result =
                                  await showPopupAddressSearch(context);
                              if (result != null && result.isNotEmpty) {
                                setState(() {
                                  addressController.text = result;
                                  stepIndex = 4;
                                });
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  detailaddressFocusNode.requestFocus();
                                });
                              }
                            });
                          } else if (stepIndex == 4) {
                            detailaddressFocusNode.requestFocus();
                          }
                        });
                      }
                    }
                  : null,
              style: ButtonStyle(
                backgroundColor:
                    MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade400;
                  }
                  return const Color.fromARGB(255, 234, 179, 73);
                }),
                elevation: MaterialStateProperty.all(0), // ← 그림자 높이 제거
                shadowColor:
                    MaterialStateProperty.all(Colors.transparent), // ← 그림자 색 제거
                surfaceTintColor: MaterialStateProperty.all(
                    Colors.transparent), // ← Material 틴트 제거
                shape: MaterialStateProperty.all(
                  RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
