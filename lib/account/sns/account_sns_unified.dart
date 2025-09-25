import 'package:flutter/material.dart';
import '../../components/top_nv_account.dart';
import '../../components/animated_text_lines.dart';
import '../../popup/popup_address.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

/// SNS 통합 회원가입 화면 (일반회원용)
/// 구글, 네이버, 애플, 카카오에서 제공받은 정보는 자동 입력되고
/// 부족한 정보만 사용자가 입력하도록 함
class AccountSnsUnified extends StatefulWidget {
  const AccountSnsUnified({super.key});

  @override
  State<AccountSnsUnified> createState() => _AccountSnsUnifiedState();
}

class _AccountSnsUnifiedState extends State<AccountSnsUnified> {
  int stepIndex = 0;

  // 컨트롤러들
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
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  // 상태 변수들
  bool showError = false;
  bool _showPassword = false;
  Timer? _debounce;
  String? lastCheckedId;
  bool? isIdDuplicate;
  String? duplicateCheckMessage;
  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;
  String? selectedCarrier;

  // SNS 정보
  String snsType = '';  // google, naver, apple, kakao
  String snsId = '';
  Map<String, dynamic> snsUserInfo = {};

  final ValueNotifier<String> focusLabel = ValueNotifier('회원정보를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    pwController.addListener(() => setState(() {}));

    idController.addListener(() {
      final input = idController.text.trim().toLowerCase();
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args != null) {
      snsType = args['snsType'] ?? '';
      snsId = args['snsId'] ?? '';
      snsUserInfo = args;

      // SNS에서 제공받은 정보로 자동 입력
      _fillSnsData();
    }
  }

  /// SNS에서 제공받은 정보를 자동으로 입력
  void _fillSnsData() {
    setState(() {
      // 이름 자동 입력
      if (snsUserInfo['name']?.isNotEmpty == true) {
        nameController.text = snsUserInfo['name'];
      } else if (snsUserInfo['googleDisplayName']?.isNotEmpty == true) {
        nameController.text = snsUserInfo['googleDisplayName'];
      }

      // 이메일을 아이디로 사용 (구글의 경우)
      if (snsUserInfo['googleEmail']?.isNotEmpty == true) {
        idController.text = snsUserInfo['googleEmail'];
      }

      // 휴대폰 번호 자동 입력 (네이버의 경우)
      if (snsUserInfo['mobile']?.isNotEmpty == true) {
        phoneController.text = snsUserInfo['mobile'].replaceAll('-', '');
      }

      // 카카오의 경우 닉네임을 아이디로 사용하거나 별도 생성
      if (snsType == 'kakao' && idController.text.isEmpty) {
        idController.text = '${snsType}_${snsId}';
      }

      // 애플의 경우 고유 식별자 기반으로 아이디 생성
      if (snsType == 'apple' && idController.text.isEmpty) {
        idController.text = 'apple_user_${DateTime.now().millisecondsSinceEpoch}';
      }

      // 네이버의 경우 네이버 ID 기반으로 아이디 생성
      if (snsType == 'naver' && idController.text.isEmpty) {
        idController.text = 'naver_${snsId}';
      }
    });
  }

  bool _isValidPassword(String pw) {
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    return hasAlphabet && hasSpecial && hasNumber && pw.length >= 8;
  }

  Widget _buildPasswordValidationText(String pw) {
    final hasAlphabet = RegExp(r'[a-zA-Z]').hasMatch(pw);
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pw);
    final hasNumber = RegExp(r'[0-9]').hasMatch(pw);
    final hasLength = pw.length >= 8;
    final isEmpty = pw.isEmpty;

    final validRule = hasAlphabet && hasSpecial && hasNumber;
    final icon = isEmpty
        ? const Text('-', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
        : Icon(validRule ? Icons.check : Icons.close,
            color: validRule ? Colors.green : Colors.red, size: 16.sp);

    final icon2 = isEmpty
        ? const Text('-', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))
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
                fontFamily: 'NotoSansKR',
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
                fontFamily: 'NotoSansKR',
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
      final response = await http.get(uri);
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
        duplicateCheckMessage = '중복 확인 실패 (네트워크 오류)';
      });
    }
  }

  String _getSnsDisplayName() {
    switch (snsType) {
      case 'google': return '구글';
      case 'naver': return '네이버';
      case 'apple': return '애플';
      case 'kakao': return '카카오';
      default: return 'SNS';
    }
  }

  Widget _buildAutoFilledInfo() {
    List<Widget> autoFields = [];

    if (nameController.text.isNotEmpty) {
      autoFields.add(
        Container(
          padding: EdgeInsets.all(12.w),
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.blue, size: 20.sp),
              SizedBox(width: 8.w),
              Text('${_getSnsDisplayName()}에서 가져온 이름: ${nameController.text}',
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.blue.shade700)),
            ],
          ),
        ),
      );
    }

    if (phoneController.text.isNotEmpty) {
      autoFields.add(
        Container(
          padding: EdgeInsets.all(12.w),
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 20.sp),
              SizedBox(width: 8.w),
              Text('${_getSnsDisplayName()}에서 가져온 휴대폰: ${phoneController.text}',
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.green.shade700)),
            ],
          ),
        ),
      );
    }

    if (autoFields.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('자동 입력된 정보', style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.bold)),
          SizedBox(height: 8.h),
          ...autoFields,
          SizedBox(height: 16.h),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TopNavigationAccount(
            title: "${_getSnsDisplayName()} 회원가입",
            highlightedStep: stepIndex + 1,
            totalSteps: 6,
            showBackButton: true,
            onBack: () => Navigator.pop(context),
          ),
          SizedBox(height: 20.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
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
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildAutoFilledInfo(),
                    _buildStepContent(),
                  ],
                ),
              ),
            ),
          ),
          _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0: // 아이디
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(idFocusNode);
        });
        focusLabel.value = '사용할 아이디를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: idController,
              focusNode: idFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '아이디'),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_canProceedToNextStep()) {
                  setState(() => stepIndex++);
                }
              },
            ),
            SizedBox(height: 8.h),
            if (duplicateCheckMessage != null)
              Text(
                duplicateCheckMessage!,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: 'NotoSansKR',
                  color: isIdDuplicate == true ? Colors.red : Colors.green,
                ),
              ),
          ],
        );

      case 1: // 비밀번호
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(pwFocusNode);
        });
        focusLabel.value = '비밀번호를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: pwController,
              focusNode: pwFocusNode,
              autofocus: true,
              obscureText: !_showPassword,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              decoration: InputDecoration(
                labelText: '비밀번호',
                suffixIcon: IconButton(
                  icon: Icon(_showPassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_canProceedToNextStep()) {
                  setState(() => stepIndex++);
                }
              },
            ),
            SizedBox(height: 16.h),
            _buildPasswordValidationText(pwController.text),
          ],
        );

      case 2: // 비밀번호 확인
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(repwFocusNode);
        });
        focusLabel.value = '비밀번호를\n다시 한번 입력해주세요!';

        return TextField(
          controller: repwController,
          focusNode: repwFocusNode,
          autofocus: true,
          obscureText: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: InputDecoration(
            labelText: '비밀번호 확인',
            errorText: repwController.text.isNotEmpty &&
                       pwController.text != repwController.text
                ? '비밀번호가 일치하지 않습니다'
                : null,
          ),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (_canProceedToNextStep()) {
              setState(() => stepIndex++);
            }
          },
        );

      case 3: // 주소
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(addressFocusNode);
        });
        focusLabel.value = '주소를\n입력해주세요!';

        return TextFormField(
          controller: addressController,
          focusNode: addressFocusNode,
          readOnly: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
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

      case 4: // 상세주소
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(detailaddressFocusNode);
        });
        focusLabel.value = '상세주소를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: detailaddressController,
              focusNode: detailaddressFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '상세주소'),
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (_canProceedToNextStep()) {
                  setState(() => stepIndex++);
                }
              },
            ),
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                '아파트/빌라 동, 호까지 입력해주세요!',
                style: TextStyle(color: Colors.grey, fontSize: 16.sp, fontFamily: 'NotoSansKR'),
              ),
            ),
          ],
        );

      case 5: // 추가 정보 입력
        focusLabel.value = '추가 정보를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 이름 (SNS에서 자동 입력되었다면 수정 가능)
            TextField(
              controller: nameController,
              style: TextStyle(fontSize: 18.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '이름'),
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 16.h),

            // 생년월일
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: birthDate ?? DateTime(1990),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => birthDate = picked);
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 12.w),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.grey.shade400)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      birthDate != null
                        ? '${birthDate!.year}.${birthDate!.month.toString().padLeft(2, '0')}.${birthDate!.day.toString().padLeft(2, '0')}'
                        : '생년월일',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontFamily: 'NotoSansKR',
                        color: birthDate != null ? Colors.black : Colors.grey,
                      ),
                    ),
                    const Icon(Icons.calendar_today, color: Colors.grey),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // 성별
            Text('성별', style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w500)),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('남성'),
                    value: 'male',
                    groupValue: selectedGender,
                    onChanged: (value) => setState(() => selectedGender = value),
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('여성'),
                    value: 'female',
                    groupValue: selectedGender,
                    onChanged: (value) => setState(() => selectedGender = value),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),

            // 국적
            DropdownButtonFormField<String>(
              value: selectedNationality,
              decoration: const InputDecoration(labelText: '국적'),
              items: const [
                DropdownMenuItem(value: 'korean', child: Text('대한민국')),
                DropdownMenuItem(value: 'other', child: Text('기타')),
              ],
              onChanged: (value) => setState(() => selectedNationality = value),
            ),
            SizedBox(height: 16.h),

            // 휴대폰 번호 (SNS에서 자동 입력되었다면 수정 가능)
            TextField(
              controller: phoneController,
              style: TextStyle(fontSize: 18.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '휴대폰 번호'),
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  bool _canProceedToNextStep() {
    switch (stepIndex) {
      case 0: // 아이디
        return idController.text.trim().isNotEmpty &&
               isIdDuplicate == false;
      case 1: // 비밀번호
        return _isValidPassword(pwController.text);
      case 2: // 비밀번호 확인
        return repwController.text.isNotEmpty &&
               pwController.text == repwController.text;
      case 3: // 주소
        return addressController.text.trim().isNotEmpty;
      case 4: // 상세주소
        return detailaddressController.text.trim().isNotEmpty;
      case 5: // 추가정보
        return nameController.text.trim().isNotEmpty &&
               birthDate != null &&
               selectedGender != null &&
               selectedNationality != null &&
               phoneController.text.trim().isNotEmpty;
      default:
        return false;
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 5;
    final isSubmitEnabled = _canProceedToNextStep();
    final buttonText = isLastStep ? '회원가입 완료' : '다음';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          // 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: stepIndex > 0 ? () => setState(() => stepIndex--) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade300,
                elevation: 0,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: EdgeInsets.symmetric(vertical: 16.h),
              ),
              child: Text(
                '이전',
                style: TextStyle(color: Colors.black, fontSize: 18.sp, fontFamily: 'NotoSansKR'),
              ),
            ),
          ),
          // 다음/완료 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                ? () async {
                    if (isLastStep) {
                      await _submitSnsRegistration();
                    } else {
                      setState(() => stepIndex++);
                    }
                  }
                : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade500;
                  }
                  return Colors.black;
                }),
                elevation: MaterialStateProperty.all(0),
                shape: MaterialStateProperty.all(
                  const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showError(String msg) async {
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('오류', style: TextStyle(fontSize: 18.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w700)),
        content: Text(msg, style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('닫기', style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
          ),
        ],
      ),
    );
  }

  Future<void> _submitSnsRegistration() async {
    try {
      // SNS 회원가입 API 호출
      final uri = Uri.parse('http://15.165.253.125:3000/user/sns-register');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'snsType': snsType,
          'snsId': snsId,
          'snsUserInfo': snsUserInfo,
          'username': idController.text.trim(),
          'password': pwController.text,
          'name': nameController.text.trim(),
          'birthdate': birthDate != null
            ? '${birthDate!.year}${birthDate!.month.toString().padLeft(2, '0')}${birthDate!.day.toString().padLeft(2, '0')}'
            : null,
          'gender': selectedGender,
          'nationality': selectedNationality,
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'detailed_address': detailaddressController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          // 회원가입 성공 - 완료 페이지로 이동
          Navigator.pushReplacementNamed(context, '/account_user_complete');
        } else {
          throw Exception(responseData['message'] ?? '회원가입에 실패했습니다.');
        }
      } else {
        throw Exception('서버 오류가 발생했습니다.');
      }
    } catch (e) {
      await _showError('회원가입 실패\n${e.toString()}');
    }
  }
}