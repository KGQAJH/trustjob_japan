// lib/ads/ad_slider_db.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

const String _kBase = 'https://api.itlab.io.kr';
const String _kEndpoint =
    '$_kBase/post-ads?type=big&target=big_ads&active=1&order=recent&limit=10';

class AdSliderDb extends StatefulWidget {
  const AdSliderDb({
    super.key,
    this.endpoint = _kEndpoint,
    this.height = 170,
    this.interval = const Duration(seconds: 5),
    this.horizontalPadding = 20,
  });

  final String endpoint;
  final double height;
  final Duration interval;
  final double horizontalPadding;

  @override
  State<AdSliderDb> createState() => _AdSliderDbState();
}

class _AdSliderDbState extends State<AdSliderDb> {
  final PageController _pageController = PageController();
  Timer? _timer;
  Timer? _refreshTimer;  // 주기적 새로고침용
  int _index = 0;

  bool _loading = true;
  List<_AdItem> _ads = const [];

  @override
  void initState() {
    super.initState();
    _fetch();
    // 5분마다 광고 목록 자동 새로고침
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) _fetch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _refreshTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final res = await http
          .get(Uri.parse(widget.endpoint))
          .timeout(const Duration(seconds: 6));

      if (res.statusCode != 200) {
        setState(() {
          _loading = false;
          _ads = const [];
        });
        return;
      }

      final body = jsonDecode(res.body);
      final List items =
          (body is Map && body['items'] is List) ? body['items'] : const [];

      final ads = items
          .where((e) => (e['ads_type'] ?? e['adsType']) == 'big')
          .map<_AdItem>((e) => _AdItem.fromJson(e as Map<String, dynamic>))
          .where((e) => e.imageUrl.isNotEmpty)
          .toList(growable: false);

      setState(() {
        _ads = ads;
        _loading = false;
        _index = 0;
      });

      _timer?.cancel();
      if (ads.length > 1) {
        _timer = Timer.periodic(widget.interval, (_) {
          if (!mounted || _ads.isEmpty) return;
          final next = (_index + 1) % _ads.length;
          _pageController.animateToPage(
            next,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
          setState(() => _index = next);
        });
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pageController.jumpToPage(0);
      });
    } catch (_) {
      setState(() {
        _loading = false;
        _ads = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height; // ScreenUtil 제거 - 모든 디바이스에서 고정 크기

    if (_loading) return _SliderSkeleton(height: h, padding: widget.horizontalPadding);
    if (_ads.isEmpty) return _EmptyBanner(height: h, padding: widget.horizontalPadding);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          height: h,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _index = i),
                itemCount: _ads.length,
                itemBuilder: (_, i) => _AdPage(
                  item: _ads[i],
                  height: h,
                  horizontalPadding: widget.horizontalPadding,
                ),
              ),
              Positioned(
                right: 8.w,
                bottom: 8.h,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    '${_index + 1} / ${_ads.length}',
                    style: TextStyle(color: Colors.white, fontSize: 14.sp),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 단일 페이지(이미지 + 하단 텍스트 패널 + 탭 액션)
class _AdPage extends StatelessWidget {
  const _AdPage({
    required this.item,
    required this.height,
    required this.horizontalPadding,
  });
  final _AdItem item;
  final double height;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    // 컨테이너 크기에 맞춰 이미지 표시
    final w = MediaQuery.of(context).size.width - (horizontalPadding * 2);
    final h = height; // 이미 고정 크기로 전달됨
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final memW = (w * dpr).round();
    final memH = (h * dpr).round();

    final isSvg = item.imageUrl.toLowerCase().endsWith('.svg');

    Widget image = isSvg
        ? SvgPicture.network(
            item.imageUrl,
            fit: BoxFit.cover,
            placeholderBuilder: (_) => _CardSkeleton(),
          )
        : CachedNetworkImage(
            imageUrl: item.imageUrl,
            fit: BoxFit.cover,
            memCacheWidth: memW,
            memCacheHeight: memH,
            filterQuality: FilterQuality.medium,
            placeholder: (_, __) => _CardSkeleton(),
            errorWidget: (_, __, ___) => _CardError(),
          );

    final hasTitle = item.title.trim().isNotEmpty;
    final hasSummary = item.summary != null && item.summary!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: SizedBox(
        height: h,
        child: Stack(
          children: [
            Positioned.fill(child: image),
            // 하단 텍스트 패널 - 제목이나 요약이 있을 때만 표시
            if (hasTitle || hasSummary)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.all(10.w),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: item.fontBgColor.withValues(alpha: item.fontBgOpacity),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasTitle)
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.titleColor,
                          fontSize: item.titleFontSize.sp,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          shadows: item.textShadow ? _kTextShadows(Colors.black) : null,
                        ),
                      ),
                    if (hasTitle && hasSummary) SizedBox(height: 4.h),
                    if (hasSummary)
                      Text(
                        item.summary!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.summaryColor,
                          fontSize: item.summaryFontSize.sp,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                          shadows: item.textShadow ? _kTextShadows(Colors.black) : null,
                        ),
                      ),
                  ],
                  ),
                ),
              ),
            // 탭 액션
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: () => _runAdAction(context, item)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// 서버 응답 모델 (색상/폰트/요약/배경까지 포함)
class _AdItem {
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

