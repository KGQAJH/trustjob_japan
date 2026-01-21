import 'package:flutter/material.dart';
import '../components/top_nv_account.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart'; // ✅ iOS 호환성을 위해 추가
import 'dart:io';
import '../components/popup/popup_address.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // MediaType을 위해 추가
import 'dart:convert';
import '../api/services/ocr_service.dart';
import '../api/services/ocr_result.dart';
import 'package:trustjob/components/popup/msgbox_ocr.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'account_fold_scope.dart';

class AccountCorpProof extends StatefulWidget {
  final bool isEditMode;
  final String? corpId;
  final String? businessName;
  final String? representativeName;
  final String? businessNumber;

  const AccountCorpProof({
    super.key,
    this.isEditMode = false,
    this.corpId,
    this.businessName,
    this.representativeName,
    this.businessNumber,
  });

  @override
  State<AccountCorpProof> createState() => _AccountCorpProofState();
}

class _AccountCorpProofState extends State<AccountCorpProof> {
  int stepIndex = 0;

  final corpnameController = TextEditingController();
  final FocusNode corpnameFocusNode = FocusNode();

  final ownerNameController = TextEditingController(); // ✅ 대표자명
  final FocusNode ownerNameFocusNode = FocusNode();

  final addressController = TextEditingController(); // ✅ 주소(사업장 소재지)
  final FocusNode addressFocusNode = FocusNode();

  final corpCodeController = TextEditingController();
  final FocusNode corpCodeFocusNode = FocusNode();

  final detailaddressController = TextEditingController(); // ✅ 상세주소
  final FocusNode detailaddressFocusNode = FocusNode();

  PlatformFile? pickedFile;
  DateTime? uploadedAt; // 업로드 시간 저장 변수
  bool _ocrPassed = false;
  OcrResult? _ocrResult;
  String _attachBtnText = '파일 찾기'; // ✅ 상태별 라벨
  bool _addressAutoLaunched = false; // 클래스 필드에 추가
  int _proofOk = 0; // ✅ 사업자등록증 인증 상태: 0(미등록/0-1개 일치), 2(2개 일치), 3(3개 일치)
  bool _editModeVerified = false; // ✅ 수정 모드에서 인증 완료 여부

  late final OcrService _ocrService;

  // 전각 공백(\u3000)까지 모두 제거한 "붙인문자열" 기준으로 선두 라벨 제거
  String _stripLeadingLabel(String? s) {
    // 1) 트림 + 모든 공백(스페이스/탭/줄바꿈/전각공백) 제거
    var noSpaces = (s ?? '').trim().replaceAll(RegExp(r'[\s\u3000]+'), '');

    // 2) 선두 라벨 + 구분자(:：·•-) 제거
    final reHead = RegExp(
      r'^(?:상호|법인명(?:\(단체명\))?|업체명|대표자|대표자명|사업자등록번호|사업자번호|사업장소재지|소재지|주소|개업연월일|개업일)[:：·•-]*',
      caseSensitive: false,
      unicode: true,
    );
    noSpaces = noSpaces.replaceFirst(reHead, '');

    // 3) 최종: 라벨 제거, 공백 모두 제거된 “순수 값” 반환
    return noSpaces;
  }

  // 필요시 원문을 표시용으로만 쓰고 싶으면 여전히:
  String _pretty(String? s) => _stripLeadingLabel(s);
  String _onlyDigits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');
  final ValueNotifier<String> focusLabel = ValueNotifier('업체정보를 입력해주세요.');

  /// stepIndex 변경 헬퍼 (focusLabel 자동 업데이트)
  void _setStepIndex(int newIndex) {
    stepIndex = newIndex;
    _updateFocusLabel();
  }

  /// stepIndex에 따른 focusLabel 업데이트
  void _updateFocusLabel() {
    switch (stepIndex) {
      case 0:
        focusLabel.value = '업체명을\n알려주세요! 🤗';
        break;
      case 1:
        focusLabel.value = '대표자 성함을\n알려주세요! 😝';
        break;
      case 2:
        focusLabel.value = '매칭에 활용되는\n주소를 입력해주세요!';
        break;
      case 3:
        focusLabel.value = '상세 주소를\n입력해주세요!';
        break;
      case 4:
        focusLabel.value = '사업자 등록번호를\n입력해주세요!';
        break;
      default:
        focusLabel.value = '업체정보를 입력해주세요.';
    }
  }

