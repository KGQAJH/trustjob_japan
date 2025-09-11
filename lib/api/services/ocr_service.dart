import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '/api/services/ocr_result.dart';

class OcrService {
  OcrService({this.serverBase = 'http://15.165.253.125:3000'});
  final String serverBase;

  Future<OcrResult> uploadAndOcr({
    required PlatformFile pickedFile,
    required String corpId, // 최종 company.id
  }) async {
    if (pickedFile.path == null) {
      throw Exception('파일 경로가 없습니다.');
    }
    final uri = Uri.parse('$serverBase/ocr/infer');
    final req = http.MultipartRequest('POST', uri);
    req.fields['corpId'] = corpId;
    req.files.add(await http.MultipartFile.fromPath(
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

  // 입력값 vs OCR 결과 대조 유틸
  bool compare({
    required OcrResult ocr,
    String? inputName,
    String? inputOwner,
    String? inputAddress,
    String? inputBizNo,
    String? inputOpenDate8, // YYYYMMDD(선택)
  }) {
    String _norm(String? s) => (s ?? '').trim();
    String _digits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');
    String? _normDate8(String? s) {
      if (s == null) return null;
      final d = s.replaceAll(RegExp(r'[^0-9]'), '');
      return d.length == 8 ? d : null;
    }

    final inName    = _norm(inputName);
    final inOwner   = _norm(inputOwner);
    final inAddr    = _norm(inputAddress);
    final inBiz     = _digits(inputBizNo);
    final inOpen    = _normDate8(inputOpenDate8);

    final oName     = _norm(ocr.name);
    final oOwner    = _norm(ocr.owner);
    final oAddr     = _norm(ocr.address);
    final oBiz      = _digits(ocr.bizNo);
    final oOpen     = _normDate8(ocr.openDate);

    final nameOk  = inName.isEmpty  || oName.isEmpty  ? true : (oName == inName);
    final ownerOk = inOwner.isEmpty || oOwner.isEmpty ? true : (oOwner == inOwner);
    final addrOk  = inAddr.isEmpty  || oAddr.isEmpty  ? true : (oAddr.contains(inAddr) || inAddr.contains(oAddr));
    final bizOk   = inBiz.isEmpty   || oBiz.isEmpty   ? true : (oBiz == inBiz);
    final openOk  = (inOpen == null) || (oOpen == null) ? true : (oOpen == inOpen);

    return nameOk && ownerOk && addrOk && bizOk && openOk;
  }
}
