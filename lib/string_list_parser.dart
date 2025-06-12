import 'dart:convert';

/// 서버 응답 값이
///   • List                → 그대로 반환
///   • JSON 배열(String)   → 디코드해 List<String> 반환
///   • 콤마(,) 구분 String → 분할해 List<String> 반환
///   • 그 외               → 단일 요소 List 로 래핑
List<String> parseStringList(dynamic value) {
  if (value == null) return [];

  // ① 이미 List 인 경우
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }

  // ② 문자열인 경우
  if (value is String) {
    final trimmed = value.trim();

    // ②-A JSON 배열 문자열  e.g. '["A","B"]'
    if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        // 파싱 실패 → 아래 콤마 분리 로직으로 넘어감
      }
    }

    // ②-B 콤마 구분 문자열  e.g. 'A,B,C'
    if (trimmed.contains(',')) {
      return trimmed
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    // ②-C 단일 문자열
    return [trimmed];
  }

  // ③ 그 밖의 타입 (int 등)도 문자열로 래핑
  return [value.toString()];
}
