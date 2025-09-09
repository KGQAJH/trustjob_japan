import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// CLOVA OCR (Template/General) 호출을 담당하는 경량 서비스.
/// - 템플릿 버전(또는 general) 엔드포인트의 invokeUrl 과 X-OCR-SECRET 을 주입 받아 사용하는 방식.
/// - 사업자등록증에 맞춘 필드 파서(heuristic) 예시 포함.
/// - 절대 클라이언트에 키를 하드코딩하지 마세요! (백엔드 프록시 권장)
class ClovaOcrService {
  /// API Gateway Invoke URL (예: https://xxxx.apigw.ntruss.com/custom/v1/{appId}/{version}/infer)
  final String invokeUrl;

  /// X-OCR-SECRET (백엔드 프록시 통해 주고받는 것을 권장)
  final String xOcrSecret;

  /// [useMultipart]가 true면 multipart/form-data 전송, false면 JSON(Base64) 전송
  final bool useMultipart;

  const ClovaOcrService({
    required this.invokeUrl,
    required this.xOcrSecret,
    this.useMultipart = false,
  });

  /// 이미지 바이트를 CLOVA OCR로 전달하여 원문 응답(JSON)을 수신
  Future<Map<String, dynamic>> inferBytes(
    Uint8List imageBytes, {
    String fileName = 'biz_license',
    String fileFormat = 'jpg',
    Map<String, dynamic>? extra, // 필요 시 템플릿 파라미터
  }) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final requestId = _uuidLike();

