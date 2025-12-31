import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../components/top_nv_account.dart';
import '../../components/animated_text_lines.dart';
import '../../components/popup/popup_address.dart';
import '../../components/popup/popup_birthday.dart';
import '../../components/popup/popup_combo_box.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'package:trustjob/main_container.dart'; // ✅ 데일리 탭 이동을 위해 추가

/// SNS 통합 회원가입 화면 (기업회원용)
/// 구글, 네이버, 애플, 카카오에서 제공받은 정보는 자동 입력되고
/// 부족한 정보만 사용자가 입력하도록 함
class AccountSnsCorpUnified extends StatefulWidget {
  const AccountSnsCorpUnified({super.key});

  @override
  State<AccountSnsCorpUnified> createState() => _AccountSnsCorpUnifiedState();
}

class _AccountSnsCorpUnifiedState extends State<AccountSnsCorpUnified> {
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

  // 기업 정보 컨트롤러들
  final corpnameController = TextEditingController();
  final FocusNode corpnameFocusNode = FocusNode();
  final ownerNameController = TextEditingController();
  final FocusNode ownerNameFocusNode = FocusNode();
  final corpCodeController = TextEditingController();
  final FocusNode corpCodeFocusNode = FocusNode();
  final phoneController = TextEditingController();
  final FocusNode phoneFocusNode = FocusNode();

  // 상태 변수들
  bool showError = false;
  bool _showPassword = false;
  Timer? _debounce;
  String? lastCheckedId;
  bool? isIdDuplicate;
  String? duplicateCheckMessage;

  // 사업자번호 관련
  bool _bizNoDuplicate = false;
  Timer? _bizNoDebounce;
  bool _bizChecking = false;
  bool _bizChecked = false;

  // 전화번호 중복 체크 관련
  Timer? _phoneDebounce;
  String? lastCheckedPhone;
  bool? isPhoneDuplicate;
  String? phoneDuplicateMessage;
  bool _phoneChecking = false;

  bool phoneAutoFilled = false; // 전화번호가 SNS에서 자동으로 입력되었는지 여부

  // 생년월일, 성별, 국적
  DateTime? birthDate;
  String? selectedGender;
  String? selectedNationality;

  // SNS 정보
  String snsType = '';  // google, naver, apple, kakao
  String snsId = '';
  Map<String, dynamic> snsUserInfo = {};

