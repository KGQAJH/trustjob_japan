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
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widget/blur_effect_loading.dart';
import '../api/services/ocr_service.dart';
import '../api/services/ocr_result.dart';
import 'package:trustjob/popup/msgbox_ocr.dart';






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

  bool _ocrRunning = false;
  bool _ocrPassed  = false;
  OcrResult? _ocrResult;
  List<String> _ocrLines = [];             // ✅ 추출 라인
  String _attachBtnText = '파일 찾기';       // ✅ 상태별 라벨

  final _ocrService = OcrService(serverBase: 'http://15.165.253.125:3000');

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
  String _noSpaces(String? s) => (s ?? '').replaceAll(RegExp(r'[\s\u3000]+'), '');
  String _pretty(String? s) => _stripLeadingLabel(s);

  // ✅ 비교/정규화 헬퍼
  String _norm(String? s) => (s ?? '').trim();
  String _digits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');
  String? _normDate8(String? s) {
    if (s == null) return null;
    final d = s.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length == 8 ? d : null;
  }
  String _onlyDigits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');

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
            onChanged: (_) => setState(() {}), // ← 추가
            textInputAction: TextInputAction.done,
            onSubmitted: (_) async {
              if (detailaddressController.text.trim().isNotEmpty) {
                try {
                  await _ensureCorpId();          // ← corpId 확보
                  setState(() => stepIndex++);
                } catch (e) {
                  await _showError('업체 임시 저장 중 오류가 발생했어요.\n$e');
                }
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
              onPressed: _ocrPassed ? null : () async {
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
                  final state = ValueNotifier<OcrJudgeState>(const OcrJudgeState.loading());
                  // 다이얼로그는 대기하지 않고 떠 있게 둔 채로 OCR 진행
                  // (await 생략 가능하지만, Future 경고 피하려면 아래처럼 unawaited 느낌으로 실행)
                  // ignore: unawaited_futures
                  showOcrJudgeDialogProgressAware(context, state: state);

                  // 이후 업로드+OCR 수행 → 완료되면 같은 다이얼로그에 결과 주입
                  await _uploadAndOcrWithDialog(state);
                }
              },
              icon: const Icon(Icons.attach_file, color: Colors.white),
              label: Text(_attachBtnText, style: const TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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

  // 4) 새 함수 추가: 다이얼로그 상태를 전달받아 내부에서 업데이트
  Future<void> _uploadAndOcrWithDialog(ValueNotifier<OcrJudgeState> dialogState) async {
    if (pickedFile?.path == null || _ocrPassed) return;

    // 화면 오버레이 제거 로직으로 변경했으므로 _ocrRunning 플래그 불필요
    setState(() { _ocrPassed = false; _ocrResult = null; });

    try {
      // (기존 업로드 로직 동일)
      final uploadReq = http.MultipartRequest(
        'POST', Uri.parse('http://15.165.253.125:3000/ocr/uploadProof'),
      );
      final prefs = await SharedPreferences.getInstance();
      final corpId = (prefs.getString('corpId') ?? '0');
      uploadReq.fields['corpId'] = corpId;
      uploadReq.files.add(await http.MultipartFile.fromPath('file', pickedFile!.path!, filename: pickedFile!.name));

      final uploadRes = await uploadReq.send();
      final uploadBody = await uploadRes.stream.bytesToString();
      if (uploadRes.statusCode != 200) {
        throw Exception('증빙 업로드 실패: ${uploadRes.statusCode} / $uploadBody');
      }
      final uploadJson = json.decode(uploadBody) as Map<String, dynamic>;
      final fileUrl = (uploadJson['url'] ?? uploadJson['fileUrl']) as String?;
      final s3Key   = uploadJson['s3Key'] as String?;

      if (fileUrl != null) await prefs.setString('proof_file_url', fileUrl);
      if (s3Key  != null) await prefs.setString('proof_file_s3key', s3Key);

      // OCR
      final ocrRes = await http.post(
        Uri.parse('http://15.165.253.125:3000/ocr/inferByUrl'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'corpId': corpId, 'fileUrl': fileUrl}),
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
        name:    data['name'],
        owner:   data['owner'],
        bizNo:   data['bizNo'],
        bizNoRaw:data['bizNoRaw'],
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
        inputName:  corpnameController.text,
        inputOwner: ownerNameController.text,
        inputAddress: addressController.text,
        inputBizNo:  corpCodeController.text,
        inputOpenDate8: null,
      );

      // 2) 핵심 3항목
      final bool bizOk   = detail.bizOk;
      final bool nameOk  = detail.nameOk;
      final bool ownerOk = detail.ownerOk;
      final bool coreAllOk = detail.allOkCore;

      // 3) 버튼/플래그 갱신 (✅ 이것만 남김)
      setState(() {
        _ocrPassed = coreAllOk;
        _attachBtnText = coreAllOk ? '✓ 인증 완료' : (pickedFile == null ? '파일 찾기' : '다시 선택');
      });

      // 4) 메시지박스 갱신
      dialogState.value = OcrJudgeState.result(
        bizOk: bizOk,
        nameOk: nameOk,
        ownerOk: ownerOk,
      );

      // (선택) 로그
      debugPrint('[CMP] name: "${detail.inName}" vs "${detail.ocrName}" => $nameOk');
      debugPrint('[CMP] owner: "${detail.inOwner}" vs "${detail.ocrOwner}" => $ownerOk');
      debugPrint('[CMP] biz : "${detail.inBiz}"   vs "${detail.ocrBiz}"   => $bizOk');


      // ✅ 다이얼로그를 결과 상태로 전환 (로딩 문구/스피너 → 라벨/결과 + 확인 버튼)
      dialogState.value = OcrJudgeState.result(bizOk: bizOk, nameOk: nameOk, ownerOk: ownerOk);
    } catch (e) {
      setState(() { _ocrPassed = false; _attachBtnText = (pickedFile == null ? '파일 찾기' : '다시 선택'); });
      // 다이얼로그가 이미 떠있다면 결과로 전환하여 불일치 느낌을 주되,
      // 실제 실패는 메시지 박스로 안내
      if (dialogState.value.loading) {
        dialogState.value = const OcrJudgeState.result(bizOk: false, nameOk: false, ownerOk: false);
      }
      await _showError('증빙 업로드/OCR 처리 중 오류가 발생했어요.\n$e');
    }
  }

  Future<String?> ensureCompany() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId'); // 로그인 시 저장된 값
    if (userId == null || userId.isEmpty) return null;

    final res = await http.post(
      Uri.parse('http://15.165.253.125:3000/company/ensure'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'userId': userId,
        'name': corpnameController.text.trim(),
        'owner': ownerNameController.text.trim(),
        'address': addressController.text.trim(),
        'addressDetail': detailaddressController.text.trim(),
        'bizNo': corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      }),
    );

    if (res.statusCode == 200) {
      final j = json.decode(res.body);
      if (j['ok'] == true && j['corpId'] != null) {
        await prefs.setString('corpId', j['corpId'].toString());
        return j['corpId'].toString();
      }
    }
    return null;
  }


  Future<String> _ensureCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString('corpId');
    if (existing != null && existing.isNotEmpty && existing != '0') {
      return existing;
    }

    // 서버에 ensure 호출 (userId는 로그인 시 확보한 값 사용)
    final userId = prefs.getString('userId'); // 로그인 시 저장돼 있어야 합니다.
    final resp = await http.post(
      Uri.parse('http://15.165.253.125:3000/company/ensure'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'name': corpnameController.text.trim(),
        'owner': ownerNameController.text.trim(),
        'address': addressController.text.trim(),
        'addressDetail': detailaddressController.text.trim(),
        'bizNo': corpCodeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      }),
    );

    if (resp.statusCode != 200) {
      throw Exception('company/ensure 실패: ${resp.statusCode} / ${resp.body}');
    }
    final json = jsonDecode(resp.body);
    if (json['ok'] != true) {
      throw Exception('company/ensure 실패: ${json['msg']}');
    }

    final corpId = json['corpId']?.toString() ?? '0';
    await prefs.setString('corpId', corpId);
    return corpId;
  }

  

  Future<void> _showOcrCheckDialog(Map<String, dynamic> o, bool passed) async {
    final name    = _pretty(o['name'] as String?);
    final owner   = _pretty(o['owner'] as String?);
    final bizNoRaw = _pretty(o['bizNoRaw'] as String?); // 서버 원본(있으면 사용)
    final address = _pretty(o['address'] as String?);
    final bizNo    = _onlyDigits(_pretty(o['bizNo'] as String?)).isNotEmpty
    ? _onlyDigits(_pretty(o['bizNo'] as String?))
    : _onlyDigits(bizNoRaw); // bizNo 없으면 bizNoRaw에서 숫자만 추출

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          passed ? '✅ 대조 완료' : '⚠️ 대조 결과 확인',
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Text(
            '상호: $name\n'
            '대표자: $owner\n'
            '사업자번호: $bizNo\n' // ← 하이픈 제거된 숫자만 노출
            '주소: $address\n',
            style: TextStyle(fontSize: 14.sp),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('확인', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
  }

  Future<void> _showError(String msg) async {
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('오류', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700)),
        content: Text(msg, style: TextStyle(fontSize: 14.sp)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('닫기', style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );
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
          return _ocrPassed; // ✅ pass 일 때만 다음 버튼 활성화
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
                      if (!_ocrPassed) {
                        // 미통과 안내
                        await _showError('OCR 대조가 아직 완료되지 않았어요.\n파일을 첨부하고 결과 대조를 통과해 주세요.');
                        return;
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

