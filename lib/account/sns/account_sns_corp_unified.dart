import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import '../../components/top_nv_account.dart';
import '../../components/animated_text_lines.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // MediaType을 위해 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import '../../api/services/ocr_service.dart';
import '../../api/services/ocr_result.dart';
import '../../components/popup/msgbox_ocr.dart';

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

  // 컨트롤러들 (SNS 회원가입에서는 아이디/비밀번호 불필요)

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

  // 사업자번호 관련
  bool _bizNoDuplicate = false;
  Timer? _bizNoDebounce;
  bool _bizChecking = false;
  bool _bizChecked = false;
  bool _bizGovApiChecked = false; // ✅ 정부 API 조회 완료 여부
  bool _bizGovApiChecking = false; // ✅ 정부 API 조회 진행 상태
  bool _bizGovApiAttempted = false; // ✅ 정부 API 조회 시도 여부 (조회하기 버튼 클릭 여부)

  // 전화번호 중복 체크 관련
  Timer? _phoneDebounce;
  String? lastCheckedPhone;
  bool? isPhoneDuplicate;
  String? phoneDuplicateMessage;
  bool _phoneChecking = false;

  bool phoneAutoFilled = false; // 전화번호가 SNS에서 자동으로 입력되었는지 여부
  bool ownerNameAutoFilled = false; // 대표자명이 SNS에서 자동으로 입력되었는지 여부

  // 사업자등록증 관련
  PlatformFile? pickedFile;
  DateTime? uploadedAt;
  bool _ocrPassed = false;
  OcrResult? _ocrResult;
  String _attachBtnText = '파일 찾기';
  int _proofOk = 0; // 사업자등록증 인증 상태: 0(미등록/0-1개 일치), 2(2개 일치), 3(3개 일치)
  late final OcrService _ocrService;

  // SNS 정보
  String snsType = '';  // google, naver, apple, kakao
  String snsId = '';
  Map<String, dynamic> snsUserInfo = {};

  final ValueNotifier<String> focusLabel = ValueNotifier('업체 정보를 입력해주세요.');

  @override
  void initState() {
    super.initState();
    _ocrService = OcrService(serverBase: AppConfig.apiBaseUrl);
    corpnameFocusNode.requestFocus();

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
    _bizNoDebounce?.cancel();
    _phoneDebounce?.cancel();
    // 컨트롤러들 해제
    corpnameController.dispose();
    ownerNameController.dispose();
    corpCodeController.dispose();
    phoneController.dispose();

    // 포커스 노드들 해제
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
        ownerNameAutoFilled = true;
      } else if (snsUserInfo['googleDisplayName']?.isNotEmpty == true) {
        ownerNameController.text = snsUserInfo['googleDisplayName'];
        ownerNameAutoFilled = true;
      } else {
        // SNS에서 대표자명을 가져오지 못한 경우, 사용자가 직접 입력할 수 있도록 함
        ownerNameAutoFilled = false;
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

      // 생년월일, 성별, 국적은 SNS 업체 회원가입에서 불필요하므로 제거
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

  // 비밀번호 검증은 SNS 회원가입에서 불필요

  // 아이디 중복 체크는 SNS 회원가입에서 불필요

  Future<bool> _checkBizNoDuplicate(String digits) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}/company/check-bizno')
        .replace(queryParameters: {'bizNo': digits});
    
    // 타임아웃 설정 (10초)
    final res = await http.get(uri).timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        throw TimeoutException('사업자번호 중복 조회 타임아웃');
      },
    );

    if (res.statusCode != 200) {
      throw Exception('사업자번호 중복 조회 실패: ${res.statusCode} / ${res.body}');
    }

    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final dup = (j['duplicate'] == true);

    // setState는 호출하지 않고 값만 반환 (onChanged에서 한 번에 처리)
    return !dup;
  }

  bool _isValidBizNoChecksum(String digits) {
    if (!RegExp(r'^\d{10}$').hasMatch(digits)) return false;

    final weights = [1, 3, 7, 1, 3, 7, 1, 3];
    int sum = 0;
    for (int i = 0; i < weights.length; i++) {
      sum += int.parse(digits[i]) * weights[i];
    }

    final ninth = int.parse(digits[8]) * 5;
    sum += (ninth ~/ 10) + (ninth % 10);

    final check = (10 - (sum % 10)) % 10;
    return check == int.parse(digits[9]);
  }

  Widget _bizNoHelperText(String digits) {
    final base = TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w500);

    Widget textWidget;
    String messageKey; // 애니메이션 재실행을 위한 키

    // 1. 10자리 미만 또는 빈 값
    if (digits.isEmpty) {
      messageKey = 'empty';
      textWidget = Row(
        children: [
          Icon(Icons.remove, color: Colors.grey, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 번호 숫자 10자리 (- 제외)',
            style: base.copyWith(color: Colors.grey),
          ),
        ],
      );
    } else if (digits.length < 10) {
      messageKey = 'less_than_10';
      textWidget = Row(
        children: [
          Icon(Icons.remove, color: Colors.grey, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 번호 숫자 10자리 (- 제외)',
            style: base.copyWith(color: Colors.grey),
          ),
        ],
      );
    }
    // 2. 정부 API 조회 중 (최우선)
    else if (_bizGovApiChecking) {
      messageKey = 'api_checking';
      textWidget = Text(
        '확인 중...',
        style: base.copyWith(color: Colors.grey),
      );
    }
    // 3. 체크섬/중복 체크 중
    else if (_bizChecking) {
      messageKey = 'checking';
      textWidget = Text(
        '확인 중...',
        style: base.copyWith(color: Colors.grey),
      );
    }
    // 4. 중복 체크 완료 - 중복 있음
    else if (_bizNoDuplicate) {
      messageKey = 'duplicate';
      textWidget = Text(
        '이미 등록된 사업자 등록 번호입니다.',
        style: base.copyWith(color: Colors.red),
      );
    }
    // 5. 정부 API 조회 완료 - 성공
    else if (_bizGovApiChecked) {
      messageKey = 'api_checked_success';
      textWidget = Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 조회 완료!',
            style: base.copyWith(color: Colors.green),
          ),
        ],
      );
    }
    // 6. 정부 API 조회 완료 - 실패 (조회하기 버튼 클릭 후)
    else if (_bizChecked && !_bizGovApiChecked && !_bizGovApiChecking && _bizGovApiAttempted) {
      messageKey = 'api_checked_fail';
      textWidget = Row(
        children: [
          Icon(Icons.remove_circle, color: Colors.red, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '조회되지 않는 사업자 등록 번호입니다',
            style: base.copyWith(color: Colors.red),
          ),
        ],
      );
    }
    // 7. 로컬 검증 완료 (체크섬 통과, 중복 아님) - 조회하기 버튼 활성화 상태
    else if (_bizChecked && !_bizNoDuplicate) {
      messageKey = 'valid';
      textWidget = Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 번호 숫자 10자리 (- 제외)',
            style: base.copyWith(color: Colors.green),
          ),
        ],
      );
    }
    // 8. 10자리 입력했지만 체크섬 검증 실패 또는 아직 검증 전
    else if (digits.length == 10) {
      messageKey = 'checksum_failed_or_waiting';
      textWidget = Row(
        children: [
          Icon(Icons.remove_circle_outline, color: Colors.grey, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 번호 숫자 10자리 (- 제외)',
            style: base.copyWith(color: Colors.grey),
          ),
        ],
      );
    }
    // 9. 기타
    else {
      messageKey = 'default';
      textWidget = Row(
        children: [
          Icon(Icons.remove_circle_outline, color: Colors.grey, size: 16.sp),
          SizedBox(width: 4.w),
          Text(
            '사업자 등록 번호 숫자 10자리 (- 제외)',
            style: base.copyWith(color: Colors.grey),
          ),
        ],
      );
    }

    // 왼쪽에서 오른쪽으로 나타나는 애니메이션 (메시지 변경 시마다 재실행)
    return TweenAnimationBuilder<double>(
      key: ValueKey(messageKey), // 메시지 변경 시 애니메이션 재실행
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: value,
            child: textWidget,
          ),
        );
      },
    );
  }

  /// 사업자등록증 업로드 및 OCR 처리
  Future<void> _uploadAndOcrWithDialog(
      ValueNotifier<OcrJudgeState> dialogState) async {
    if (pickedFile?.path == null || _ocrPassed) return;

    setState(() {
      _ocrPassed = false;
      _ocrResult = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final file = File(pickedFile!.path!);
      if (!await file.exists()) {
        throw Exception('파일이 존재하지 않습니다: ${pickedFile!.path}');
      }
      final fileBytes = await file.readAsBytes();
      final fileName = pickedFile!.name;

      final uploadReq = http.MultipartRequest(
          'POST', Uri.parse('${AppConfig.apiBaseUrl}/ocr/uploadProof'));

      final mimeType = fileName.toLowerCase().endsWith('.pdf')
          ? 'application/pdf'
          : fileName.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg';

      uploadReq.files.add(http.MultipartFile.fromBytes('file', fileBytes,
          filename: fileName, contentType: MediaType.parse(mimeType)));

      final uploadRes = await uploadReq.send();
      final uploadBody = await uploadRes.stream.bytesToString();

      if (uploadRes.statusCode != 200) {
        throw Exception('증빙 업로드 실패: ${uploadRes.statusCode} / $uploadBody');
      }
      final uploadJson = json.decode(uploadBody) as Map<String, dynamic>;

      final fileUrl = (uploadJson['url'] ?? uploadJson['fileUrl']) as String?;
      final s3Key = uploadJson['s3Key'] as String?;

      if (fileUrl == null || fileUrl.isEmpty) {
        throw Exception('업로드 응답에 파일 URL이 없습니다.');
      }
      await prefs.setString('proof_file', fileUrl);
      await prefs.setString('proof_file_url', fileUrl);
      if (s3Key != null) await prefs.setString('proof_file_s3key', s3Key);

      // OCR
      final ocrRes = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/ocr/inferByUrl'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'fileUrl': fileUrl}),
      );
      if (ocrRes.statusCode != 200) {
        throw Exception('OCR 서버 오류: ${ocrRes.statusCode} / ${ocrRes.body}');
      }
      final ocrJson = json.decode(ocrRes.body) as Map<String, dynamic>;
      if (ocrJson['success'] != true) {
        throw Exception('OCR 실패: ${ocrJson['message'] ?? 'unknown'}');
      }

      final data = (ocrJson['data'] ?? {}) as Map<String, dynamic>;
      _ocrResult = OcrResult(
        name: data['name'],
        owner: data['owner'],
        bizNo: data['bizNo'],
        bizNoRaw: data['bizNoRaw'],
        address: data['address'],
        openDate: null,
        fileUrl: fileUrl,
      );

      // OCR 결과와 입력값 비교 (주소 제외)
      final detail = _ocrService.compareDetail(
        ocr: _ocrResult!,
        inputName: corpnameController.text,
        inputOwner: ownerNameController.text,
        inputAddress: '', // 주소는 비교하지 않음
        inputBizNo: corpCodeController.text,
        inputOpenDate8: null,
      );

      final bool bizOk = detail.bizOk;
      final bool nameOk = detail.nameOk;
      final bool ownerOk = detail.ownerOk;

      // 일치 개수 계산 및 proof_ok 설정
      int matchCount = 0;
      if (nameOk) matchCount++;
      if (ownerOk) matchCount++;
      if (bizOk) matchCount++;

      setState(() {
        if (matchCount == 3) {
          _proofOk = 3; // 3개 모두 일치
          _ocrPassed = true;
          _attachBtnText = '✓ 완전 인증';
        } else if (matchCount == 2) {
          _proofOk = 2; // 2개 일치
          _ocrPassed = true;
          _attachBtnText = '✓ 부분 인증 (2/3)';
        } else {
          _proofOk = 0; // 0-1개 일치
          _ocrPassed = false;
          _attachBtnText = (pickedFile == null ? '파일 찾기' : '다시 선택');
        }
      });

      if (_proofOk >= 2) {
        await prefs.setInt('proof_ok', _proofOk);
      }

      // OCR 결과 캐시에 저장
      await prefs.setBool('ocr_passed', _ocrPassed);
      if (_ocrResult != null) {
        await prefs.setString('ocr_name', _ocrResult!.name ?? '');
        await prefs.setString('ocr_owner', _ocrResult!.owner ?? '');
        await prefs.setString('ocr_biz_no',
            (_ocrResult!.bizNo ?? '').replaceAll(RegExp(r'\D'), ''));
        await prefs.setString('ocr_address', _ocrResult!.address ?? '');
        if (_ocrResult!.fileUrl != null) {
          await prefs.setString('proof_file_url', _ocrResult!.fileUrl!);
        }
      }

      // 다이얼로그 결과 업데이트
      dialogState.value =
          OcrJudgeState.result(bizOk: bizOk, nameOk: nameOk, ownerOk: ownerOk);
    } catch (e) {
      setState(() {
        _ocrPassed = false;
        _attachBtnText = (pickedFile == null ? '파일 찾기' : '다시 선택');
      });
      if (dialogState.value.loading) {
        dialogState.value = const OcrJudgeState.result(
            bizOk: false, nameOk: false, ownerOk: false);
      }
      await _showError('증빙 업로드/OCR 처리 중 오류가 발생했어요.\n$e');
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

    // 대표자명 자동 입력 표시
    if (ownerNameAutoFilled && ownerNameController.text.isNotEmpty) {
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
              Text('${_getSnsDisplayName()}에서 가져온 대표자명: ${ownerNameController.text}',
                  style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.blue.shade700)),
            ],
          ),
        ),
      );
    }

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

    // 생년월일, 성별, 국적은 SNS 업체 회원가입에서 불필요하므로 제거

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
            totalSteps: 4, // 업체명, 대표자명, 휴대폰, 사업자등록번호 (OCR 스텝 제거)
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
          if (mounted) {
            FocusScope.of(context).unfocus(); // 이전 포커스 해제
            FocusScope.of(context).requestFocus(corpnameFocusNode);
          }
        });
        focusLabel.value = '업체명을\n알려주세요! 🤗';

        return TextField(
          controller: corpnameController,
          focusNode: corpnameFocusNode,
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
          if (mounted) {
            FocusScope.of(context).unfocus(); // 이전 포커스 해제
            FocusScope.of(context).requestFocus(ownerNameFocusNode);
          }
        });
        focusLabel.value = '대표자 성함을\n입력해주세요!';

        return TextField(
          controller: ownerNameController,
          focusNode: ownerNameFocusNode,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '대표자 성함'),
          onChanged: (value) {
            // 사용자가 직접 입력하기 시작하면 자동 입력 플래그 해제
            if (ownerNameAutoFilled && value != snsUserInfo['name'] && value != snsUserInfo['googleDisplayName']) {
              ownerNameAutoFilled = false;
            }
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
          if (mounted) {
            FocusScope.of(context).unfocus(); // 이전 포커스 해제
            FocusScope.of(context).requestFocus(phoneFocusNode);
          }
        });
        focusLabel.value = '휴대폰 번호를\n입력해주세요!';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: phoneController,
              focusNode: phoneFocusNode,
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
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: Text(
                          '확인 중...',
                          style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR', color: Colors.grey),
                        ),
                      ),
                    );
                  },
                )
              else if (phoneDuplicateMessage != null)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: Text(
                          phoneDuplicateMessage!,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: 'NotoSansKR',
                            color: isPhoneDuplicate == true ? Colors.red : Colors.green,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ],
        );

      case 3: // 사업자등록번호
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            FocusScope.of(context).unfocus(); // 이전 포커스 해제
            FocusScope.of(context).requestFocus(corpCodeFocusNode);
          }
        });
        focusLabel.value = '사업자 등록번호를\n입력해주세요!';

        final _bizDigits = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: corpCodeController,
              focusNode: corpCodeFocusNode,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              keyboardType: TextInputType.number,
              inputFormatters: [BizNoFormatter()],
              decoration: const InputDecoration(labelText: '사업자 등록 번호'),
              onChanged: (value) {
                // 하이픈을 제거하고 숫자만 추출
                final digits = value.replaceAll(RegExp(r'\D'), '');
                
                if (digits.length == 10) {
                  _bizNoDebounce?.cancel();
                  _bizNoDebounce = Timer(const Duration(milliseconds: 250), () async {
                    if (!mounted) return;
                    
                    // 체크섬 검증 시작
                    setState(() => _bizChecking = true);

                    // 체크섬 검증 (숫자만 전달)
                    final isValidChecksum = _isValidBizNoChecksum(digits);
                    if (!isValidChecksum) {
                      // 체크섬 검증 실패
                      if (!mounted) return;
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = false;
                        _bizNoDuplicate = false;
                        _bizGovApiChecked = false;
                        _bizGovApiAttempted = false; // 입력 변경 시 정부 API 조회 시도 플래그 초기화
                      });
                      return;
                    }

                    // 체크섬 검증 통과 → 중복 체크 진행
                    try {
                      final notDup = await _checkBizNoDuplicate(digits);
                      if (!mounted) return;
                      
                      // 입력이 변경되었으면(레이스) 이 응답은 무시
                      final currentDigits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                      if (currentDigits != digits) {
                        // 입력이 변경되었으므로 상태 초기화
                        if (!mounted) return;
                        setState(() {
                          _bizChecking = false;
                          _bizChecked = false;
                          _bizNoDuplicate = false;
                          _bizGovApiChecked = false;
                        });
                        return;
                      }
                      
                      // 중복 체크 완료
                      if (!mounted) return;
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = true;
                        _bizNoDuplicate = !notDup; // 중복 여부 설정 (notDup이 true면 중복 아님, false면 중복)
                      });
                    } catch (e) {
                      // 중복 체크 실패 시
                      if (!mounted) return;
                      final currentDigits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                      if (currentDigits != digits) {
                        // 입력이 변경되었으므로 상태 초기화
                        if (!mounted) return;
                        setState(() {
                          _bizChecking = false;
                          _bizChecked = false;
                          _bizNoDuplicate = false;
                          _bizGovApiChecked = false;
                        });
                        return;
                      }
                      
                      // 중복 체크 API 오류
                      if (!mounted) return;
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = false;
                        _bizNoDuplicate = false;
                        _bizGovApiChecked = false;
                        _bizGovApiAttempted = false; // 입력 변경 시 정부 API 조회 시도 플래그 초기화
                      });
                    }
                  });
                } else {
                  // 10자리 미만
                  _bizNoDebounce?.cancel();
                  setState(() {
                    _bizChecking = false;
                    _bizChecked = false;
                    _bizNoDuplicate = false;
                    _bizGovApiChecked = false;
                  });
                }
                setState(() {}); // 즉시 UI 업데이트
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
            SizedBox(height: 8.h),
            // ✅ 비등록 업체 경고 메시지 (애니메이션 추가)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.red, size: 16.sp),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            '비등록 업체의 경우 별도 안내 없이 이용 정지처리 될 수 있습니다.',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontFamily: 'NotoSansKR',
                              color: Colors.red,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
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
      case 3: // 사업자등록번호
        final digits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');
        // 정부 API 조회를 시도한 경우
        if (_bizGovApiAttempted) {
          // 정부 API 조회 성공했을 때만 활성화
          return _bizGovApiChecked;
        }
        // 정부 API 조회 전: 10자리이고 중복이 아니면 "조회하기" 버튼 활성화
        return digits.length == 10 &&
               _isValidBizNoChecksum(digits) &&
               _bizChecked &&
               !_bizNoDuplicate;
      default:
        return false;
    }
  }

  Widget _buildBottomButtons() {
    final isLastStep = stepIndex == 3; // OCR 스텝 제거로 마지막 스텝 변경
    final isSubmitEnabled = _canProceedToNextStep();
    final buttonText = () {
      if (isLastStep) {
        // 정부 API 조회 전: "조회하기", 조회 후 등록 확인: "회원가입 완료"
        return _bizGovApiChecked ? '회원가입 완료' : '조회하기';
      }
      return '다음';
    }();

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
                      // 정부 API 조회 전: 조회 실행
                      if (!_bizGovApiChecked) {
                        final digits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                        if (digits.length == 10) {
                          setState(() {
                            _bizGovApiAttempted = true; // 정부 API 조회 시도 플래그 설정
                          });
                          
                          final govApiResult = await _checkBusinessRegistration(digits);
                          
                          if (!govApiResult) {
                            // 정부 API에서 조회되지 않으면 버튼 비활성화 및 상태 메시지 표시
                            // _bizGovApiChecked는 이미 _checkBusinessRegistration에서 false로 설정됨
                            // 상태 메시지는 _bizNoHelperText에서 자동으로 표시됨
                            return;
                          }
                          // 조회 성공 시 버튼이 "회원가입 완료"로 변경되고 활성화됨
                          return;
                        }
                        return;
                      }
                      
                      // 정부 API 조회 완료 후: 회원가입 진행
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

  /// 정부 API에서 사업자등록번호 조회
  Future<bool> _checkBusinessRegistration(String digits) async {
    try {
      setState(() {
        _bizGovApiChecking = true;
      });

      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/check-business-number');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'businessNumber': digits}),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body) as Map<String, dynamic>;
        final status = result['status'] as String?;
        
        setState(() {
          _bizGovApiChecking = false;
          _bizGovApiChecked = (status == 'registered');
        });

        return status == 'registered';
      } else {
        setState(() {
          _bizGovApiChecking = false;
          _bizGovApiChecked = false;
        });
        return false;
      }
    } catch (e) {
      setState(() {
        _bizGovApiChecking = false;
        _bizGovApiChecked = false;
      });
      return false;
    }
  }

  Future<void> _submitSnsCorpRegistration() async {
    try {
      // ✅ 정부 API 조회는 이미 완료된 상태 (_bizGovApiChecked == true)

      // 자동 생성된 username: 'sns계정명_{sns이름}'
      String autoGeneratedUsername = '${snsId}_$snsType';

      final prefs = await SharedPreferences.getInstance();
      final proofFileS3Key = prefs.getString('proof_file_s3key') ?? '';
      final proofOk = prefs.getInt('proof_ok') ?? 0;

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
          'business_number': corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          'proof_file': proofFileS3Key, // S3 키 사용
          'proof_ok': proofOk, // 사업자등록증 인증 상태
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        final corpId = responseData['id']?.toString() ?? responseData['corpId']?.toString() ?? '';
        
        if (corpId.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('corpId', corpId);
          await prefs.setString('currentUserType', 'corp');
          await prefs.setBool('isLoggedIn', true);

          // ✅ proof_ok 값에 따라 페이지 분기
          final proofOk = prefs.getInt('proof_ok') ?? 0;

          if (!mounted) return;
          if (proofOk >= 2) {
            // 2개 이상 일치: 정상 가입 완료 페이지
            Navigator.pushNamed(context, '/account_corp_complete');
          } else {
            // 미인증 또는 1개 이하 일치: 제한된 서비스 안내 페이지
            Navigator.pushNamed(context, '/account_corp_noncomplete');
          }
        } else {
          throw Exception('회원가입에 실패했습니다.');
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