  final ValueNotifier<String> focusLabel = ValueNotifier('업체 정보를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    corpnameFocusNode.requestFocus();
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

    phoneController.addListener(() {
      final phone = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (_phoneDebounce?.isActive ?? false) _phoneDebounce?.cancel();

      if (phone.length == 11 && phone != lastCheckedPhone) {
        _phoneDebounce = Timer(const Duration(milliseconds: 500), () {
          lastCheckedPhone = phone;
          _checkPhoneDuplicate(phone);
        });
      } else if (phone.length != 11) {
        setState(() {
          isPhoneDuplicate = null;
          phoneDuplicateMessage = null;
        });
      }
    });

    corpCodeController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _bizNoDebounce?.cancel();
    _phoneDebounce?.cancel();
    // 컨트롤러들 해제
    idController.dispose();
    pwController.dispose();
    repwController.dispose();
    addressController.dispose();
    detailaddressController.dispose();
    corpnameController.dispose();
    ownerNameController.dispose();
    corpCodeController.dispose();
    phoneController.dispose();

    // 포커스 노드들 해제
    idFocusNode.dispose();
    pwFocusNode.dispose();
    repwFocusNode.dispose();
    addressFocusNode.dispose();
    detailaddressFocusNode.dispose();
    corpnameFocusNode.dispose();
    ownerNameFocusNode.dispose();
    corpCodeFocusNode.dispose();
    phoneFocusNode.dispose();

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
      // 대표자명 자동 입력
      if (snsUserInfo['name']?.isNotEmpty == true) {
        ownerNameController.text = snsUserInfo['name'];
      } else if (snsUserInfo['googleDisplayName']?.isNotEmpty == true) {
        ownerNameController.text = snsUserInfo['googleDisplayName'];
      }

      // 이메일을 아이디로 사용 (구글의 경우)
      if (snsUserInfo['googleEmail']?.isNotEmpty == true) {
        idController.text = snsUserInfo['googleEmail'];
      }

      // 휴대폰 번호 자동 입력 (SNS에서 제공하는 경우)
      String? rawPhone;
      if (snsUserInfo['mobile']?.isNotEmpty == true) {
        rawPhone = snsUserInfo['mobile'];
      } else if (snsUserInfo['phoneNumber']?.isNotEmpty == true) {
        rawPhone = snsUserInfo['phoneNumber'];
      } else if (snsUserInfo['phone']?.isNotEmpty == true) {
        rawPhone = snsUserInfo['phone'];
      }

      if (rawPhone != null) {
        // 숫자만 추출
        String cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
        // 국가코드 82로 시작하면 0으로 변환 (821012345678 -> 01012345678)
        if (cleanPhone.startsWith('82') && cleanPhone.length > 10) {
          cleanPhone = '0${cleanPhone.substring(2)}';
        }
        phoneController.text = cleanPhone;
        phoneAutoFilled = true;
      }

      // ✅ 성별 자동 입력
      final gender = snsUserInfo['gender'];
      if (gender != null && gender.toString().isNotEmpty) {
        final genderStr = gender.toString().toLowerCase();
        if (genderStr == 'male' || genderStr == 'm') {
          selectedGender = 'male';
        } else if (genderStr == 'female' || genderStr == 'f') {
          selectedGender = 'female';
        }
      }

      // ✅ 생년월일 자동 입력
      final birthYear = snsUserInfo['birthYear'] ?? snsUserInfo['birthyear'];
      final birthday = snsUserInfo['birthday'];

      if (birthYear != null && birthYear.toString().isNotEmpty) {
        try {
          int year = int.parse(birthYear.toString());
          int month = 1;
          int day = 1;

          if (birthday != null && birthday.toString().isNotEmpty) {
            // 카카오: MMDD, 네이버: MM-DD
            String bdStr = birthday.toString().replaceAll('-', '');
            if (bdStr.length >= 4) {
              month = int.parse(bdStr.substring(0, 2));
              day = int.parse(bdStr.substring(2, 4));
            }
          }

          birthDate = DateTime(year, month, day);
        } catch (e) {
          // 생년월일 파싱 오류 무시
        }
      }

      // 카카오의 경우 닉네임을 아이디로 사용하거나 별도 생성
      if (snsType == 'kakao' && idController.text.isEmpty) {
        idController.text = '${snsType}_${snsId}_corp';
      }

      // 애플의 경우 고유 식별자 기반으로 아이디 생성
      if (snsType == 'apple' && idController.text.isEmpty) {
        idController.text = 'apple_corp_${DateTime.now().millisecondsSinceEpoch}';
      }

      // 네이버의 경우 네이버 ID 기반으로 아이디 생성
      if (snsType == 'naver' && idController.text.isEmpty) {
        idController.text = 'naver_corp_${snsId}';
      }
    });
  }

  /// 전화번호 중복 체크
  Future<void> _checkPhoneDuplicate(String phone) async {
    if (phone.length != 11) return;

    setState(() {
      _phoneChecking = true;
      isPhoneDuplicate = null;
      phoneDuplicateMessage = null;
    });

    try {
      // 기업회원용 전화번호 중복 체크 API (없다면 일반 API 사용)
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/company/check-phone?phone=$phone');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final isDup = decoded['duplicate'] == true;

        setState(() {
          isPhoneDuplicate = isDup;
          phoneDuplicateMessage = isDup ? '이미 등록된 휴대폰 번호입니다.' : '사용 가능한 휴대폰 번호입니다.';
          _phoneChecking = false;
        });
      } else {
        // API가 없을 경우 서버에서 회원가입 시 체크하도록 함
        setState(() {
          isPhoneDuplicate = null;
          phoneDuplicateMessage = null;
          _phoneChecking = false;
        });
      }
    } catch (e) {
      // API가 없을 경우 서버에서 회원가입 시 체크하도록 함
      setState(() {
        isPhoneDuplicate = null;
        phoneDuplicateMessage = null;
        _phoneChecking = false;
      });
    }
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
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/company/check-username?username=$username');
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

  Future<bool> _checkBizNoDuplicate(String digits) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}/company/check-bizno')
        .replace(queryParameters: {'bizNo': digits});
    final res = await http.get(uri);

    if (res.statusCode != 200) {
      throw Exception('사업자번호 중복 조회 실패: ${res.statusCode} / ${res.body}');
    }

    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final dup = (j['duplicate'] == true);

    setState(() {
      _bizNoDuplicate = dup;
    });
    return !dup;
  }

  bool _isValidBizNoChecksum(String digits) {
    if (!RegExp(r'^\d{10}$').hasMatch(digits)) return false;
    final w = [1,3,7,1,3,7,1,3,5];
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(digits[i]) * w[i];
    }
    sum += ((int.parse(digits[8]) * 5) ~/ 10);
    final check = (10 - (sum % 10)) % 10;
    return check == int.parse(digits[9]);
  }

  Widget _bizNoHelperText(String digits) {
    const hint = '사업자 등록 번호 숫자 10자리 (- 제외)';
    final base = TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w500);

    if (digits.isEmpty) {
      return Text(hint, style: base.copyWith(color: Colors.grey));
    }
    if (digits.length < 10) {
      return Text(hint, style: base.copyWith(color: Colors.red));
    }
    if (_bizNoDuplicate) {
      return Text('이미 등록된 사업자 등록 번호입니다.',
          style: base.copyWith(color: Colors.red));
    }
    return Text(hint, style: base.copyWith(color: Colors.green));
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

    // 대표자명은 백단에서만 유지, UI에는 표시하지 않음

    if (phoneAutoFilled && phoneController.text.isNotEmpty) {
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

    // ✅ 생년월일 자동 입력 표시
    if (birthDate != null && (snsUserInfo['birthYear'] != null || snsUserInfo['birthyear'] != null)) {
      autoFields.add(
        Container(
          padding: EdgeInsets.all(12.w),
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: Colors.purple.shade50,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: Colors.purple.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.purple, size: 20.sp),
              SizedBox(width: 8.w),
              Text('${_getSnsDisplayName()}에서 가져온 생년월일: ${birthDate!.year}.${birthDate!.month.toString().padLeft(2, '0')}.${birthDate!.day.toString().padLeft(2, '0')}',
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.purple.shade700)),
            ],
          ),
        ),
      );
    }

    // ✅ 성별 자동 입력 표시
    if (selectedGender != null && snsUserInfo['gender'] != null) {
      autoFields.add(
        Container(
          padding: EdgeInsets.all(12.w),
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.orange, size: 20.sp),
              SizedBox(width: 8.w),
              Text('${_getSnsDisplayName()}에서 가져온 성별: ${selectedGender == 'male' ? '남성' : '여성'}',
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.orange.shade700)),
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
            title: "${_getSnsDisplayName()} 업체 회원가입",
            highlightedStep: stepIndex + 1,
            totalSteps: 9,
            showBackButton: false,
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
      case 0: // 업체명
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(corpnameFocusNode);
        });
        focusLabel.value = '업체명을\n알려주세요! 🤗';

        return TextField(
          controller: corpnameController,
          focusNode: corpnameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '업체 이름'),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (_canProceedToNextStep()) {
              setState(() => stepIndex++);
            }
          },
        );

      case 1: // 대표자명
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(ownerNameFocusNode);
        });
        focusLabel.value = '대표자 성함을\n입력해주세요!';

        return TextField(
          controller: ownerNameController,
          focusNode: ownerNameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '대표자 성함'),
          onChanged: (value) {
            // 한글만 입력되도록 필터링, 최대 5자
            final filtered = value.replaceAll(RegExp(r'[^ㄱ-ㅎ가-힣]'), '');
            final limited = filtered.length > 5 ? filtered.substring(0, 5) : filtered;
            if (limited != value) {
              ownerNameController.text = limited;
              ownerNameController.selection = TextSelection.fromPosition(
                TextPosition(offset: limited.length),
              );
            }
            setState(() {});
          },
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_canProceedToNextStep()) {
              setState(() => stepIndex++);
            }
          },
        );

      case 2: // 휴대폰 번호
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(phoneFocusNode);
        });
        focusLabel.value = '휴대폰 번호를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: phoneController,
              focusNode: phoneFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              cursorColor: Colors.black,
              keyboardType: TextInputType.phone,
              inputFormatters: [PhoneNumberFormatter()],
              decoration: const InputDecoration(labelText: '휴대폰 번호'),
              onChanged: (value) {
                // 사용자가 직접 입력하기 시작하면 자동 입력 플래그 해제
                if (phoneAutoFilled) {
                  phoneAutoFilled = false;
                }
                setState(() {});
              },
              onSubmitted: (_) {
                if (_canProceedToNextStep()) {
                  setState(() => stepIndex++);
                }
              },
            ),
            if (phoneController.text.replaceAll('-', '').length == 11) ...[
              SizedBox(height: 8.h),
              if (_phoneChecking)
                Text(
                  '확인 중...',
                  style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', color: Colors.grey),
                )
              else if (phoneDuplicateMessage != null)
                Text(
                  phoneDuplicateMessage!,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: 'NotoSansKR',
                    color: isPhoneDuplicate == true ? Colors.red : Colors.green,
                  ),
                ),
            ],
          ],
        );

      case 3: // 생년월일
        focusLabel.value = '생년월일을\n선택해주세요!';

        return GestureDetector(
          onTap: () async {
            final picked = await showKoreanDatePicker(
              context,
              initialDate: birthDate ?? DateTime(2000),
            );
            if (picked != null) {
              setState(() => birthDate = picked);
            }
          },
          child: InputDecorator(
            isEmpty: birthDate == null,
            decoration: const InputDecoration(labelText: '생년월일'),
            child: Text(
              birthDate != null
                  ? '${birthDate!.year}년 ${birthDate!.month}월 ${birthDate!.day}일'
                  : '',
              style: TextStyle(
                  fontSize: 20.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black),
            ),
          ),
        );

      case 4: // 성별
        focusLabel.value = '성별을\n선택해주세요!';

        return _buildPopup(
          label: '성별',
          value: selectedGender == 'male' ? '남성' : selectedGender == 'female' ? '여성' : null,
          items: ['남성', '여성'],
          onSelected: (val) {
            if (val != null) {
              setState(() => selectedGender = val == '남성' ? 'male' : 'female');
            }
          },
        );

      case 5: // 국적
        focusLabel.value = '대한민국 국적이\n아니신가요?';

        return _buildPopup(
          label: '국적',
          value: selectedNationality == 'korean' ? '대한민국' : selectedNationality == 'other' ? '아니에요' : null,
          items: ['대한민국', '아니에요'],
          onSelected: (val) {
            if (val != null) {
              setState(() => selectedNationality = val == '대한민국' ? 'korean' : 'other');
            }
          },
        );

      case 6: // 주소
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(addressFocusNode);
        });
        focusLabel.value = '매칭에 활용되는\n주소를 입력해주세요!';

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

      case 7: // 상세주소
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(detailaddressFocusNode);
        });
        focusLabel.value = '상세 주소를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: detailaddressController,
              focusNode: detailaddressFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '상세 주소'),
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

      case 8: // 사업자등록번호
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(corpCodeFocusNode);
        });
        focusLabel.value = '사업자 등록번호를\n입력해주세요!';

        final _bizDigits = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: corpCodeController,
              focusNode: corpCodeFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              keyboardType: TextInputType.number,
              inputFormatters: [BizNoFormatter()],
              decoration: const InputDecoration(labelText: '사업자 등록 번호'),
              onChanged: (value) {
                final digits = value.replaceAll(RegExp(r'\D'), '');
                if (digits.length == 10) {
                  _bizNoDebounce?.cancel();
                  _bizNoDebounce = Timer(const Duration(milliseconds: 250), () async {
                    if (!mounted) return;
                    setState(() => _bizChecking = true);

                    final isValidChecksum = _isValidBizNoChecksum(digits);
                    if (!isValidChecksum) {
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = false;
                        _bizNoDuplicate = false;
                      });
                      return;
                    }

                    await _checkBizNoDuplicate(digits);
                    if (!mounted) return;
                    setState(() {
                      _bizChecking = false;
                      _bizChecked = true;
                    });
                  });
                } else {
                  setState(() {
                    _bizChecked = false;
                    _bizNoDuplicate = false;
                  });
                }
                setState(() {});
              },
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (_canProceedToNextStep()) {
                  setState(() => stepIndex++);
                }
              },
            ),
            SizedBox(height: 8.h),
            _bizNoHelperText(_bizDigits),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  bool _canProceedToNextStep() {
    switch (stepIndex) {
      case 0: // 업체명
        return corpnameController.text.trim().isNotEmpty;
      case 1: // 대표자명
        return ownerNameController.text.trim().isNotEmpty;
      case 2: // 휴대폰 번호
        final phone = phoneController.text.replaceAll('-', '').trim();
        // 전화번호가 중복이면 진행 불가
        if (isPhoneDuplicate == true) return false;
        return phone.length == 11; // 전화번호 정확히 11자리
      case 3: // 생년월일
        return birthDate != null;
      case 4: // 성별
        return selectedGender != null;
      case 5: // 국적
        return selectedNationality != null;
      case 6: // 주소
        return addressController.text.trim().isNotEmpty;
      case 7: // 상세주소
        return detailaddressController.text.trim().isNotEmpty;
      case 8: // 사업자등록번호
        final digits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');
        return digits.length == 10 &&
               _isValidBizNoChecksum(digits) &&
               _bizChecked &&
               !_bizNoDuplicate;
      default:
        return false;
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 8;
    final isSubmitEnabled = _canProceedToNextStep();
    final buttonText = isLastStep ? '회원가입 완료' : '다음';

    // ✅ 키보드 포커싱 시 버튼과 키보드 간 간격 제거
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0  // 키보드가 올라왔을 때는 추가 패딩 없음
        : mediaQuery.viewPadding.bottom.toDouble(); // 키보드가 없을 때만 시스템 패딩 적용

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          // 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: stepIndex > 0
                ? () => setState(() => stepIndex--)
                : () => _showLoginConfirmDialog(),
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
                  const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                ),
                padding: MaterialStateProperty.all(
                  EdgeInsets.symmetric(vertical: 16.h),
                ),
              ),
              child: Text(
                '이전',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
          // 다음/완료 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                ? () async {
                    if (isLastStep) {
                      await _submitSnsCorpRegistration();
                    } else {
                      setState(() => stepIndex++);
                    }
                  }
                : null,
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                  if (states.contains(MaterialState.disabled)) {
                    return Colors.grey.shade400;
                  }
                  return const Color.fromARGB(255, 234, 179, 73);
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

  Future<void> _showLoginConfirmDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('로그인 화면으로 이동', style: TextStyle(fontSize: 18.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w700, color: Colors.black)),
        content: Text('로그인 화면으로 이동하시겠습니까?', style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', color: Colors.black)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            child: Text('취소', style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', color: Colors.black)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            child: Text('확인', style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );

    if (result == true) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  Widget _buildPopup({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onSelected,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await showPopupComboBox(
          context: context,
          title: label,
          items: items,
        );
        if (result != null) onSelected(result);
      },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(labelText: label),
        child: Text(
          value ?? '',
          style: TextStyle(
              fontSize: 20.sp, fontFamily: 'NotoSansKR', color: Colors.black),
        ),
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

  Future<void> _submitSnsCorpRegistration() async {
    try {
      // 자동 생성된 username: 'sns계정명_{sns이름}'
      String autoGeneratedUsername = '${snsId}_$snsType';

      // SNS 기업 회원가입 API 호출
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/company/sns-register');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'snsType': snsType,
          'snsId': snsId,
          'snsUserInfo': snsUserInfo,
          'username': autoGeneratedUsername,
          'password': '',
          'corp_name': corpnameController.text.trim(),
          'representative_name': ownerNameController.text.trim(),
          'phone': phoneController.text.replaceAll('-', '').trim(),
          'birthdate': birthDate != null
            ? '${birthDate!.year}${birthDate!.month.toString().padLeft(2, '0')}${birthDate!.day.toString().padLeft(2, '0')}'
            : '',
          'gender': selectedGender == 'male' ? 1 : selectedGender == 'female' ? 2 : null,
          'nationality': selectedNationality == 'korean' ? 1 : selectedNationality == 'other' ? 2 : null,
          'business_number': corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          'address': addressController.text.trim(),
          'detailed_address': detailaddressController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          // 회원가입 성공 - corpId 저장 및 currentUserType 설정
          final corpId = responseData['corpId']?.toString() ?? '';
          final prefs = await SharedPreferences.getInstance();
          if (corpId.isNotEmpty) {
            await prefs.setString('corpId', corpId);
          }
          await prefs.setString('currentUserType', 'corp');
          await prefs.setBool('isLoggedIn', true); // ✅ 로그인 상태 저장

          // ✅ 프로필 입력 페이지 대신 데일리 탭으로 바로 이동
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => const MainContainer(
                currentUserType: 'corp',
                initialIndex: 0, // 데일리 탭
              ),
            ),
            (route) => false,
          );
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

/// 사업자번호 포맷터
class BizNoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) digits = digits.substring(0, 10);

    String formatted;
    if (digits.length <= 3) {
      formatted = digits;
    } else if (digits.length <= 5) {
      formatted = '${digits.substring(0,3)}-${digits.substring(3)}';
    } else {
      formatted =
          '${digits.substring(0,3)}-${digits.substring(3,5)}-${digits.substring(5)}';
    }

      return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// 휴대폰 번호 포맷터 (하이픈 자동 입력, 삭제 가능)
class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length > 11) {
      digitsOnly = digitsOnly.substring(0, 11);
    }

    String formatted = digitsOnly;
    if (digitsOnly.length >= 11) {
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3, 7)}-${digitsOnly.substring(7, 11)}';
    } else if (digitsOnly.length >= 7) {
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3, 7)}-${digitsOnly.substring(7)}';
    } else if (digitsOnly.length >= 4) {
      formatted = '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3)}';
    }

    // 마지막 문자가 하이픈이면 제거
    if (formatted.isNotEmpty && formatted[formatted.length - 1] == '-') {
      formatted = formatted.substring(0, formatted.length - 1);
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}