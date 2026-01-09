import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
import 'account_sns_corp_unified.dart'; // ✅ 업체 회원가입 페이지 import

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
  final FocusNode nameFocusNode = FocusNode();
  final phoneController = TextEditingController();
  final FocusNode phoneFocusNode = FocusNode();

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
  bool phoneAutoFilled = false; // 전화번호가 SNS에서 자동으로 입력되었는지 여부

  // 전화번호 중복 체크 관련
  Timer? _phoneDebounce;
  String? lastCheckedPhone;
  bool? isPhoneDuplicate;
  String? phoneDuplicateMessage;
  bool _phoneChecking = false;

  // SNS 정보
  String snsType = '';  // google, naver, apple, kakao
  String snsId = '';
  Map<String, dynamic> snsUserInfo = {};
  List<Map<String, dynamic>> termsAgreed = []; // ✅ 약관 동의 정보

  final ValueNotifier<String> focusLabel = ValueNotifier('회원정보를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    // 첫 번째 스텝을 회원 유형 선택으로 설정
    stepIndex = -1;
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

    detailaddressController.addListener(() {
      if (stepIndex == 6) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _phoneDebounce?.cancel();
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
    nameFocusNode.dispose();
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

      // ✅ 약관 동의 정보 받기
      if (args['termsAgreed'] != null) {
        termsAgreed = List<Map<String, dynamic>>.from(args['termsAgreed'] as List);
      }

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

      // 개인정보 로그 제거됨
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
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/user/check-username?username=$username');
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

  /// 전화번호 중복 체크
  Future<void> _checkPhoneDuplicate(String phone) async {
    if (phone.length != 11) return;

    setState(() {
      _phoneChecking = true;
      isPhoneDuplicate = null;
      phoneDuplicateMessage = null;
    });

    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/register/user/check-phone?phone=$phone');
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
        setState(() {
          isPhoneDuplicate = null;
          phoneDuplicateMessage = null;
          _phoneChecking = false;
        });
      }
    } catch (e) {
      setState(() {
        isPhoneDuplicate = null;
        phoneDuplicateMessage = null;
        _phoneChecking = false;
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

    // 이름은 백단에서만 유지, UI에는 표시하지 않음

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
            title: "${_getSnsDisplayName()} 회원가입",
            highlightedStep: stepIndex == -1 ? 1 : stepIndex + 1,
            totalSteps: stepIndex == -1 ? 1 : 7,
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
      case -1: // 회원 유형 선택
        focusLabel.value = '회원 유형을\n선택해주세요!';
        return _buildAccountTypeSelection();

      case 0: // 주소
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

      case 1: // 상세주소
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

      case 2: // 이름
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(nameFocusNode);
        });
        focusLabel.value = '이름을\n입력해주세요!';

        return TextField(
          controller: nameController,
          focusNode: nameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '이름'),
          onChanged: (value) {
            // 한글만 입력되도록 필터링, 최대 5자
            final filtered = value.replaceAll(RegExp(r'[^ㄱ-ㅎ가-힣]'), '');
            final limited = filtered.length > 5 ? filtered.substring(0, 5) : filtered;
            if (limited != value) {
              nameController.text = limited;
              nameController.selection = TextSelection.fromPosition(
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

      case 3: // 휴대폰 번호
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

      case 4: // 생년월일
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

      case 5: // 성별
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

      case 6: // 국적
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

      default:
        return const SizedBox.shrink();
    }
  }

  /// 회원 유형 선택 UI (account_type.dart 재사용)
  Widget _buildAccountTypeSelection() {
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 40.h),
          _buildAccountTypeCard(
            svgPath: 'assets/icon_img/account/user_type.svg',
            title: '일반 회원',
            description: '채용 공고를 열람하고,\n마음에 드는 업체에 지원할 수 있어요.',
            type: 'user',
          ),
          SizedBox(height: 40.h),
          _buildAccountTypeCard(
            svgPath: 'assets/icon_img/account/corp_type.svg',
            title: '업체 회원',
            description: '업체 인증을 통해\n채용 공고를 등록하고 인재를 찾을 수 있어요.',
            type: 'corp',
          ),
          SizedBox(height: 40.h),
        ],
      ),
    );
  }

  Widget _buildAccountTypeCard({
    required String svgPath,
    required String title,
    required String description,
    required String type,
  }) {
    final paintColor = svgPath.contains('user')
        ? const Color(0xFFD1E8D1)
        : const Color(0xFFFBE3E3);

    return GestureDetector(
      onTap: () async {
        if (type == 'user') {
          // 일반 회원: 현재 페이지에서 계속 진행
          setState(() => stepIndex = 0);
        } else {
          // 업체 회원: account_sns_corp_unified로 이동
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => AccountSnsCorpUnified(),
              settings: RouteSettings(arguments: args),
            ),
          );
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 150.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0.h,
                    left: 0.w,
                    right: 0.w,
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icon_img/account/paint.svg',
                        width: 300.w,
                        height: 180.h,
                        color: paintColor,
                      ),
                    ),
                  ),
                  Center(
                    child: SvgPicture.asset(
                      svgPath,
                      width: 120.w,
                      height: 120.h,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              description,
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.black54,
                height: 1.5.h,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  bool _canProceedToNextStep() {
    switch (stepIndex) {
      case -1: // 회원 유형 선택
        return false; // 선택만 하면 자동으로 진행
      case 0: // 주소
        return addressController.text.trim().isNotEmpty;
      case 1: // 상세주소
        return detailaddressController.text.trim().isNotEmpty;
      case 2: // 이름
        return nameController.text.trim().isNotEmpty;
      case 3: // 휴대폰 번호
        final phone = phoneController.text.replaceAll('-', '').trim();
        // 전화번호가 중복이면 진행 불가
        if (isPhoneDuplicate == true) return false;
        return phone.length == 11; // 전화번호 정확히 11자리
      case 4: // 생년월일
        return birthDate != null;
      case 5: // 성별
        return selectedGender != null;
      case 6: // 국적
        return selectedNationality != null;
      default:
        return false;
    }
  }

  Widget _buildBottomButtons() {
    // 회원 유형 선택 단계에서는 버튼 숨김
    if (stepIndex == -1) {
      return const SizedBox.shrink();
    }

    final isLastStep = stepIndex == 6;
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
                : stepIndex == 0
                  ? () => setState(() => stepIndex = -1) // 주소 단계에서 뒤로가면 회원 유형 선택으로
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
                      await _submitSnsRegistration();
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

  Future<void> _submitSnsRegistration() async {
    try {
      // SNS 타입별 엔드포인트 설정
      String endpoint;
      Map<String, dynamic> requestBody;

      // 생년월일 포맷 변환
      final formattedBirthdate = birthDate != null
        ? '${birthDate!.year}${birthDate!.month.toString().padLeft(2, '0')}${birthDate!.day.toString().padLeft(2, '0')}'
        : '20000101';

      // 성별 변환 (male -> 1, female -> 2)
      final genderValue = selectedGender == 'male' ? 1 : selectedGender == 'female' ? 2 : null;

      // 국적 변환 (korean -> 1, other -> 2)
      final nationalityValue = selectedNationality == 'korean' ? 1 : selectedNationality == 'other' ? 2 : null;

      // ✅ 휴대폰 번호 추출
      final phoneNumber = phoneController.text.replaceAll('-', '').trim();

      switch (snsType) {
        case 'kakao':
          endpoint = '${AppConfig.apiBaseUrl}/login_kakao/register_kakao_user';
          requestBody = {
            'kakaoId': snsId,
            'nickname': snsUserInfo['nickname'] ?? nameController.text.trim(),
            'name': nameController.text.trim(),
            'gender': selectedGender,
            'birthdate': formattedBirthdate,
            'nationality': nationalityValue,
            'address': addressController.text.trim(),
            'detailedAddress': detailaddressController.text.trim(),
            'phone': phoneNumber,
            'termsAgreed': termsAgreed, // ✅ 약관 동의 정보 추가
          };
          break;

        case 'naver':
          endpoint = '${AppConfig.apiBaseUrl}/login_naver/register_naver_user';
          requestBody = {
            'naverId': snsId,
            'name': nameController.text.trim(),
            'gender': genderValue,
            'birthdate': formattedBirthdate,
            'nationality': nationalityValue,
            'address': addressController.text.trim(),
            'detailedAddress': detailaddressController.text.trim(),
            'mobile': phoneNumber,
            'termsAgreed': termsAgreed, // ✅ 약관 동의 정보 추가
          };
          break;

        case 'google':
          endpoint = '${AppConfig.apiBaseUrl}/login_google/register_google_user';
          requestBody = {
            'email': snsUserInfo['googleEmail'] ?? snsUserInfo['email'] ?? '',
            'googleUid': snsId,
            'name': nameController.text.trim(),
            'gender': genderValue,
            'birthdate': formattedBirthdate,
            'nationality': nationalityValue,
            'address': addressController.text.trim(),
            'detailedAddress': detailaddressController.text.trim(),
            'phone': phoneNumber,
            'termsAgreed': termsAgreed, // ✅ 약관 동의 정보 추가
          };
          break;

        case 'apple':
          endpoint = '${AppConfig.apiBaseUrl}/login_apple/register_apple_user';
          requestBody = {
            'appleUid': snsId,
            'email': snsUserInfo['email'] ?? '',
            'name': nameController.text.trim(),
            'gender': genderValue,
            'birthdate': formattedBirthdate,
            'nationality': nationalityValue,
            'address': addressController.text.trim(),
            'detailedAddress': detailaddressController.text.trim(),
            'phone': phoneNumber,
            'termsAgreed': termsAgreed, // ✅ 약관 동의 정보 추가
          };
          break;

        default:
          throw Exception('지원하지 않는 SNS 타입입니다: $snsType');
      }

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        if (responseData['message']?.contains('성공') == true || responseData['id'] != null) {
          // 회원가입 성공 - userId 저장 후 경력 입력 페이지로 이동
          final userId = responseData['id']?.toString() ?? '';

          // ✅ userId와 isLoggedIn을 SharedPreferences에 저장
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('userId', userId);
          await prefs.setString('currentUserType', 'user');
          await prefs.setBool('isLoggedIn', true); // 로그인 상태 저장

          // ✅ 프로필 입력 페이지 대신 데일리 탭으로 바로 이동
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => const MainContainer(
                currentUserType: 'user',
                initialIndex: 0, // 데일리 탭
              ),
            ),
            (route) => false,
          );
        } else {
          throw Exception(responseData['message'] ?? '회원가입에 실패했습니다.');
        }
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? '서버 오류가 발생했습니다.');
      }
    } catch (e) {
      await _showError('회원가입 실패\n${e.toString()}');
    }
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