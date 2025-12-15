import 'package:flutter/material.dart';
import '../components/top_nv_account.dart';
import 'dart:async';
import '../components/animated_text_lines.dart';
import 'package:flutter/services.dart'; // ✅ 이 줄 추가
import 'package:flutter_screenutil/flutter_screenutil.dart'; // ✅ 추가
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../components/popup/popup_address.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // MediaType을 위해 추가
import 'dart:convert';
import '../api/services/ocr_service.dart';
import '../api/services/ocr_result.dart';
import 'package:trustjob/components/popup/msgbox_ocr.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class AccountCorpProof extends StatefulWidget {
  const AccountCorpProof({super.key});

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
  bool _bizNoDuplicate = false; // ✅ 중복 여부
  Timer? _bizNoDebounce; // ✅ 입력 디바운스
  bool _bizChecking = false; // ✅ 중복 조회 진행 상태
  bool _bizChecked = false;

  @override
  void initState() {
    super.initState();
    _ocrService = OcrService(serverBase: AppConfig.apiBaseUrl);
    corpnameFocusNode.requestFocus();

    corpCodeController.addListener(() {
      setState(() {}); // 조건 없이 무조건 갱신
    });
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

  // 기존 _bizNoHelperText 대체
  Widget _bizNoHelperText(String digits) {
    const hint = '사업자 등록 번호 숫자 10자리 (- 제외)';
    final base = TextStyle(
        fontSize: 14.sp, fontFamily: 'NotoSansKR', fontWeight: FontWeight.w500);

    if (digits.isEmpty) {
      return Text(hint, style: base.copyWith(color: Colors.grey)); // 입력 전: 회색
    }
    if (digits.length < 10) {
      return Text(hint, style: base.copyWith(color: Colors.red)); // 10자리 미만: 빨강
    }
    // 여기 오면 길이 10
    if (_bizNoDuplicate) {
      return Text('이미 등록된 사업자 등록 번호입니다.', // 중복: 빨강
          style: base.copyWith(color: Colors.red));
    }
    // 형식 OK(10자리) 이고 중복 아님 → 초록
    return Text(hint, style: base.copyWith(color: Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
    );
  }

  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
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
          onSubmitted: (_) async {
            if (corpnameController.text.trim().isNotEmpty) {
              await saveCertificationCache(); // ✅ 입력 즉시 캐시
              setState(() => stepIndex++);
            }
          },
        );

      case 1:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(ownerNameFocusNode);
        });
        focusLabel.value = '대표자 성함을\n알려주세요! 😝';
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
              setState(() => stepIndex++);
            }
          },
        );

      case 2:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(addressFocusNode);
        });
        focusLabel.value = '매칭에 활용되는\n주소를 입력해주세요!';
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
                stepIndex++;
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
                stepIndex++;
              });
            }
          }
        });

        return widget;

      case 3:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted)
            FocusScope.of(context).requestFocus(detailaddressFocusNode);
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
              onChanged: (_) => setState(() {}), // ← 추가
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                if (detailaddressController.text.trim().isNotEmpty) {
                  await saveCertificationCache(); // ✅
                  setState(() => stepIndex++);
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
          if (mounted) FocusScope.of(context).requestFocus(corpCodeFocusNode);
        });
        focusLabel.value = '사업자 등록번호를\n입력해주세요!';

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
                setState(() {
                  _bizChecked = false; // 입력이 바뀌면 무조건 미확정(버튼 비활성화)
                });

                _bizNoDebounce?.cancel();
                _bizNoDebounce =
                    Timer(const Duration(milliseconds: 250), () async {
                  final d =
                      corpCodeController.text.replaceAll(RegExp(r'\D'), '');

                  // 10자리 전엔 전부 미확정/비활성
                  if (d.length < 10) {
                    if (!mounted) return;
                    setState(() {
                      _bizChecking = false;
                      _bizNoDuplicate = false;
                      _bizChecked = false;
                    });
                    return;
                  }

                  if (!mounted) return;
                  setState(() => _bizChecking = true);

                  final query = d; // 응답 일치 여부 확인용 스냅샷
                  final notDup = await _checkBizNoDuplicate(query);
                  if (!mounted) return;

                  // 입력이 변경되었으면(레이스) 이 응답은 무시
                  if (corpCodeController.text.replaceAll(RegExp(r'\D'), '') !=
                      query) return;

                  setState(() {
                    _bizChecking = false;
                    _bizChecked = true; // ✅ 결과 확정
                    // _bizNoDuplicate는 _checkBizNoDuplicate에서 이미 세팅됨
                  });
                });
              },
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                final ok = await _validateBizNo();
                if (ok) {
                  await saveCertificationCache();
                  setState(() => stepIndex++);
                }
              },
            ),
            SizedBox(height: 8.h),

            // ✅ 숫자 노출 X, 상태에 따라 문구/색상만 변경
            _bizNoHelperText(_bizDigits),
          ],
        );

      case 5:
        focusLabel.value = '사업자 등록증을\n첨부해주세요! 📝';
        return SingleChildScrollView(
          child: Column(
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
                                fontFamily: 'NotoSansKR',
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
                                  fontFamily: 'NotoSansKR',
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
                onPressed: _ocrPassed
                    ? null
                    : () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                        );
                        if (result != null && result.files.isNotEmpty) {
                          setState(() {
                            pickedFile = result.files.first;
                            uploadedAt = DateTime.now().toLocal();
                          });
                          await saveCertificationCache();

                          // ✅ 다이얼로그 먼저 띄우고(로딩 상태)
                          final state = ValueNotifier<OcrJudgeState>(
                              const OcrJudgeState.loading());
                          // 다이얼로그는 대기하지 않고 떠 있게 둔 채로 OCR 진행
                          // (await 생략 가능하지만, Future 경고 피하려면 아래처럼 unawaited 느낌으로 실행)
                          // ignore: unawaited_futures
                          showOcrJudgeDialogProgressAware(context,
                              state: state);

                          // 이후 업로드+OCR 수행 → 완료되면 같은 다이얼로그에 결과 주입
                          await _uploadAndOcrWithDialog(state);
                        }
                      },
                icon: const Icon(Icons.attach_file, color: Colors.white),
                label: Text(_attachBtnText,
                    style: const TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero),
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'jpg, png, pdf 파일 형식만 첨부 가능하며, 회원가입 완료 후 내부 심사를 통해 가입이 취소 될 수 있습니다.',
              style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.grey),
            ),
            SizedBox(height: 16.h),
            // ✅ 건너뛰기 버튼 추가
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () async {
                  // 경고 팝업 표시
                  final shouldSkip = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text('⚠️ 주의',
                          style: TextStyle(
                              fontSize: 18.sp,
                              fontFamily: 'NotoSansKR',
                              fontWeight: FontWeight.w700)),
                      content: Text(
                        '사업자등록증을 등록하지 않아 서비스에 제한이 됩니다.\n\nitlab@itlab.io.kr에 사업자등록증을 첨부하여 보내주세요.',
                        style: TextStyle(
                            fontSize: 14.sp, fontFamily: 'NotoSansKR'),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text('취소',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.black)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text('건너뛰기',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.red)),
                        ),
                      ],
                    ),
                  );

                  if (shouldSkip == true) {
                    setState(() {
                      _proofOk = 0; // 건너뛰기 시 proof_ok = 0
                    });
                    await saveCertificationCache();
                    if (mounted) {
                      Navigator.pushNamed(
                          context, '/account_corp_certification');
                    }
                  }
                },
                child: Text('사업자등록증 없이 계속하기',
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey,
                        decoration: TextDecoration.underline)),
              ),
            ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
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

      // (선택) 로그
      debugPrint(
          '[CMP] name: "${detail.inName}" vs "${detail.ocrName}" => $nameOk');
      debugPrint(
          '[CMP] owner: "${detail.inOwner}" vs "${detail.ocrOwner}" => $ownerOk');
      debugPrint(
          '[CMP] biz : "${detail.inBiz}"   vs "${detail.ocrBiz}"   => $bizOk');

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
      debugPrint('사업자등록번호 중복 확인 오류: $e');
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

    setState(() {
      _bizNoDuplicate = dup; // true면 중복 문구, false면 정상/형식 결과로 표시
    });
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
      debugPrint('[CACHE] $k = ${prefs.get(k)}');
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
    final isLastStep = stepIndex == 5;
    final _bizDigits =
        corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final isAuthCodeValid = _bizDigits.length == 10 && !_bizNoDuplicate;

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
        case 5: // 파일 첨부
          return _ocrPassed;
        default:
          return false;
      }
    }();

    // 🔹 버튼 텍스트
    final buttonText = () => isLastStep ? '확인' : '다음';

    // ✅ 시스템 네비게이션 바 높이 고려
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          // ⬅ 이전 버튼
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
                        if (!_ocrPassed) {
                          await _showError(
                              'OCR 대조가 아직 완료되지 않았어요.\n파일을 첨부하고 결과 대조를 통과해 주세요.');
                          return;
                        }
                        await saveCertificationCache(); // ✅ 마지막에도 저장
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
                        setState(() => stepIndex++);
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
                buttonText(),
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
