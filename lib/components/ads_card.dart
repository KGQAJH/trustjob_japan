import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import


/// 광고 데이터 (UI 그대로 사용)
class AdItem {
  final int id;
  final String imageUrl;
  final String title;
  final String? summary;

  final Color titleColor;
  final double titleFontSize;

  final Color summaryColor;
  final double summaryFontSize;

  final Color fontBgColor;
  final double fontBgOpacity;

  final bool shadow;         // 1/true → 텍스트 그림자
  final String? actType;     // 'url' | 'route' | null
  final String? action;      // 외부 링크 또는 라우트

  const AdItem({
    required this.id,
    required this.imageUrl,
    required this.title,
    required this.summary,
    required this.titleColor,
    required this.titleFontSize,
    required this.summaryColor,
    required this.summaryFontSize,
    required this.fontBgColor,
    required this.fontBgOpacity,
    required this.shadow,
    this.actType,
    this.action,
  });


// -------- 파서 유틸 --------
  static Color _parseHex(String? hex, {Color fallback = Colors.white}) {
    if (hex == null || hex.isEmpty) return fallback;
    var v = hex.trim();
    if (!v.startsWith('#')) v = '#$v';
    if (v.length == 4) {
      final r = v[1], g = v[2], b = v[3];
      v = '#$r$r$g$g$b$b';
    }
    try { return Color(int.parse(v.substring(1), radix: 16) + 0xFF000000); }
    catch (_) { return fallback; }
  }

  static double _toDouble(dynamic x, double dft) {
    if (x == null) return dft;
    if (x is num) return x.toDouble();
    return double.tryParse('$x') ?? dft;
  }

  static bool _toBool(dynamic v, {bool dft = false}) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == '1' || s == 'true' || s == 'y' || s == 'yes';
    }
    return dft;
  }

  static String? _norm(dynamic v) {
    if (v == null) return null;
    final s = '$v'.trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return s;
  }

  factory AdItem.fromJson(Map<String, dynamic> j) {
    // summary 여러 키 대응(혹시 서버 확장될 경우 대비)
    final summary = _norm(j['summary']) ??
        _norm(j['desc']) ??
        _norm(j['description']) ??
        _norm(j['content']) ??
        _norm(j['sub_title']) ??
        _norm(j['subTitle']);

    // shadow / shdow 둘 다 대응
    final shadowVal = j.containsKey('shadow') ? j['shadow'] : j['shdow'];

    return AdItem(
      id: (j['id'] ?? 0) as int,
      imageUrl: _absHttp((j['image_url'] ?? j['imageUrl'] ?? '').toString()),
      title: (j['title'] ?? '').toString(),
      summary: summary,
      titleColor: _parseHex(j['title_color'] as String?, fallback: Colors.white),
      titleFontSize: _toDouble(j['title_font_size'], 18),
      summaryColor: _parseHex(j['summary_color'] as String?, fallback: Colors.white),
      summaryFontSize: _toDouble(j['summary_font_size'], 14),
      fontBgColor: _parseHex(j['font_bg_color'] as String?, fallback: Colors.black),
      fontBgOpacity: _toDouble(j['font_bg_opacity'], 0.2).clamp(0.0, 1.0).toDouble(),
      shadow: _toBool(shadowVal, dft: false),
      actType: (j['act_type'] ?? j['actType'])?.toString().toLowerCase(),
      action: _norm(j['action']),
    );
  }
}

/// 공통 텍스트 그림자 프리셋
List<Shadow> _kTextShadows(Color base) => [
  Shadow(offset: const Offset(0, 1.5), blurRadius: 6, color: base.withOpacity(0.55)),
  Shadow(offset: const Offset(0, 0),   blurRadius: 1, color: base.withOpacity(0.25)),
];


/// 서버 URL
final String _kBaseUrl = '${AppConfig.apiBaseUrl}'; // 운영 서버

// 상대경로 → 절대경로 (http 유지)
String _absHttp(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return url; // ← 원본 유지 (http 강제 변경 금지)
  }
  final sep = url.startsWith('/') ? '' : '/';
  return '$_kBaseUrl$sep$url';
}

/// 카드 4개를 2×2 그리드로 보여 주는 위젯(서버 패널 광고 로드)
class CardAds extends StatefulWidget {
  const CardAds({Key? key, this.limit = 4}) : super(key: key);

  /// 가져올 개수(기본 4)
  final int limit;

  @override
  State<CardAds> createState() => _CardAdsState();
}

