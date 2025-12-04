import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// 서버 베이스 URL (환경별로 자동 설정)
final String kAdsBase = AppConfig.apiBaseUrl;

/// 상대경로 → 절대경로 (http 그대로 유지)
String _absHttp(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) return url;
  final sep = url.startsWith('/') ? '' : '/';
  return '$kAdsBase$sep$url';
}

/// post_ads 기본 모델(프리패치엔 이미지/타입만 필요)
class PostAd {
  final int id;
  final String type;        // panel | big | ...
  final String imageUrl;    // 절대경로(http)
  PostAd({required this.id, required this.type, required this.imageUrl});

  factory PostAd.fromJson(Map<String, dynamic> j) {
    final raw = (j['image_url'] ?? j['imageUrl'] ?? '').toString();
    final type = (j['ads_type'] ?? j['adsType'] ?? '').toString();
    return PostAd(
      id: (j['id'] ?? 0) as int,
      type: type,
      imageUrl: _absHttp(raw),
    );
  }
}

/// 앱 시작 시 이미지 프리패치를 전담
class AdsRepository {
  AdsRepository._();
  static final AdsRepository I = AdsRepository._();

  /// 공통 GET 유틸
  Future<Map<String, dynamic>?> _getJson(String url) async {
    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(res.body);
    return (body is Map<String, dynamic>) ? body : null;
  }

  /// post-ads 조회 (type 필터가 null이면 서버 전체 반환(백엔드가 허용 시))
  Future<List<PostAd>> fetchPostAds({String? type, int limit = 50, bool activeOnly = true}) async {
    final params = <String>[
      if (type != null) 'type=$type',
      if (activeOnly) 'active=1',
      'order=recent',
      'limit=$limit',
    ].join('&');

    final url = '$kAdsBase/post-ads?${params.isEmpty ? '' : params}';
    final json = await _getJson(url);
    final items = (json?['items'] as List?) ?? const [];
    return items
        .whereType<Map>()
        .map((e) => PostAd.fromJson(e.cast<String, dynamic>()))
        .where((e) => e.imageUrl.isNotEmpty)
        .toList(growable: false);
  }

  /// overlay 단일 광고 이미지(활성/폴백) 미리워밍
  Future<void> prefetchOverlay(BuildContext context) async {
    try {
      final json = await _getJson('$kAdsBase/post-ads/overlay');
      if (json == null) return;
      final enabled = json['enabled'] == true;
      final ad = (json['ad'] as Map?)?.cast<String, dynamic>();
      final adUrl = _absHttp(ad?['image_url'] as String?);
      final fbUrl = _absHttp(json['fallbackImageUrl'] as String?);
      final url = enabled ? adUrl : fbUrl;
      if (url == null || url.isEmpty) return;

      // SVG는 http GET으로 캐시 워밍, 비트맵은 이미지 캐시 프리로드
      if (url.toLowerCase().endsWith('.svg')) {
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
      } else {
        await precacheImage(NetworkImage(url), context);
      }
    } catch (_) {/* 실패 무시 */}
  }

  /// 특정 타입들의 post_ads 이미지를 프리패치
  Future<void> prefetchTypes(BuildContext context, List<String> types, {int limitPerType = 50}) async {
    for (final t in types) {
      try {
        final list = await fetchPostAds(type: t, limit: limitPerType);
        for (final ad in list) {
          final url = ad.imageUrl;
          if (url.toLowerCase().endsWith('.svg')) {
            // flutter_svg 구버전 호환: http GET만 수행해서 네트워크 캐시 데우기
            await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
          } else {
            await precacheImage(NetworkImage(url), context);
          }
        }
      } catch (_) {/* 타입별 실패는 넘어감 */}
    }
  }

  /// 🔹 앱 시작용: panel/big + overlay 모두 프리패치
  Future<void> prefetchOnAppStart(BuildContext context) async {
    // panel, big 먼저
    await prefetchTypes(context, const ['panel', 'big'], limitPerType: 60);
    // overlay(단일)
    await prefetchOverlay(context);
  }
}