  bool _bizNoDuplicate = false; // ✅ 중복 여부
  Timer? _bizNoDebounce; // ✅ 입력 디바운스
  bool _bizChecking = false; // ✅ 중복 조회 진행 상태
  bool _bizChecked = false;
  bool _bizGovApiChecked = false; // ✅ 정부 API 조회 완료 여부
  bool _bizGovApiChecking = false; // ✅ 정부 API 조회 진행 상태
  bool _bizGovApiAttempted = false; // ✅ 정부 API 조회 시도 여부 (조회하기 버튼 클릭 여부)

  /// 정부 API에서 사업자등록번호 조회
  Future<bool> _checkBusinessRegistration(String digits) async {
    try {
      setState(() {
        _bizGovApiChecking = true;
      });

      final uri =
          Uri.parse('${AppConfig.apiBaseUrl}/api/check-business-number');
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

  @override
  void initState() {
    super.initState();
    _ocrService = OcrService(serverBase: AppConfig.apiBaseUrl);

    // ✅ 수정 모드: 기존 데이터로 컨트롤러 초기화 및 파일 업로드 스텝으로 이동
    if (widget.isEditMode) {
      corpnameController.text = widget.businessName ?? '';
      ownerNameController.text = widget.representativeName ?? '';
      corpCodeController.text = _formatBizNo(widget.businessNumber ?? '');
      stepIndex = 5; // 파일 업로드 스텝 (새로 추가)
      focusLabel.value = '사업자등록증을\n업로드해주세요! 📄';
    } else {
      _updateFocusLabel(); // 초기 라벨 설정
      corpnameFocusNode.requestFocus();
    }

    corpCodeController.addListener(() {
      setState(() {}); // 조건 없이 무조건 갱신
    });
  }

  // 사업자번호 포맷팅 헬퍼
  String _formatBizNo(String bizNo) {
    final digits = bizNo.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '${digits.substring(0, 3)}-${digits.substring(3, 5)}-${digits.substring(5)}';
    }
    return bizNo;
  }

  @override
  void dispose() {
    _bizNoDebounce?.cancel(); // ✅ 디바운스 해제
    corpnameController.dispose();
    ownerNameController.dispose();
    addressController.dispose();
    detailaddressController.dispose();
    corpCodeController.dispose();
    corpnameFocusNode.dispose();
    ownerNameFocusNode.dispose();
    addressFocusNode.dispose();
    corpCodeFocusNode.dispose();
    detailaddressFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
  }

  // 기존 _bizNoHelperText 대체 (애니메이션 추가)
  Widget _bizNoHelperText(String digits) {
    final base = TextStyle(
        fontSize: 14.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w500);

    Widget textWidget;
    String messageKey; // 애니메이션 재실행을 위한 키

    if (digits.isEmpty) {
      // 조건 미달성 시: 회색, (- 모양)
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
      // 조건 미달성 시: 회색, (- 모양)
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
    } else if (_bizChecking) {
      // 중복 체크 중
      messageKey = 'checking';
      textWidget = Text(
        '확인 중...',
        style: base.copyWith(color: Colors.grey),
      );
    } else if (_bizNoDuplicate) {
      // 중복: 빨강
      messageKey = 'duplicate';
      textWidget = Text(
        '이미 등록된 사업자 등록 번호입니다.',
        style: base.copyWith(color: Colors.red),
      );
    } else if (_bizGovApiChecked) {
      // API 조회 후 조건 달성 시: 초록색, (체크모양)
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
    } else if (_bizGovApiChecking) {
      // API 조회 중
      messageKey = 'api_checking';
      textWidget = Text(
        '확인 중...',
        style: base.copyWith(color: Colors.grey),
      );
    } else if (_bizChecked && !_bizNoDuplicate && digits.length == 10) {
      // 로컬 검증 완료 (체크섬 통과, 중복 아님) → 초록색, (체크모양)
      // 정부 API 조회 전이거나 조회 완료 후 모두 이 조건으로 표시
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
    } else if (_bizChecked &&
        !_bizGovApiChecked &&
        !_bizGovApiChecking &&
        _bizGovApiAttempted) {
      // 정부 API 조회 후 조건 미달성 시: 빨간색, (- 모양)
      // 이 조건은 정부 API 조회를 시도한 후에만 표시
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
    } else if (digits.length == 10) {
      // 10자리 입력했지만 체크섬 검증 실패 또는 아직 검증 전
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
    } else {
      // 기타 (10자리 미만이지만 위 조건에 걸리지 않은 경우)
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

  @override
  Widget build(BuildContext context) {
    // ✅ 수정 모드: 이미지 스타일 헤더 사용
    if (widget.isEditMode) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ 상단 헤더
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 뒤로가기 + 타이틀
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(Icons.arrow_back_ios,
                              size: 20.sp, color: const Color(0xFFEAB349)),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          '사업자등록증 등록',
                          style: TextStyle(
                            color: const Color(0xFFEAB349),
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    // 노란색 언더라인
                    Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAB349),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    // 서브타이틀
                    Text(
                      '사업자등록증 업로드',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 24.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              // ✅ 본문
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

    // 기존 회원가입 모드
    return AccountFoldScope(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // 본문
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TopNavigationAccount(
                  title: "업체정보",
                  highlightedStep: 3,
                  totalSteps: 5, // OCR 스텝 제거
                  showBackButton: true,
                  onBack: () => Navigator.pop(context),
                ),
                SizedBox(height: 20.h),
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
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
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        // ✅ 현재 화면이 활성 상태일 때만 포커스 요청 (다른 페이지로 이동 시 충돌 방지)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            FocusScope.of(context).requestFocus(corpnameFocusNode);
          }
        });
        // focusLabel은 _updateFocusLabel()에서 설정
        return TextField(
          controller: corpnameController,
          focusNode: corpnameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '업체 이름'),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) async {
            if (corpnameController.text.trim().isNotEmpty) {
              await saveCertificationCache(); // ✅ 입력 즉시 캐시
              setState(() => _setStepIndex(stepIndex + 1));
            }
          },
        );

      case 1:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            FocusScope.of(context).requestFocus(ownerNameFocusNode);
          }
        });
        // focusLabel은 _updateFocusLabel()에서 설정
        return TextField(
          controller: ownerNameController,
          focusNode: ownerNameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(labelText: '대표자 성함'),
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) async {
            if (ownerNameController.text.trim().isNotEmpty) {
              await saveCertificationCache(); // ✅
              setState(() => _setStepIndex(stepIndex + 1));
            }
          },
        );

      case 2:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            FocusScope.of(context).requestFocus(addressFocusNode);
          }
        });
        // focusLabel은 _updateFocusLabel()에서 설정
        final widget = TextFormField(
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
              });
              await saveCertificationCache();
              setState(() {
                _setStepIndex(stepIndex + 1);
              });
            }
          },
        );

        // ✅ 스텝 진입 시 자동으로 팝업 오픈 (주소가 아직 비었을 때 1회)
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!_addressAutoLaunched && addressController.text.trim().isEmpty) {
            _addressAutoLaunched = true;
            final result = await showPopupAddressSearch(context);
            if (!mounted) return;
            if (result != null && result.isNotEmpty) {
              setState(() {
                addressController.text = result;
              });
              await saveCertificationCache();
              setState(() {
                _setStepIndex(stepIndex + 1);
              });
            }
          }
        });

        return widget;

      case 3:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            FocusScope.of(context).requestFocus(detailaddressFocusNode);
          }
        });
        // focusLabel은 _updateFocusLabel()에서 설정
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: detailaddressController,
              focusNode: detailaddressFocusNode,
              autofocus: true,
              style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
              decoration: const InputDecoration(labelText: '상세 주소'),
              onChanged: (_) => setState(() {}), // ← 추가
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                if (detailaddressController.text.trim().isNotEmpty) {
                  await saveCertificationCache(); // ✅
                  setState(() => _setStepIndex(stepIndex + 1));
                }
              },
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

      case 4:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            FocusScope.of(context).requestFocus(corpCodeFocusNode);
          }
        });
        // focusLabel은 _updateFocusLabel()에서 설정

        final _bizDigits =
            corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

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
              onChanged: (_) {
                // 입력이 변경되면 이전 검증 결과 무효화
                final d = corpCodeController.text.replaceAll(RegExp(r'\D'), '');

                _bizNoDebounce?.cancel();

                if (d.length == 10) {
                  // 10자리 입력 완료 → 즉시 "확인 중..." 표시
                  setState(() {
                    _bizChecking = true;
                    _bizGovApiChecked = false;
                    _bizGovApiAttempted = false;
                  });

                  // 디바운스 타이머로 중복 체크만 수행 (체크섬 검증 제거)
                  _bizNoDebounce =
                      Timer(const Duration(milliseconds: 300), () async {
                    if (!mounted) return;

                    // 타이머 실행 시점에 다시 값을 가져와서 확인
                    final currentD =
                        corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                    if (currentD.length != 10) {
                      // 타이머 도중에 입력이 변경되었으면 상태 초기화
                      if (!mounted) return;
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = false;
                        _bizNoDuplicate = false;
                      });
                      return;
                    }

                    // 중복 체크만 수행
                    try {
                      final notDup = await _checkBizNoDuplicate(currentD);
                      if (!mounted) return;

                      // 입력이 변경되었으면(레이스) 이 응답은 무시
                      final finalDigits =
                          corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                      if (finalDigits != currentD) {
                        return;
                      }

                      // 중복 체크 완료 → 결과 확정
                      setState(() {
                        _bizChecking = false;
                        _bizChecked = true;
                        _bizNoDuplicate = !notDup;
                      });
                    } catch (e) {
                      // 중복 체크 API 오류 시 진행 허용
                      if (!mounted) return;
                      final finalDigits =
                          corpCodeController.text.replaceAll(RegExp(r'\D'), '');
                      if (finalDigits != currentD) {
                        return;
                      }

                      setState(() {
                        _bizChecking = false;
                        _bizChecked = true;
                        _bizNoDuplicate = false; // 오류 시 중복 아님으로 간주
                      });
                    }
                  });
                } else {
                  // 10자리 미만
                  setState(() {
                    _bizChecking = false;
                    _bizChecked = false;
                    _bizNoDuplicate = false;
                    _bizGovApiChecked = false;
                    _bizGovApiAttempted = false;
                  });
                }
              },
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                final ok = await _validateBizNo();
                if (ok) {
                  await saveCertificationCache();
                  setState(() => _setStepIndex(stepIndex + 1));
                }
              },
            ),
            SizedBox(height: 8.h),

            // ✅ 숫자 노출 X, 상태에 따라 문구/색상만 변경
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
                        Icon(Icons.info_outline,
                            color: Colors.red, size: 16.sp),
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

      case 5:
        // ✅ 수정 모드 전용: 사업자등록증 파일 업로드 스텝
        return _buildEditModeUploadStep();

      default:
        return const SizedBox.shrink();
    }
  }

  // ✅ 수정 모드: 파일 업로드 UI
  Widget _buildEditModeUploadStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 8.h),
          // ✅ 사업자등록증 업로드 섹션 (상단)
          Text(
            '갤러리에서 사업자등록증 이미지를 선택해주세요.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 12.h),
          InkWell(
            onTap: _pickFileForEdit,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: pickedFile != null
                      ? const Color(0xFFEAB349)
                      : Colors.grey[300]!,
                  width: 2,
                ),
              ),
              child: pickedFile != null && pickedFile!.path != null
                  // ✅ 이미지가 선택된 경우: 이미지 표시
                  ? Column(
                      children: [
                        ClipRRect(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(10)),
                          child: Image.file(
                            File(pickedFile!.path!),
                            width: double.infinity,
                            height: 200.h,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: const Color(0xFFEAB349),
                                size: 20.sp,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  pickedFile!.name,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    color: Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '변경',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: const Color(0xFFEAB349),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  // ✅ 이미지가 선택되지 않은 경우: 기본 UI
                  : Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.h),
                      child: Column(
                        children: [
                          Icon(
                            Icons.photo_library,
                            size: 48.sp,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            '갤러리에서 선택',
                            style: TextStyle(
                              fontSize: 16.sp,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: 32.h),

          // ✅ 현재 인증 상태 (하단에 표시)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: _getProofStatusColor().withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _getProofStatusColor(),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  _proofOk >= 3
                      ? Icons.verified
                      : (_proofOk >= 2
                          ? Icons.verified_outlined
                          : Icons.warning_amber_rounded),
                  color: _getProofStatusColor(),
                  size: 48.sp,
                ),
                SizedBox(height: 12.h),
                Text(
                  '현재 인증 상태',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  _getProofStatusText(),
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: _getProofStatusColor(),
                  ),
                ),
                SizedBox(height: 16.h),
                // 등록된 기업 정보 (인증 상태 박스 안에 포함)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      _buildCompactInfoRow('업체명', corpnameController.text),
                      Divider(height: 16.h, color: Colors.grey[200]),
                      _buildCompactInfoRow('대표자명', ownerNameController.text),
                      Divider(height: 16.h, color: Colors.grey[200]),
                      _buildCompactInfoRow('사업자번호', corpCodeController.text),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  }

  // 수정 모드용 파일 선택 (갤러리에서 이미지 선택)
  Future<void> _pickFileForEdit() async {
    try {
      // ✅ iOS 호환성을 위해 image_picker 사용 (file_picker 대신)
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85, // 이미지 품질 (파일 크기 최적화)
      );

      if (image != null) {
        // XFile을 PlatformFile로 변환
        final file = File(image.path);
        final bytes = await file.readAsBytes();

        setState(() {
          pickedFile = PlatformFile(
            name: image.name,
            path: image.path,
            size: bytes.length,
          );
          _ocrPassed = false;
          _ocrResult = null;
          _editModeVerified = false;
        });

        // ✅ 이미지 선택 후 자동으로 인증 진행
        await _handleEditModeVerify();
      }
    } on PlatformException catch (e) {
      if (mounted) {
        await _showError('이미지를 선택할 수 없습니다.\n권한을 확인해주세요.');
      }
    } catch (e) {
      if (mounted) {
        await _showError('이미지 선택 중 오류가 발생했습니다.');
      }
    }
  }

  // 인증 상태 색상
  Color _getProofStatusColor() {
    if (_proofOk >= 3) {
      return Colors.green;
    } else if (_proofOk >= 2) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  // 인증 상태 텍스트
  String _getProofStatusText() {
    if (_proofOk >= 3) {
      return '완전 인증 (3/3 일치)';
    } else if (_proofOk >= 2) {
      return '부분 인증 (2/3 일치)';
    } else {
      return '미인증';
    }
  }

  // 정보 행 위젯
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        children: [
          SizedBox(
            width: 90.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '-',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 컴팩트 정보 행 위젯 (인증 상태 박스 내부용)
  Widget _buildCompactInfoRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 80.w,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isNotEmpty ? value : '-',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  // ✅ 수정 모드: 서버에 인증 결과 저장 (페이지 이동 없이 저장만)
  Future<bool> _saveProofResultToServer(int proofOk, String fileUrl) async {
    try {
      // ✅ corpId null 체크
      if (widget.corpId == null || widget.corpId!.isEmpty) {
        await _showError('기업 정보를 찾을 수 없습니다. 다시 로그인해주세요.');
        return false;
      }

      // ✅ corpId를 정수로 변환 (서버에서 int 기대)
      final corpIdInt = int.tryParse(widget.corpId!);
      if (corpIdInt == null) {
        await _showError('잘못된 기업 정보입니다.');
        return false;
      }

      final requestBody = {
        'corpId': corpIdInt, // ✅ 정수로 전송
        'proofOk': proofOk,
        'proofFileUrl': fileUrl,
        'ocrName': _ocrResult?.name,
        'ocrOwner': _ocrResult?.owner,
        'ocrBizNo': _ocrResult?.bizNo,
      };

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_proof_verify/verify'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final jsonRes = jsonDecode(response.body);
        if (jsonRes['success'] == true) {
          return true; // ✅ 저장 성공
        } else {
          await _showError(jsonRes['message'] ?? '저장 실패');
          return false;
        }
      } else {
        await _showError('서버 오류: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      await _showError('저장 오류: $e');
      return false;
    }
  }

  // 4) 새 함수 추가: 다이얼로그 상태를 전달받아 내부에서 업데이트
  Future<void> _uploadAndOcrWithDialog(
      ValueNotifier<OcrJudgeState> dialogState) async {
    if (pickedFile?.path == null || _ocrPassed) return;

    // 화면 오버레이 제거 로직으로 변경했으므로 _ocrRunning 플래그 불필요
    setState(() {
      _ocrPassed = false;
      _ocrResult = null;
    });

    try {
      // (기존 업로드 로직 동일)
      // ✅ FIX: SharedPreferences를 먼저 가져온 후 MultipartRequest 생성
      final prefs = await SharedPreferences.getInstance();

      // ✅ 파일을 메모리에 로드 (fromPath 대신 fromBytes 사용 - 더 안정적)
      final file = File(pickedFile!.path!);
      if (!await file.exists()) {
        throw Exception('파일이 존재하지 않습니다: ${pickedFile!.path}');
      }
      final fileBytes = await file.readAsBytes();
      final fileName = pickedFile!.name;

      final uploadReq = http.MultipartRequest(
          'POST', Uri.parse('${AppConfig.apiBaseUrl}/ocr/uploadProof'));

      // ✅ contentType 명시 - 서버가 파일 타입을 올바르게 인식하도록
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
      } else if (fileUrl != null) {
        await prefs.setString('proof_file', fileUrl); // ← 최종 등록에서 바로 씀
        await prefs.setString('proof_file_url', fileUrl); // (선택) 유지
      }
      if (s3Key != null) await prefs.setString('proof_file_s3key', s3Key);

      // OCR
      final ocrRes = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/ocr/inferByUrl'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'fileUrl': fileUrl}), // corpId 불필요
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

      // 비교 로직(기존과 동일)
      String _collapse(String? s) => (s ?? '').replaceAll(RegExp(r'\s+'), '');
      String _digits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');
      String _stripCorpPrefix(String? s) {
        final noSpace = _collapse(s);
        return noSpace.replaceFirst(RegExp(r'^(주식회사|㈜|\(주\))'), '');
      }

      // 1) 상세 비교 결과
      final detail = _ocrService.compareDetail(
        ocr: _ocrResult!,
        inputName: corpnameController.text,
        inputOwner: ownerNameController.text,
        inputAddress: addressController.text,
        inputBizNo: corpCodeController.text,
        inputOpenDate8: null,
      );

      // 2) 핵심 3항목
      final bool bizOk = detail.bizOk;
      final bool nameOk = detail.nameOk;
      final bool ownerOk = detail.ownerOk;
      final bool coreAllOk = detail.allOkCore;

      // ✅ 일치 개수 계산 및 proof_ok 설정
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
          _ocrPassed = true; // ✅ 2개 일치도 통과로 인정
          _attachBtnText = '✓ 부분 인증 (2/3)';
        } else {
          _proofOk = 0; // 0-1개 일치
          _ocrPassed = false;
          _attachBtnText = (pickedFile == null ? '파일 찾기' : '다시 선택');
        }
      });

      if (_proofOk >= 2) {
        await saveCertificationCache(); // proof_file(url) 및 proof_ok 포함하여 캐시 동기화
      }

      // ✅ OCR 결과/상태 캐시에 저장
      final prefs2 = await SharedPreferences.getInstance();
      await prefs2.setBool('ocr_passed', _ocrPassed);
      if (_ocrResult != null) {
        await prefs2.setString('ocr_name', _ocrResult!.name ?? '');
        await prefs2.setString('ocr_owner', _ocrResult!.owner ?? '');
        await prefs2.setString('ocr_biz_no',
            (_ocrResult!.bizNo ?? '').replaceAll(RegExp(r'\D'), ''));
        await prefs2.setString('ocr_address', _ocrResult!.address ?? '');
        if (_ocrResult!.fileUrl != null) {
          await prefs2.setString('proof_file_url', _ocrResult!.fileUrl!);
        }
      }

      // 4) 메시지박스 갱신 ...
      dialogState.value = OcrJudgeState.result(
        bizOk: bizOk,
        nameOk: nameOk,
        ownerOk: ownerOk,
      );

      // ✅ 다이얼로그를 결과 상태로 전환 (로딩 문구/스피너 → 라벨/결과 + 확인 버튼)
      dialogState.value =
          OcrJudgeState.result(bizOk: bizOk, nameOk: nameOk, ownerOk: ownerOk);
    } catch (e) {
      setState(() {
        _ocrPassed = false;
        _attachBtnText = (pickedFile == null ? '파일 찾기' : '다시 선택');
      });
      // 다이얼로그가 이미 떠있다면 결과로 전환하여 불일치 느낌을 주되,
      // 실제 실패는 메시지 박스로 안내
      if (dialogState.value.loading) {
        dialogState.value = const OcrJudgeState.result(
            bizOk: false, nameOk: false, ownerOk: false);
      }
      await _showError('증빙 업로드/OCR 처리 중 오류가 발생했어요.\n$e');
    }
  }

  Future<bool> _validateBizNo() async {
    final digits = corpCodeController.text.replaceAll(RegExp(r'\D'), '');

    if (digits.length != 10) {
      await _showError('사업자등록번호는 숫자 10자리로 입력해 주세요.');
      return false;
    }

    try {
      final notDuplicate = await _checkBizNoDuplicate(digits);
      if (!notDuplicate) {
        await _showError('이미 등록된 사업자등록번호입니다.');
        return false;
      }
    } catch (e) {
      await _showError('사업자등록번호 확인 중 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.');
      return false;
    }

    return true;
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

    // setState는 호출하지 않고 값만 반환 (onChanged에서 한 번에 처리)
    return !dup;
  }

  Future<void> _showOcrCheckDialog(Map<String, dynamic> o, bool passed) async {
    final name = _pretty(o['name'] as String?);
    final owner = _pretty(o['owner'] as String?);
    final bizNoRaw = _pretty(o['bizNoRaw'] as String?); // 서버 원본(있으면 사용)
    final address = _pretty(o['address'] as String?);
    final bizNo = _onlyDigits(_pretty(o['bizNo'] as String?)).isNotEmpty
        ? _onlyDigits(_pretty(o['bizNo'] as String?))
        : _onlyDigits(bizNoRaw); // bizNo 없으면 bizNoRaw에서 숫자만 추출

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          passed ? '✅ 대조 완료' : '⚠️ 대조 결과 확인',
          style: TextStyle(
              fontSize: 18.sp,
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Text(
            '상호: $name\n'
            '대표자: $owner\n'
            '사업자번호: $bizNo\n' // ← 하이픈 제거된 숫자만 노출
            '주소: $address\n',
            style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('확인',
                style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
          ),
        ],
      ),
    );
  }

  Future<void> _showError(String msg) async {
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('오류',
            style: TextStyle(
                fontSize: 18.sp,
                fontFamily: 'NotoSansKR',
                fontWeight: FontWeight.w700)),
        content: Text(msg,
            style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('닫기',
                style: TextStyle(fontSize: 14.sp, fontFamily: 'NotoSansKR')),
          ),
        ],
      ),
    );
  }

  Future<void> saveCertificationCache() async {
    final prefs = await SharedPreferences.getInstance();
    final corpName = corpnameController.text.trim();
    final ownerName = ownerNameController.text.trim(); // ✅ 대표자명
    final addr = addressController.text.trim(); // ✅ 주소
    final addrDetail = detailaddressController.text.trim(); // ✅ 상세주소
    final bizNo = corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

    // 호환 키
    await prefs.setString('corp_name', corpName);
    await prefs.setString('corpname', corpName);
    await prefs.setString('representative_name', ownerName); // 서버 필드명
    await prefs.setString('ceo_name', ownerName); // (호환용, 있어도 무방)

    await prefs.setString('address', addr); // 서버 필드명
    await prefs.setString('detailed_address', addrDetail); // 서버 필드명
    await prefs.setString('corp_address', addr); // (호환용)
    await prefs.setString('corp_address_detail', addrDetail); // (호환용)

    await prefs.setString('business_number', bizNo);

    // ✅ proof_ok 저장
    await prefs.setInt('proof_ok', _proofOk);

    if (pickedFile?.path != null) {}
  }

  Future<void> debugDumpCache(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in keys) {
      // Cache dump removed
    }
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

  Widget _buildBottomButtons() {
    // ✅ 수정 모드 (step 5): 파일 업로드 후 인증 버튼
    if (widget.isEditMode && stepIndex == 5) {
      return _buildEditModeBottomButton();
    }

    final isLastStep = stepIndex == 4; // OCR 스텝 제거로 마지막 스텝 변경
    final _bizDigits =
        corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');

    // 버튼 활성화 조건: 10자리 입력, 중복 체크 완료, 중복 아님
    final lengthOk = _bizDigits.length == 10;

    final isAuthCodeValid = lengthOk && _bizChecked && !_bizNoDuplicate;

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
          // 정부 API 조회를 시도한 경우
          if (_bizGovApiAttempted) {
            // 정부 API 조회 성공했을 때만 활성화
            return _bizGovApiChecked;
          }
          // 정부 API 조회 전: 10자리이고 중복이 아니면 "조회하기" 버튼 활성화
          return isAuthCodeValid;
        default:
          return false;
      }
    }();

    // 🔹 버튼 텍스트
    final buttonText = isLastStep ? (_bizGovApiChecked ? '확인' : '조회하기') : '다음';

    // ✅ 키보드 포커싱 시 버튼과 키보드 간 간격 제거
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0 // 키보드가 올라왔을 때는 추가 패딩 없음
        : mediaQuery.viewPadding.bottom.toDouble(); // 키보드가 없을 때만 시스템 패딩 적용

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          // ⬅ 이전 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: stepIndex > 0
                  ? () => setState(() => _setStepIndex(stepIndex - 1))
                  : null,
              style: ButtonStyle(
                backgroundColor:
                    MaterialStateProperty.resolveWith<Color>((states) {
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
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
          // ➡ 다음 / 확인 버튼
          Expanded(
            child: ElevatedButton(
              onPressed: isSubmitEnabled
                  ? () async {
                      if (isLastStep) {
                        // 정부 API 조회 전: 조회 실행
                        if (!_bizGovApiChecked) {
                          final digits = corpCodeController.text
                              .replaceAll(RegExp(r'\D'), '');
                          if (digits.length == 10) {
                            setState(() {
                              _bizGovApiAttempted = true; // 정부 API 조회 시도 플래그 설정
                            });

                            final govApiResult =
                                await _checkBusinessRegistration(digits);

                            if (!govApiResult) {
                              // 정부 API에서 조회되지 않으면 버튼 비활성화 및 상태 메시지 표시
                              // _bizGovApiChecked는 이미 _checkBusinessRegistration에서 false로 설정됨
                              // 상태 메시지는 _bizNoHelperText에서 자동으로 표시됨
                              return;
                            }
                            // 조회 성공 시 버튼이 "확인"으로 변경되고 활성화됨
                            return;
                          }
                          return;
                        }

                        // 정부 API 조회 완료 후: 다음 단계로 진행
                        await saveCertificationCache(); // ✅ 마지막에도 저장
                        // ✅ 다음 페이지로 이동 전 포커스 해제 (iOS 키보드 이슈 방지)
                        FocusScope.of(context).unfocus();
                        Navigator.pushNamed(
                            context, '/account_corp_certification');
                      } else {
                        if (stepIndex == 4) {
                          final ok = await _validateBizNo();
                          if (!ok) return;
                          await saveCertificationCache(); // ✅ corpId 확보 후 저장
                        } else {
                          await saveCertificationCache(); // ✅ 일반 스텝 이동 전 저장
                        }
                        setState(() => _setStepIndex(stepIndex + 1));
                        debugDumpCache([
                          'corp_name', 'representative_name', 'address',
                          'detailed_address',
                          'business_number', 'proof_file' // 최종 사용 키
                        ]);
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
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ 수정 모드 전용: 하단 인증 버튼
  Widget _buildEditModeBottomButton() {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? 0.0
        : mediaQuery.viewPadding.bottom.toDouble();

    // ✅ 인증 완료 후: 확인 버튼 표시
    if (_editModeVerified) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              // MY-내 정보 페이지로 이동 (proofOk 값 반환)
              Navigator.of(context).pop(_proofOk);
            },
            style: ButtonStyle(
              backgroundColor: MaterialStateProperty.all(
                _proofOk >= 3
                    ? Colors.green
                    : (_proofOk >= 2 ? Colors.orange : const Color(0xFFEAB349)),
              ),
              elevation: MaterialStateProperty.all(0),
              shape: MaterialStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              padding: MaterialStateProperty.all(
                EdgeInsets.symmetric(vertical: 16.h),
              ),
            ),
            child: Text(
              '확인',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18.sp,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ),
      );
    }

    // ✅ 인증 전: 인증하기 버튼 (이미지 선택 시 자동 실행되므로 비활성화 상태)
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: null,
          style: ButtonStyle(
            backgroundColor: MaterialStateProperty.all(Colors.grey.shade400),
            elevation: MaterialStateProperty.all(0),
            shape: MaterialStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            ),
            padding: MaterialStateProperty.all(
              EdgeInsets.symmetric(vertical: 16.h),
            ),
          ),
          child: Text(
            '이미지를 선택해주세요',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18.sp,
              fontFamily: 'NotoSansKR',
            ),
          ),
        ),
      ),
    );
  }

  // ✅ 수정 모드: 인증하기 버튼 처리
  Future<void> _handleEditModeVerify() async {
    if (pickedFile?.path == null) {
      await _showError('파일을 선택해주세요.');
      return;
    }

    // 다이얼로그 상태 초기화 (로딩 상태로 시작)
    final dialogState =
        ValueNotifier<OcrJudgeState>(const OcrJudgeState.loading());

    // 다이얼로그 표시 (비동기로 실행 - await로 팝업이 닫힐 때까지 대기)
    final dialogFuture =
        showOcrJudgeDialogProgressAware(context, state: dialogState);

    // 업로드 및 OCR 처리
    await _uploadAndOcrWithDialog(dialogState);

    // ✅ 팝업이 닫힐 때까지 대기 (사용자가 "확인" 버튼 클릭)
    await dialogFuture;

    // ✅ OCR 완료 후 결과 저장 (일치 개수와 관계없이 저장, 페이지 이동 없음)
    bool saved = false;
    if (_ocrResult?.fileUrl != null) {
      saved = await _saveProofResultToServer(_proofOk, _ocrResult!.fileUrl!);
    }

    // ✅ 인증 완료 표시 (결과와 관계없이) - 하단 버튼이 "확인"으로 변경됨
    if (mounted) {
      setState(() {
        _editModeVerified = true;
      });
    }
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
      formatted = '${digits.substring(0, 3)}-${digits.substring(3)}';
    } else {
      formatted =
          '${digits.substring(0, 3)}-${digits.substring(3, 5)}-${digits.substring(5)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