    if (useMultipart) {
      // multipart/form-data
      final uri = Uri.parse(invokeUrl);
      final req = http.MultipartRequest('POST', uri);
      req.headers['X-OCR-SECRET'] = xOcrSecret;

      // message 필드 (JSON)
      final msg = {
        'version': 'V2',
        'requestId': requestId,
        'timestamp': ts,
        ...?extra,
      };
      req.fields['message'] = jsonEncode(msg);

      // 이미지 파일
      req.files.add(http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: '$fileName.$fileFormat',
        contentType: _contentType(fileFormat),
      ));

      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode != 200) {
        throw Exception('CLOVA OCR error: ${res.statusCode} ${res.body}');
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    } else {
      // application/json (base64)
      final payload = {
        'version': 'V2',
        'requestId': requestId,
        'timestamp': ts,
        ...?extra,
        'images': [
          {
            'format': fileFormat,
            'name': fileName,
            'data': base64Encode(imageBytes),
          }
        ]
      };

      final res = await http.post(
        Uri.parse(invokeUrl),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json; charset=UTF-8',
          'X-OCR-SECRET': xOcrSecret,
        },
        body: jsonEncode(payload),
      );
      if (res.statusCode != 200) {
        throw Exception('CLOVA OCR error: ${res.statusCode} ${res.body}');
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
  }

  /// 파일 경로로부터 OCR 수행
  Future<Map<String, dynamic>> inferFile(
    File file, {
    Map<String, dynamic>? extra,
  }) async {
    final bytes = await file.readAsBytes();
    final ext = _inferExt(file.path);
    return inferBytes(bytes, fileName: _inferName(file.path), fileFormat: ext, extra: extra);
  }

  /// CLOVA 응답(JSON)에서 사업자등록증 주요 필드를 최대한 추출하는 헬퍼 (heuristic)
  /// - 템플릿을 정확히 구성했다면 템플릿 내 field 이름으로 매핑하는 편이 가장 정확합니다.
  /// - 여기선 일반/템플릿 응답을 모두 처리하려는 범용 예시를 제공합니다.
  Map<String, String> extractBizFields(Map<String, dynamic> ocrJson) {
    // 공통 형태: images[0].fields[].inferText or images[0].inferResult.fields[]
    // 엔진/버전에 따라 응답 구조가 약간 다릅니다. 아래는 방어적으로 탐색합니다.
    final images = (ocrJson['images'] as List?) ?? [];
    if (images.isEmpty) return {};

    // 여러 구조 케이스 대비
    final List<dynamic> candidates = [
      images.first['fields'],
      images.first['inferResult']?['fields'],
      images.first['result']?['fields'],
      images.first['matchedTemplate']?['name'], // 템플릿명 체크용
    ].where((e) => e != null).toList();

    final List<dynamic> fields = candidates.firstWhere(
      (e) => e is List,
      orElse: () => <dynamic>[],
    ) as List<dynamic>;

    // 텍스트 모음
    final texts = <String>[];
    for (final f in fields) {
      final t = (f['inferText'] ?? f['text'] ?? '').toString();
      if (t.trim().isNotEmpty) texts.add(t);
    }

    // 휴리스틱 추출
    // 사업자등록번호: 3-2-5 또는 숫자 10자리
    final bizNo = _firstMatch(
      texts,
      RegExp(r'(\d{3})[-\s]?(\d{2})[-\s]?(\d{5})'),
    );

    // 상호(법인명) / 대표자 / 개업일 / 주소
    // 텍스트 라인에 전/후 단어를 참조하여 뽑는 간단한 휴리스틱
    String? name, owner, openDate, addr;

    for (final t in texts) {
      final s = t.replaceAll(' ', '');
      if (name == null && (t.contains('상호') || t.contains('법인명'))) {
        name = _afterColon(t) ?? _afterLabel(t, ['상호', '법인명']);
      }
      if (owner == null && (t.contains('대표자') || t.contains('대표'))) {
        owner = _afterColon(t) ?? _afterLabel(t, ['대표자', '대표']);
      }
      if (openDate == null && (s.contains('개업일') || s.contains('개업연월일'))) {
        openDate = _firstMatch([t], RegExp(r'(\d{4})[./년-]\s?(\d{1,2})[./월-]?\s?(\d{1,2})'));
      }
      if (addr == null && (t.contains('사업장소재지') || t.contains('소재지') || t.contains('주소'))) {
        addr = _afterColon(t) ?? _afterLabel(t, ['사업장 소재지', '소재지', '주소']);
      }
    }

    // 포스트프로세싱
    final normalizedBizNo = bizNo?.replaceAll(RegExp(r'\D'), '');
    final normalizedDate = _normalizeDate(openDate); // 2024.01.02 → 20240102
    final result = <String, String>{
      if (name != null && name!.trim().isNotEmpty) 'name': name!.trim(),
      if (owner != null && owner!.trim().isNotEmpty) 'owner': owner!.trim(),
      if (normalizedBizNo != null && normalizedBizNo.length == 10) 'bizNo': normalizedBizNo,
      if (normalizedDate != null) 'openDate': normalizedDate,
      if (addr != null && addr!.trim().isNotEmpty) 'address': addr!.trim(),
    };
    return result;
  }

  // ---------- Private helpers ----------

  String _uuidLike() {
    final r = Random();
    String four() => r.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    return '${four()}${four()}-${four()}-${four()}-${four()}-${four()}${four()}${four()}';
  }

  String _inferExt(String path) {
    final ext = path.split('.').last.toLowerCase();
    return (ext == 'jpeg') ? 'jpg' : ext;
  }

  String _inferName(String path) {
    return path.split('/').last.split('.').first;
  }

  String? _afterColon(String s) {
    final idx = s.indexOf(':');
    if (idx == -1) return null;
    return s.substring(idx + 1).trim();
    // "대표자: 홍길동" → "홍길동"
  }

  String? _afterLabel(String s, List<String> labels) {
    for (final label in labels) {
      final i = s.indexOf(label);
      if (i >= 0) {
        final tail = s.substring(i + label.length).replaceAll(RegExp(r'^[\s:：-]+'), '');
        if (tail.isNotEmpty) return tail.trim();
      }
    }
    return null;
  }

  String? _firstMatch(List<String> pool, RegExp re) {
    for (final p in pool) {
      final m = re.firstMatch(p);
      if (m != null) return m.group(0);
    }
    return null;
  }

  String? _normalizeDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final m = RegExp(r'(\d{4})[./년-]?\s?(\d{1,2})[./월-]?\s?(\d{1,2})').firstMatch(raw);
    if (m == null) return null;
    final y = m.group(1)!;
    final mm = m.group(2)!.padLeft(2, '0');
    final dd = m.group(3)!.padLeft(2, '0');
    return '$y$mm$dd';
  }
MediaType? _contentType(String ext) {
  // 간단한 content-type
  switch (ext.toLowerCase()) {
    case 'png':
      return MediaType('image', 'png');
    case 'jpg':
    case 'jpeg':
      return MediaType('image', 'jpeg');
    case 'pdf':
      return MediaType('application', 'pdf');
    default:
      return null;
  }
}
}