  final bool textShadow;
  final String? actType; // 'url' | 'route' | null
  final String? action;  // 링크 또는 라우트

  _AdItem({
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
    this.actType,
    this.action,
    required this.textShadow,
  });

  static bool _toBool(dynamic v, {bool dft = false}) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == '1' || s == 'true' || s == 'y' || s == 'yes';
    }
    return dft;
  }

  static Color _parseHex(String? hex, {Color fallback = Colors.white}) {
    if (hex == null || hex.isEmpty) return fallback;
    var v = hex.trim();
    if (!v.startsWith('#')) v = '#$v';
    if (v.length == 4) {
      final r = v[1], g = v[2], b = v[3];
      v = '#$r$r$g$g$b$b';
    }
    try {
      return Color(int.parse(v.substring(1), radix: 16) + 0xFF000000);
    } catch (_) {
      return fallback;
    }
  }

  static double _toDouble(dynamic x, double dft) {
    if (x == null) return dft;
    if (x is num) return x.toDouble();
    return double.tryParse('$x') ?? dft;
  }

  static String? _pickSummary(Map<String, dynamic> j) {
    String? norm(dynamic v) {
      if (v == null) return null;
      final s = '$v'.trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return null;
      return s;
    }
    return norm(j['summary']) ??
        norm(j['desc']) ??
        norm(j['description']) ??
        norm(j['content']) ??
        norm(j['sub_title']) ??
        norm(j['subTitle']);
  }

  factory _AdItem.fromJson(Map<String, dynamic> j) {
    return _AdItem(
      id: (j['id'] ?? 0) as int,
      imageUrl: (j['image_url'] ?? j['imageUrl'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      summary: _pickSummary(j),

      titleColor: _parseHex(j['title_color'] as String?, fallback: Colors.white),
      titleFontSize: _toDouble(j['title_font_size'], 18),

      summaryColor: _parseHex(j['summary_color'] as String?, fallback: Colors.white),
      summaryFontSize: _toDouble(j['summary_font_size'], 14),

      fontBgColor: _parseHex(j['font_bg_color'] as String?, fallback: Colors.black),
      fontBgOpacity: _toDouble(j['font_bg_opacity'], 0.2).clamp(0.0, 1.0).toDouble(),
      textShadow: _toBool(j['shadow'], dft: false),

      actType: (j['act_type'] ?? j['actType'])?.toString(),
      action: (j['action'])?.toString(),
    );
  }
}

// 공통 그림자 프리셋
List<Shadow> _kTextShadows(Color base) => [
  Shadow(offset: const Offset(0, 1.5), blurRadius: 6, color: base.withValues(alpha: 0.55)),
  Shadow(offset: const Offset(0, 0),   blurRadius: 1, color: base.withValues(alpha: 0.25)),
];

/// act_type/action 실행기
Future<void> _runAdAction(BuildContext context, _AdItem item) async {
  final t = item.actType?.toLowerCase();
  final a = item.action?.trim();
  if (t == null || a == null || a.isEmpty) return;

  switch (t) {
    case 'url':
      final uri = Uri.tryParse(a);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      break;
    case 'route':
      Navigator.of(context).pushNamed(a);
      break;
    default:
      break;
  }
}

/// UI 보조들
class _SliderSkeleton extends StatelessWidget {
  const _SliderSkeleton({required this.height, required this.padding});
  final double height;
  final double padding;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          height: height,
          color: Colors.grey.shade300,
          alignment: Alignment.center,
          child: _CardSkeleton(),
        ),
      ),
    );
  }
}

class _EmptyBanner extends StatelessWidget {
  const _EmptyBanner({required this.height, required this.padding});
  final double height;
  final double padding;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          height: height,
          color: Colors.grey.shade300,
          alignment: Alignment.center,
          child: Text('광고가 없습니다', style: TextStyle(fontSize: 14.sp)),
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(color: Colors.grey.shade300);
}

class _CardError extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.grey.shade300,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported, size: 40),
      );
}

// ====== 호환용: 기존 AdSlider 이름 유지 ======
class AdSlider extends AdSliderDb {
  const AdSlider({
    super.key,
    super.height = 130,
    super.interval = const Duration(seconds: 5),
    super.endpoint = _kEndpoint,
  });
}
