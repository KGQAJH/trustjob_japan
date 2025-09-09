import 'package:flutter/material.dart';
import '../components/top_nv_account.dart';
import 'package:flutter/cupertino.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../popup/popup_address.dart';





class AccountCorpProof extends StatefulWidget {
  const AccountCorpProof({super.key});

  @override
  State<AccountCorpProof> createState() =>
      _AccountCorpProofState();
}

class _AccountCorpProofState extends State<AccountCorpProof> {
  int stepIndex = 0;

  final corpnameController = TextEditingController();
  final FocusNode corpnameFocusNode = FocusNode();

  final ownerNameController = TextEditingController();   // ✅ 대표자명
  final FocusNode ownerNameFocusNode = FocusNode();

  final addressController = TextEditingController();     // ✅ 주소(사업장 소재지)
  final FocusNode addressFocusNode = FocusNode();

  final corpCodeController = TextEditingController();
  final FocusNode corpCodeFocusNode = FocusNode();

  final detailaddressController = TextEditingController(); // ✅ 상세주소
  final FocusNode detailaddressFocusNode = FocusNode();

  String? errorMessage;
  PlatformFile? pickedFile;
  bool isTimerRunning = false;
  int timerSeconds = 180;
  String? _smsVerificationId;
  bool _popupIsOpen = false;
  DateTime? uploadedAt; // 업로드 시간 저장 변수



  Timer? _timer;

  final ValueNotifier<String> focusLabel = ValueNotifier('업체정보를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    corpnameFocusNode.requestFocus();

    corpCodeController.addListener(() {
      setState(() {}); // 조건 없이 무조건 갱신
    });
  }

