import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'components/top_nv_account.dart';
import 'components/animated_text_lines.dart';
import 'popup/popup_address.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async'; // ✅ Timer 클래스가 여기 정의됨
import 'package:http/http.dart' as http;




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
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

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
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
        : Icon(validRule ? Icons.check : Icons.close,
            color: validRule ? Colors.green : Colors.red, size: 16.sp);

    final icon2 = isEmpty
        ? const Text('-',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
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
            '8자 이상 입력',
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
    try {
      final uri = Uri.parse('http://15.165.253.125:3000/user/check-username?username=$username');
      final response = await http.get(uri); // ✅ 수정된 부분
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final isDup = decoded['duplicate'] == true;

        setState(() {
          isIdDuplicate = isDup;
          duplicateCheckMessage = isDup
              ? '이미 사용 중인 아이디입니다.'
              : '사용 가능한 아이디입니다.';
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

  Future<void> registerUser() async {
    final uri = Uri.parse("http://15.165.253.125:3000/user/user");
    final prefs = await SharedPreferences.getInstance();

    // 🔍 인증 캐시 불러오기
    final certCacheStr = prefs.getString('userInfoCache'); // <-- 이게 맞습니다
    if (certCacheStr == null) {
      print("❌ 인증 캐시 없음");
      return;
    }

    final certData = jsonDecode(certCacheStr);
    final createdAt = DateTime.now().toIso8601String();

    final data = {
      "service_terms": certData["service_terms"],
      "information_terms": certData["information_terms"],
      "gps_terms": certData["gps_terms"],
      "marketing_terms": certData["marketing_terms"],
      "terms_agree_time": certData["terms_agree_time"],
      "name": certData["name"],
      "birthdate": certData["birthdate"],
      "gender": certData["gender"],
      "nationality": certData["nationality"],
      "news_agency": certData["newsAgency"],       // ✅ camelCase 주의!
      "phone_number": certData["phoneNumber"],      // ✅ camelCase 주의!
      "certified_date": certData["certifiedDate"],  // ✅ camelCase 주의!
      "username": idController.text.trim(),
      "password": pwController.text,
      "address": addressController.text.trim(),
      "detailed_address": detailaddressController.text.trim(),
      "created_at": DateTime.now().toIso8601String(),
    };

    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        print('✅ 회원가입 성공');
        Navigator.pushNamed(context, '/account_complete');
      } else {
        print('❌ 회원가입 실패: ${response.body}');
      }
    } catch (e) {
      print('❌ 네트워크 오류: $e');
    }
  }


  Future<void> saveUserInfoCache() async {
    final prefs = await SharedPreferences.getInstance();

    final userInfoCache = {
      'userId': idController.text.trim(),
      'userPw': pwController.text,
      'address': addressController.text.trim(),
      'detailAddress': detailaddressController.text.trim(),

      // ✅ 추가 저장
      'name': nameController.text.trim(),
      'birthdate': birthDate?.toIso8601String(),
      'gender': selectedGender,
      'nationality': selectedNationality,
      'newsAgency': selectedCarrier,
      'phoneNumber': phoneController.text.trim(),
      'certifiedDate': DateTime.now().toIso8601String(), // 또는 인증 완료 시간
    };

    await prefs.setString('userInfoCache', jsonEncode(userInfoCache));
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
        focusLabel.value = '잇팅에서 사용할\n아이디를 입력해주세요!';
        final idText = idController.text.trim();
        final isIdValid = RegExp(r'^[a-z0-9]{6,}$').hasMatch(idText);
        final isIdEmpty = idText.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: idController,
              focusNode: idFocusNode,
              style: TextStyle(fontSize: 20.sp),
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
                if (duplicateCheckMessage != null) return duplicateCheckMessage!;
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
              onSubmitted: (_) {
                Navigator.pushNamed(context, '/account_complete');
              },
            ),
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                '아파트/빌라 동, 호까지 입력해주세요!',
                style: TextStyle(color: Colors.grey, fontSize: 16.sp),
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

    final buttonText = isLastStep ? '가입 완료' : '다음';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed:
                  stepIndex > 0 ? () => setState(() => stepIndex--) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade300,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: EdgeInsets.symmetric(vertical: 16.h),
              ),
              child: Text(
                '이전',
                style: TextStyle(color: Colors.black, fontSize: 18.sp),
              ),
            ),
          ),
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () async {
                      if (isLastStep) {
                        await saveUserInfoCache(); // ✅ 캐시 저장
                        await registerUser();      // ✅ DB에 최종 POST
                        Navigator.pushNamed(context, '/account_complete');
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
                    return Colors.grey.shade500;
                  }
                  return Colors.black;
                }),
                elevation: MaterialStateProperty.all(0),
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
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
