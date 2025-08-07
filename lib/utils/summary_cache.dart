import 'package:hive_flutter/hive_flutter.dart';

/// ─────────────────────────────────────────────
/// AI 요약 전용 캐시
/// 1) 메모리(Map)   : 앱 실행 중 초고속 조회
/// 2) 디스크(Hive) : 재시작 후에도 유지, TTL 만료 검사
/// ─────────────────────────────────────────────
class SummaryCache {
  // ─── 싱글턴 ──────────────────────────────────
  SummaryCache._();
  static final SummaryCache _inst = SummaryCache._();
  factory SummaryCache() => _inst;

  // ─── 메모리 캐시 ─────────────────────────────
  final Map<String, String> _mem = {};

  /*──────────────────────── GETTERS ────────────────*/

  /// 메모리에서만 조회 (TTL 미검사)
  String? getMem(String key) => _mem[key];

  /// mem → disk 순으로 조회, 필요하면 mem warm-up
  String? fetch(String key) {
    // ① 메모리 HIT
    final memVal = _mem[key];
    if (memVal != null) return memVal;

    // ② 디스크 HIT
    final diskVal = _getDisk(key);
    if (diskVal != null) _mem[key] = diskVal; // warm-up
    return diskVal;
  }

  /*──────────────────────── SETTERS ────────────────*/

  /// 메모리 + 디스크 동시 저장 (기본 TTL 24 h)
  void set(
    String key,
    String value, {
    Duration ttl = const Duration(hours: 24),
  }) {
    _mem[key] = value;
    _setDisk(key, value, ttl: ttl);
  }

  /*──────────────────────── DISK (HIVE) ────────────*/

  /// 내부: 디스크 저장
  Future<void> _setDisk(
    String key,
    String value, {
    required Duration ttl,
  }) async {
    final box = await Hive.openBox('aiSummary');
    box.put(key, {
      'value': value,
      'expires': DateTime.now().add(ttl).millisecondsSinceEpoch, // 만료 시각 저장
    });
  }

  /// 내부: 디스크 조회 + TTL 검사
  String? _getDisk(String key) {
    // Box 가 열려있지 않으면 즉시 열기
    final box = Hive.isBoxOpen('aiSummary')
        ? Hive.box('aiSummary')
        : Hive.openBox('aiSummary') as Box;
    final data = box.get(key);
    if (data == null) return null;

    final expires = DateTime.fromMillisecondsSinceEpoch(data['expires'] as int);
    if (DateTime.now().isAfter(expires)) {
      // TTL 만료 ⇒ 삭제 후 miss
      box.delete(key);
      return null;
    }
    return data['value'] as String?;
  }
}