  @override
  void dispose() {
    corpnameController.dispose();
    ownerNameController.dispose();   // ✅ 추가
    addressController.dispose();     // ✅ 추가
    detailaddressController.dispose();
    corpCodeController.dispose();
    _timer?.cancel();
    super.dispose();
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start, // ✅ 필수
        children: [
          TopNavigationAccount(
            title: "업체정보",
            highlightedStep: 3,   // 현재 2단계 (0~totalSteps)
            totalSteps: 6,        // 전체 5단계
            showBackButton: true, // 백 버튼 보이게
            onBack: () {
              Navigator.pop(context);
            },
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
      focusLabel.value = '업체명을\n알려주세요! 🤗';
      return TextField(
        controller: corpnameController,
        focusNode: corpnameFocusNode,
        style: TextStyle(fontSize: 20.sp),
        decoration: const InputDecoration(labelText: '업체 이름'),
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (corpnameController.text.trim().isNotEmpty) {
            setState(() {
              stepIndex++;
            });
          }
        },
      );

    case 1:
      focusLabel.value = '대표자 성함을\n알려주세요! 😝';
      return TextField(
        controller: ownerNameController,
        focusNode: ownerNameFocusNode,
        style: TextStyle(fontSize: 20.sp),
        decoration: const InputDecoration(labelText: '대표자 성함'),
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (ownerNameController.text.trim().isNotEmpty) {
            setState(() {
              stepIndex++;
            });
          }
        },
      );

    case 2:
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

    case 3:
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
              if (detailaddressController.text.trim().isNotEmpty) {
                setState(() => stepIndex++);
              }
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

    case 4:
      focusLabel.value = '사업자 등록번호를\n입력해주세요!';
      final _bizDigits = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final _showBizError = _bizDigits.isNotEmpty && (!RegExp(r'^\d{10}$').hasMatch(_bizDigits) || !_isValidBizNoChecksum(_bizDigits));

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: corpCodeController,
            focusNode: corpCodeFocusNode,
            style: TextStyle(fontSize: 20.sp),
            keyboardType: TextInputType.number,
            inputFormatters: [BizNoFormatter()],
            decoration: const InputDecoration(labelText: '사업자 등록 번호'),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              final digits = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');
              if (digits.length == 10 && _isValidBizNoChecksum(digits)) {
                setState(() => stepIndex++);
              }
            },
          ),

          if (_showBizError)
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text('유효하지 않은 사업자등록번호예요. 숫자 10자리/체크섬을 확인해주세요.',
                  style: TextStyle(color: Colors.red, fontSize: 14.sp)),
            )
          else if (errorMessage != null)
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(errorMessage!, style: TextStyle(color: Colors.red)),
            ),
        ],
      );

    case 5:
      focusLabel.value = '사업자 등록증을\n첨부해주세요! 📝';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pickedFile != null)
            Container(
              height: 300.h,
              width: double.infinity,
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 왼쪽 썸네일 / 아이콘
                  if (['jpg', 'jpeg', 'png']
                      .contains(pickedFile!.extension?.toLowerCase()))
                    Image.file(
                      File(pickedFile!.path!),
                      height: 280.h,
                      width: 180.w,
                      fit: BoxFit.cover,
                    )
                  else
                    Icon(Icons.insert_drive_file,
                        size: 180.w, color: Colors.grey),

                  SizedBox(width: 12.w),

                  // 오른쪽 텍스트
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "${pickedFile!.name} (${(pickedFile!.size / 1024).toStringAsFixed(1)} KB)",
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        if (uploadedAt != null)
                          Text(
                            "업로드: ${uploadedAt!.year}-${uploadedAt!.month.toString().padLeft(2, '0')}-${uploadedAt!.day.toString().padLeft(2, '0')} "
                            "${uploadedAt!.hour.toString().padLeft(2, '0')}:${uploadedAt!.minute.toString().padLeft(2, '0')}:${uploadedAt!.second.toString().padLeft(2, '0')}",
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          SizedBox(height: 12.h),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                );
                if (result != null && result.files.isNotEmpty) {
                  setState(() {
                    pickedFile = result.files.first;
                    uploadedAt = DateTime.now().toLocal();
                  });
                  // ✅ 선택 직후 캐시 저장
                  await saveCertificationCache();
                  print('선택한 파일 경로: ${pickedFile!.path}');
                }
              },
              icon: const Icon(Icons.attach_file, color: Colors.white),
              label: Text(
                pickedFile == null ? '파일 찾기' : '다시 선택',
                style: const TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                padding: EdgeInsets.symmetric(vertical: 14.h),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'jpg, png, pdf 파일 형식만 첨부 가능하며, 심사에 약 1~3일정도 소요될 수 있습니다.',
            style: TextStyle(fontSize: 14.sp, color: Colors.grey),
          ),
        ],
      );



    default:
      return const SizedBox.shrink();
  }
}


  void verifyPhoneNumber() async {
    // ✅ 테스트 중: 아무 것도 하지 않음
    debugPrint('[TEST MODE] verifyPhoneNumber() skipped');
    
    // 실제 기능은 아래 주석 처리
    /*
    final rawPhone = phoneController.text.replaceAll('-', '').trim();
    final formattedPhone = '+82${rawPhone.substring(1)}';

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) {
          setState(() {
            errorMessage = '자동 인증: ${credential.smsCode}';
          });
        },
        verificationFailed: (e) {
          setState(() {
            errorMessage = '인증 실패: ${e.message}';
          });
        },
        codeSent: (verificationId, _) {
          setState(() {
            _smsVerificationId = verificationId;
            errorMessage = null;
          });
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _smsVerificationId = verificationId;
        },
      );
    } catch (e) {
      errorMessage = '오류 발생: $e';
    }
    */
  }



  Future<bool> verifyAuthCode() async {
    final code = corpCodeController.text.trim();

    // ✅ 테스트용 코드: 123456 입력 시 무조건 성공
    if (code == '0000000000000') {
      setState(() {
        errorMessage = null;
      });
      return true;
    }

    // 🔻 아래는 실제 Firebase 인증이 필요한 상황에서만 사용됨 (실기기에서만 유효)
    /*
    if (_smsVerificationId == null || code.isEmpty) {
      setState(() {
        errorMessage = '인증번호를 입력해주세요.';
      });
      return false;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _smsVerificationId!,
        smsCode: code,
      );
      await _auth.signInWithCredential(credential);
      setState(() {
        errorMessage = null;
      });
      return true;
    } catch (e) {
      setState(() {
        errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
      });
      return false;
    }
    */

    // ✅ 기본 실패 처리
    setState(() {
      errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
    });
    return false;
  }






  Future<void> saveCertificationCache() async {
    final prefs = await SharedPreferences.getInstance();
    final corpName = corpnameController.text.trim();
    final ownerName = ownerNameController.text.trim();        // ✅ 대표자명
    final addr = addressController.text.trim();               // ✅ 주소
    final addrDetail = detailaddressController.text.trim();   // ✅ 상세주소
    final bizNo = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

    // 호환 키
    await prefs.setString('corp_name', corpName);
    await prefs.setString('corpname', corpName);

    await prefs.setString('owner_name', ownerName);           // ✅ 추가
    await prefs.setString('corp_address', addr);              // ✅ 추가
    await prefs.setString('corp_address_detail', addrDetail); // ✅ 추가

    await prefs.setString('business_number', bizNo);

    if (pickedFile?.path != null) {
      await prefs.setString('proof_file', pickedFile!.path!);
    }
  }

  bool _isValidBizNoChecksum(String digits) {
  // 숫자만 10자리 전제
    if (!RegExp(r'^\d{10}$').hasMatch(digits)) return false;
    final w = [1,3,7,1,3,7,1,3,5]; // 가중치
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(digits[i]) * w[i];
    }
    sum += ((int.parse(digits[8]) * 5) ~/ 10);
    final check = (10 - (sum % 10)) % 10;
    return check == int.parse(digits[9]);
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 5;
    final _bizDigits = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final isAuthCodeValid = _bizDigits.length == 10 && _isValidBizNoChecksum(_bizDigits);

    final isSubmitEnabled = () {
      switch (stepIndex) {
        case 0: // 업체명
          return corpnameController.text.trim().isNotEmpty;
        case 1: // 대표자명
          return ownerNameController.text.trim().isNotEmpty;
        case 2: // 주소 (팝업으로 값이 들어오면 자동 진행되지만, 수동 처리 대비)
          return addressController.text.trim().isNotEmpty;
        case 3: // 상세 주소
          return detailaddressController.text.trim().isNotEmpty;
        case 4: // 사업자등록번호
          return isAuthCodeValid;
        case 5: // 파일 첨부 (선택 제출 허용)
          return true;
        default:
          return false;
      }
    }();


    // 🔹 버튼 텍스트
    final buttonText = () => isLastStep ? '확인' : '다음';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Row(
        children: [
          // ⬅ 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: stepIndex > 0 ? () => setState(() => stepIndex--) : null,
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
          // ➡ 다음 / 확인 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                ? () async {
                    await saveCertificationCache();

                    if (isLastStep) {
                      // ✅ 마지막 단계 처리
                      if (pickedFile != null) {
                        print("파일 제출: ${pickedFile!.path}");
                        // TODO: 파일 업로드 & DB 저장
                      } else {
                        print("파일 미제출: DB에 '없음' 상태 저장");
                        // TODO: DB에 없음 상태 저장
                      }
                      Navigator.pushNamed(context, '/account_corp_certification');
                    } else {
                      setState(() => stepIndex++);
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
                buttonText(),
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
}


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