class _CardAdsState extends State<CardAds> {
  List<AdItem> _ads = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFromServer();
  }

  Future<void> _loadFromServer() async {
    try {
      final uri = Uri.parse(
        '$_kBaseUrl/post-ads?type=panel&active=1&order=recent&limit=${widget.limit}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) {
        setState(() { _loading = false; _ads = const []; });
        return;
      }
      final map = jsonDecode(res.body);
      final items = (map['items'] as List?) ?? const [];
      final list = items.map((e) {
        final m = (e as Map).cast<String, dynamic>();
        return AdItem.fromJson(m);                    // ← fromJson으로 전체 컬럼 파싱
      }).where((a) => a.imageUrl.isNotEmpty).toList();

      if (!mounted) return;
      setState(() { _loading = false; _ads = list; });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _ads = const []; });
    }
  }



  @override
  Widget build(BuildContext context) {
    if (_loading) {
      // 로딩 중엔 똑같은 레이아웃에 회색 플레이스홀더만
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: widget.limit,
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.50,
        ),
        itemBuilder: (_, __) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(color: Colors.grey.shade300),
        ),
      );
    }

    if (_ads.isEmpty) return const SizedBox.shrink(); // 서버 패널 광고 없으면 자리 제거

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _ads.length,
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // 열 수 → 2 (기존 카드와 동일)
        mainAxisSpacing: 10, // 세로 간격 → 10
        crossAxisSpacing: 10, // 가로 간격 → 10
        childAspectRatio: 0.50, // 폭/높이 비율 → 0.50 (기존 유지)
      ),
      itemBuilder: (_, i) => _AdCard(_ads[i]),
    );
  }
}


/// 실제 카드 UI
class _AdCard extends StatelessWidget {
  const _AdCard(this.ad);
  final AdItem ad;

  Future<void> _onTap(BuildContext context) async {
    final t = ad.actType;
    final a = ad.action;
    if (t == null || a == null || a.isEmpty) return;

    if (t == 'url') {
      try {
        final uri = Uri.parse(a);
        // URL 유효성 검증
        if (!uri.hasScheme) {
          print('⚠️ Invalid URL (no scheme): $a');
          return;
        }

        print('🔗 Opening URL: $uri');

        // canLaunchUrl 체크 없이 바로 실행 (더 안정적)
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!launched) {
          print('❌ Failed to launch URL: $uri');
        } else {
          print('✅ Successfully launched URL');
        }
      } catch (e) {
        print('❌ Error launching URL: $e');
      }
      return;
    }

    if (t == 'route') {
      if (a.isNotEmpty && context.mounted) {
        Navigator.of(context).pushNamed(a);
      }
      return;
    }
  }

  /// SVG (.svg) ↔ 비트맵 자동 처리 + 에러 플레이스홀더
  Widget _buildImage(String url, BuildContext context) {
    final fixed = url; // ← 원본 유지 (http 그대로)
    final isSvg = fixed.toLowerCase().endsWith('.svg');

    if (isSvg) {
      return fixed.startsWith('http')
          ? SvgPicture.network(fixed, fit: BoxFit.cover,
              placeholderBuilder: (_) => Container(color: Colors.grey.shade300))
          : SvgPicture.asset(fixed, fit: BoxFit.cover,
              placeholderBuilder: (_) => Container(color: Colors.grey.shade300));
    }

    // 레티나 디스플레이 최적화: 실제 카드 크기 계산
    // 각 카드 크기: 165 × 330px (childAspectRatio: 0.50 기준)
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final memWidth = (165 * dpr).round();
    final memHeight = (330 * dpr).round();

    return fixed.startsWith('http')
        ? CachedNetworkImage(
            imageUrl: fixed,
            fit: BoxFit.cover,
            memCacheWidth: memWidth,
            memCacheHeight: memHeight,
            filterQuality: FilterQuality.medium,
            placeholder: (_, __) => Container(color: Colors.grey.shade300),
            errorWidget: (_, __, ___) => _error(),
          )
        : Image.asset(fixed, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _error());
  }


  Widget _error() => Container(
        color: Colors.grey.shade300,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported, size: 40),
      );

  @override
  Widget build(BuildContext context) {
    final hasTitle = ad.title.trim().isNotEmpty;
    final hasSummary = ad.summary != null && ad.summary!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _onTap(context), // ← 탭 동작
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildImage(ad.imageUrl, context),
            // 하단 텍스트 패널 - 제목이나 요약이 있을 때만 표시
            if (hasTitle || hasSummary)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: ad.fontBgColor.withValues(alpha: ad.fontBgOpacity),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasTitle)
                        Text(
                          ad.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ad.titleColor,
                            fontSize: ad.titleFontSize,     // DB 폰트 사이즈
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            shadows: ad.shadow ? _kTextShadows(Colors.black) : null,
                          ),
                        ),
                      if (hasTitle && hasSummary) const SizedBox(height: 4),
                      if (hasSummary)
                        Text(
                          ad.summary!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ad.summaryColor,
                            fontSize: ad.summaryFontSize, // DB 폰트 사이즈
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                            shadows: ad.shadow ? _kTextShadows(Colors.black) : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}