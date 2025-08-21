import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../components/top_nv_account.dart';
import '../popup/popup_combo_box.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart'; // ✅ 올바른 패키지
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../popup/popup_birthday.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';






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
  final corpCodeController = TextEditingController();
  final FocusNode corpCodeFocusNode = FocusNode(); // 👈 필드에 추가
  final FirebaseAuth _auth = FirebaseAuth.instance;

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
      focusLabel.value = '사업자 등록번호를\n입력해주세요!';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: corpCodeController,
            focusNode: corpCodeFocusNode,
            style: TextStyle(fontSize: 20.sp),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: '사업자 등록 번호'),
          ),
          if (errorMessage != null)
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(errorMessage!, style: TextStyle(color: Colors.red)),
            ),
        ],
      );

    case 2:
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
    // 숫자만 추출 (하이픈/공백 제거)
    final bizNo = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

    // ✅ 서버가 기대하는 키로 저장 (호환 위해 둘 다)
    await prefs.setString('corp_name', corpName);
    await prefs.setString('corpname', corpName);

    await prefs.setString('business_number', bizNo);

    // 파일이 있으면 경로 저장 (업로드 URL이 있으면 URL을 저장)
    if (pickedFile?.path != null) {
      await prefs.setString('proof_file', pickedFile!.path!);
    }
  }



  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 2;
    final isAuthCodeValid =
      corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '').length == 10;

    final isSubmitEnabled = () {
      switch (stepIndex) {
        case 0:
          return corpnameController.text.trim().isNotEmpty;
        case 1:
          return isAuthCodeValid;
        case 2:
          return true; // 파일 여부 상관없이 클릭 가능
        default:
          return false;
      }
    }();

    // 🔹 남은 시간 포맷
    String formatTimer(int seconds) {
      final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
      final secs = (seconds % 60).toString().padLeft(2, '0');
      return '$minutes:$secs';
    }

    // 🔹 버튼 텍스트
    final buttonText = () {
      if (stepIndex == 2) {
        return pickedFile != null ? '확인' : '다음';
      }
      return isLastStep
          ? (isTimerRunning ? '확인 (${formatTimer(timerSeconds)})' : '확인')
          : '다음';
    }();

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

                      if (stepIndex == 2) {
                        if (pickedFile != null) {
                          // 파일 제출 O
                          print("파일 제출: ${pickedFile!.path}");
                          // TODO: 파일 업로드 & DB에 저장
                        } else {
                          // 파일 제출 X
                          print("파일 미제출: DB에 '없음' 상태 저장");
                          // TODO: DB에 없음 상태 저장
                        }
                        Navigator.pushNamed(context, '/account_corp_certification');
                      }
                      else if (isLastStep) {
                        final success = await verifyAuthCode();
                        if (success) {
                          Navigator.pushNamed(
                            context,
                            '/account_user_info',
                          );
                        } else {
                          setState(() {
                            errorMessage = '⚠️ 전달드린 인증번호가 아니에요!';
                          });
                        }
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
}


class NumberFormatter extends TextInputFormatter {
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
      formatted =
          '${digitsOnly.substring(0, 3)}-${digitsOnly.substring(3)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}