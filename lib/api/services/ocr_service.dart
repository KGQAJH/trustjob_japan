import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '/api/services/ocr_result.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// OCR 업로드 + 항목 비교 유틸
class OcrService {
  OcrService({String? serverBase}) : serverBase = serverBase ?? AppConfig.apiBaseUrl;
  final String serverBase;

  // -------------------------
  // 1) 업로드 + OCR 호출
  // -------------------------
  Future<OcrResult> uploadAndOcr({
    required PlatformFile pickedFile,
    required String corpId,
  }) async {
    if (pickedFile.path == null) {
      throw Exception('파일 경로가 없습니다.');
    }
    final uri = Uri.parse('$serverBase/ocr/infer');
    final req = http.MultipartRequest('POST', uri)
      ..fields['corpId'] = corpId
      ..files.add(await http.MultipartFile.fromPath(
        'file',
        pickedFile.path!,
        filename: pickedFile.name,
      ));

    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode != 200) {
      throw Exception('OCR 서버 오류: ${streamed.statusCode} / $body');
    }
    final jsonResp = json.decode(body) as Map<String, dynamic>;
    if (jsonResp['success'] != true) {
      throw Exception('OCR 실패: ${jsonResp['message'] ?? 'unknown'}');
    }
    return OcrResult.fromJson(jsonResp);
  }

  // -------------------------
  // 2) 정규화 유틸 (private)
  // -------------------------
  final RegExp _leadingLabel = RegExp(
    r'^\s*(?:'
    r'상호|법인명(?:\(단체명\))?|업체명|'
    r'대표\s*자|대표자명|대표이사|성명|대표자\s*성명|대표자이름|대표명|대표|대표자姓名|姓名|氏名|'
    r'사업자\s*등록\s*번호|사업자\s*번호|'
    r'사업장\s*소재지|소재지|주소|'
    r'개업\s*연월일|개업일'
    r')\s*[:：·\-]?\s*',
    caseSensitive: false,
    unicode: true,
  );

  String _stripLeadingLabel(String? s) {
    final t = (s ?? '').trim();
    return t.replaceFirst(_leadingLabel, '');
  }

  String _collapseSpaces(String? s) =>
      (s ?? '').replaceAll(RegExp(r'[\s\u3000]+'), '');

  String _normalizeCompanyName(String? s) {
    var t = _stripLeadingLabel(s);

    // ㈜ → (주) 통일
    t = t.replaceAll('㈜', '(주)');

    // ✅ OCR에서 "법"이 잘려서 "인명(단체명)" 또는 "인명단체명" 형태로 올 수 있으므로 처리
    // "법인명(단체명)", "인명(단체명)", "인명단체명" 등 제거
    t = t.replaceFirst(RegExp(
      r'^(법인명|인명)?\s*[\(\（]?\s*(단체명)?\s*[\)\）]?\s*',
      caseSensitive: false,
    ), '');

    // 앞/뒤 회사형태 제거
    t = t.replaceAll(RegExp(
      r'^(주식회사|유한회사|합자회사|합명회사|사단법인|재단법인|\(주\))\s*',
      caseSensitive: false,
    ), '');
    t = t.replaceAll(RegExp(
      r'\s*(주식회사|유한회사|합자회사|합명회사|사단법인|재단법인|\(주\))$',
      caseSensitive: false,
    ), '');

    // 기호 제거 + 공백/전각공백 제거 → 소문자
    t = _collapseSpaces(t)
    .replaceAll(RegExp("[·\\.\\-_/(){}\\[\\]<>,:;~^""\"'`|\\\\]+"), "");

    // ✅ 공백 제거 후에도 앞에 남아있을 수 있는 레이블 제거
    t = t.replaceFirst(RegExp(r'^(인명단체명|인명|단체명|법인명)+'), '');

    return t.toLowerCase();
  }

  // 사람 이름 정규화 (라벨/직함/도장표기 제거 + 공백/기호 제거 + 제로폭문자 제거 + 라벨이 앞에 붙은 경우 강제 제거)
  String _normalizePersonName(String? s) {
    var t = _stripLeadingLabel(s);

    // 0) 제로폭문자 및 특수 공백 문자 제거 (복붙 이슈 방지)
    t = t.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF\u00A0\u2000-\u200A\u202F\u205F\u3000]'), '');

    // 1) 괄호 및 괄호 안 내용 제거 (예: "대표자(성명)", "(인)")
    t = t.replaceAll(RegExp(r'[\(\（][^)\）]*[\)\）]'), '');

    // 2) 공백/구분자 없이 라벨이 바로 붙은 경우도 제거 (예: "대표자이승주", "대표이사홍길동", "성명이영희")
    // ✅ OCR에서 "대"가 잘려서 "표자:이승주" 형태로 올 수 있으므로 "표자"도 추가
    t = t.replaceFirst(RegExp(r'^(대표이사|대표자명|대표자|표자명|표자|대표|성명|姓名|氏名)[\s:：·\-]*', caseSensitive: false), '');

    // 3) 뒷부분에 직함/도장 표기가 붙은 경우 제거
    t = t.replaceAll(RegExp(r'\s*(대표이사|대표|성명|직인|도장|印|인)$'), '');

    // 4) 공백(전각 포함) 압축 + 각종 기호 제거
    t = _collapseSpaces(t)
        .replaceAll(RegExp("[·\\.\\-_/(){}\\[\\]<>,:;~^""\"'`|\\\\（）:：]+"), "");

    // 5) 압축 이후에도 앞쪽에 라벨이 남아있다면 한 번 더 제거 (이중 안전망)
    // ✅ "표자" 패턴 추가
    t = t.replaceFirst(RegExp(r'^(대표이사|대표자명|대표자|표자명|표자|대표|성명|姓名|氏名)+'), '');

    // 6) 최종 trim
    return t.trim().toLowerCase();
  }


  String _digits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');

  String? _normDate8(String? s) {
    if (s == null) return null;
    final d = s.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length == 8 ? d : null;
  }

  // -------------------------
  // 3) 비교 결과 DTO + 비교 메서드
  // -------------------------
  OcrMatchDetail compareDetail({
    required OcrResult ocr,
    String? inputName,
    String? inputOwner,
    String? inputAddress,
    String? inputBizNo,
    String? inputOpenDate8,
  }) {
    // 입력 정규화
    final inName  = _normalizeCompanyName(inputName);
    final inOwner = _normalizePersonName(inputOwner);
    final inAddr  = _collapseSpaces(_stripLeadingLabel(inputAddress));
    final inBiz   = _digits(inputBizNo);
    final inOpen  = _normDate8(inputOpenDate8);

    // OCR 정규화
    final oName  = _normalizeCompanyName(ocr.name);
    final oOwner = _normalizePersonName(ocr.owner);
    final oAddr  = _collapseSpaces(_stripLeadingLabel(ocr.address));
    final oBiz   = _digits(ocr.bizNo?.isNotEmpty == true ? ocr.bizNo : ocr.bizNoRaw);
    final oOpen  = _normDate8(ocr.openDate);

    // ✅ 항목별 판정 (정확 일치 또는 포함 여부로 판정)
    // - 정확 일치 우선, 실패 시 OCR 결과에 입력값이 포함되어 있으면 통과
    // - 예: OCR이 "인명단체명주식회사잇랩"이고 입력이 "잇랩"이면 통과
    final nameOk  = inName.isEmpty  ? true : (oName.isNotEmpty && (oName == inName || oName.contains(inName) || inName.contains(oName)));
    final ownerOk = inOwner.isEmpty ? true : (oOwner.isNotEmpty && (oOwner == inOwner || oOwner.contains(inOwner) || inOwner.contains(oOwner)));
    final addrOk  = inAddr.isEmpty  ? true : (oAddr.isNotEmpty && oAddr == inAddr);
    final bizOk   = inBiz.isEmpty   ? true : (oBiz.isNotEmpty && oBiz == inBiz);
    final openOk  = (inOpen == null) ? true : (oOpen != null && oOpen == inOpen);

    return OcrMatchDetail(
      nameOk: nameOk,
      ownerOk: ownerOk,
      bizOk: bizOk,
      addrOk: addrOk,
      openOk: openOk,
      inName: inName,   ocrName: oName,
      inOwner: inOwner, ocrOwner: oOwner,
      inBiz: inBiz,     ocrBiz: oBiz,
    );
  }
}

/// 비교 결과 DTO
class OcrMatchDetail {
  final bool nameOk;
  final bool ownerOk;
  final bool bizOk;
  final bool addrOk;
  final bool openOk;

  // 디버그용 문자열
  final String inName, ocrName;
  final String inOwner, ocrOwner;
  final String inBiz, ocrBiz;

  bool get allOkCore => nameOk && ownerOk && bizOk;
  bool get allOkFull => nameOk && ownerOk && bizOk && addrOk && openOk;

  const OcrMatchDetail({
    required this.nameOk,
    required this.ownerOk,
    required this.bizOk,
    required this.addrOk,
    required this.openOk,
    required this.inName,
    required this.ocrName,
    required this.inOwner,
    required this.ocrOwner,
    required this.inBiz,
    required this.ocrBiz,
  });
}
