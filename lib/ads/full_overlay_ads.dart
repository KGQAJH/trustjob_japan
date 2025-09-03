import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';


typedef VoidCb = void Function();

/// ─────────────────────────────────────────────────────────────────
/// 1) Loader: DB에서 광고를 가져오고 시간 조건/스켈레톤/닫기까지 담당
/// ─────────────────────────────────────────────────────────────────

// ⬇️ 파일 내 아무 곳(OverlayFullAds 클래스 위쪽 등)에 추가
class _NetImageWithSingleSpinner extends StatefulWidget {
  final String url;
  final String assetFallback;
  const _NetImageWithSingleSpinner({
    super.key,
    required this.url,
    required this.assetFallback,
  });

  @override
  State<_NetImageWithSingleSpinner> createState() =>
      _NetImageWithSingleSpinnerState();
}

class _NetImageWithSingleSpinnerState extends State<_NetImageWithSingleSpinner> {
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          widget.url,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            final isLoading = progress != null;
            if (_loading != isLoading) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _loading = isLoading);
              });
            }
            // child 자체는 그대로 그리고, 스피너는 Stack 위에서 별도로 관리
            return child;
          },
          errorBuilder: (context, error, stack) {
            // 실패 시 스피너 끄고 에셋으로 대체
            if (_loading) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _loading = false);
              });
            }
            return Image.asset(widget.assetFallback, fit: BoxFit.cover);
          },
        ),
        if (_loading)
          const Center(
            child: CircularProgressIndicator(),
          ),
      ],
    );
  }
}



class OverlayFullAdsLoader extends StatefulWidget {
  final String endpoint; // ex) http://15.165.253.125:3000/overlay-ad
  final String assetFallback; // 네트워크 실패 시 에셋 이미지

  const OverlayFullAdsLoader({
    super.key,
    required this.endpoint,
    this.assetFallback = 'assets/ads/over_ads.png',
  });

  @override
  State<OverlayFullAdsLoader> createState() => _OverlayFullAdsLoaderState();
}

class _OverlayFullAdsLoaderState extends State<OverlayFullAdsLoader> {
  Map<String, dynamic>? _adJson; // 서버에서 받은 ad object
  bool _enabled = false;
  bool _loading = true;
  

  @override
  void initState() {
    super.initState();
    // 광고 중 플래그 ON
    SharedPreferences.getInstance().then(
      (p) => p.setBool('event_popup_active', true),
    );

    // ✅ 실제로 광고 JSON을 가져오도록 호출
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetch();
    });
  }

  @override
  void dispose() {
    // 혹시 닫기 경로에서 플래그가 못 내려갔을 때를 대비
    SharedPreferences.getInstance().then(
      (p) => p.setBool('event_popup_active', false),
    );
    super.dispose();
  }

  

  Future<void> _fetch() async {
    setState(() => _loading = true);

    // “오늘 하루 안보기” 체크: 숨김 중이면 바로 닫기
    final shouldShow = await OverlayFullAds.shouldShow();
    if (!shouldShow) {
      _close();
      return;
    }

    try {
      // ✨ HTTPS 강제 금지: 서버 TLS 이슈가 있으면 요청이 실패해서 바로 닫힙니다.
      final res = await http
          .get(Uri.parse(widget.endpoint))
          .timeout(const Duration(seconds: 6));

      if (res.statusCode != 200) {
        _close(); // 실패시 닫기
        return;
      }

      final map = jsonDecode(res.body);
      if (map is! Map<String, dynamic>) {
        _close();
        return;
      }

      final enabled = (map['enabled'] as bool?) ?? false;
      final ad = (map['ad'] as Map?)?.cast<String, dynamic>();
      if (!enabled || ad == null) { _close(); return; }

      // ✨ 상대경로 → 절대경로 보정
      final rawImg = ad['image_url'] as String?;
      final fixedImg = _toAbsoluteUrl(widget.endpoint, rawImg);
      String? _pickSummary(Map<String, dynamic> j) {
      String? getStr(dynamic v) {
        if (v == null) return null;
        final s = '$v'.trim();
        if (s.isEmpty || s.toLowerCase() == 'null') return null;
        return s;
      }
      return getStr(j['summary']) ??
            getStr(j['desc']) ??
            getStr(j['description']) ??
            getStr(j['content']) ??
            getStr(j['sub_title']) ??
            getStr(j['subTitle']);
    }

    final mergedSummary =
        _pickSummary(ad) ?? _pickSummary(map); // ad에 없으면 top-level에서 찾아옴

    final fixedAd = {
      ...ad,
      'image_url': fixedImg,
      if (mergedSummary != null) 'summary': mergedSummary, // ⬅️ 중요
    };

      // ✅ 로컬 시간 기준으로 start_at ~ end_at 포함 여부 확인
      final now = DateTime.now();
      final start = _parseLocal(ad['start_at']);
      final end = _parseLocal(ad['end_at']);

      if (start == null || end == null) {
        _close(); // 시간 데이터가 없으면 노출 X
        return;
      }

      final inRange =
          (now.isAfter(start) || now.isAtSameMomentAs(start)) &&
          (now.isBefore(end) || now.isAtSameMomentAs(end));

      if (!inRange) {
        // 1) now < start → 아직 노출 시간 전
        // 2) now > end   → 종료 이후
        _close();
        return;
      }

      setState(() {
        _enabled = true;
        _adJson = fixedAd;
        _loading = false;
      });
    } catch (_) {
      _close();
    }
  }

  DateTime? _parseLocal(dynamic v) {
    if (v == null) return null;
    var s = '$v'.trim();
    if (s.isEmpty) return null;

    // 공백 포맷이면 ISO 형태로 정규화
    if (!s.contains('T') && s.contains(' ')) {
      s = s.replaceFirst(' ', 'T');
    }

    try {
      final dt = DateTime.parse(s); // ISO8601(+09:00/Z) 또는 로컬 문자열
      return dt.isUtc ? dt.toLocal() : dt; // UTC면 로컬로 보정
    } catch (_) {
      return null;
    }
  }


  Future<void> _close() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', false); // ✅ 광고 종료

    if (mounted) {
      Navigator.of(context).pop();
    }
  }


  // 스켈레톤 UI
  Widget _skeleton() {
    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black.withOpacity(0.6)),
          // 상단 이미지 영역 자리
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.4)),
          ),
          // 하단 텍스트 패널 자리
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              margin: EdgeInsets.all(16.w),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _skeletonBox(width: 220.w, height: 20.h),
                  SizedBox(height: 8.h),
                  _skeletonBox(width: 280.w, height: 14.h),
                  SizedBox(height: 6.h),
                  _skeletonBox(width: 180.w, height: 14.h),
                ],
              ),
            ),
          ),
          // 좌상단 "오늘 하루 안보기" 자리(비활성)
          Positioned(
            left: 16.w,
            top: 31.h,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 20.w,
                    height: 20.w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white38,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(width: 88.w, height: 14.h, color: Colors.white24),
                ],
              ),
            ),
          ),
          // 우상단 X 버튼(스켈레톤에서도 닫기 가능)
          Positioned(
            right: 12.w,
            top: 31.h,
            child: InkWell(
              onTap: _close,
              customBorder: const CircleBorder(),
              child: Container(
                width: 36.w,
                height: 36.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black54,
                ),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skeletonBox({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(6.r),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _skeleton();
    if (!_enabled || _adJson == null) return const SizedBox.shrink();

    // 실제 광고 표시
    return OverlayFullAds.fromJson(
      json: _adJson!,
      onClose: _close,
      assetFallback: widget.assetFallback,
    );
  }
}

/// ─────────────────────────────────────────────────────────────────
/// 2) View: 실제 렌더링 위젯 (이미지/텍스트/오늘 하루 안보기)
/// ─────────────────────────────────────────────────────────────────
class OverlayFullAds extends StatelessWidget {
  final VoidCb onClose;

  // 이미지
  final String? imageUrl;                 // 서버 이미지 URL (없으면 네트워크 미사용)
  final String assetFallback;             // 실패 시 사용할 에셋 경로

  // 텍스트 + 스타일(DB 값 반영)
  final String title;
  final String? summary;                  // 요약(없으면 미표시)
  final Color titleColor;
  final double titleFontSize;
  final Color summaryColor;
  final double summaryFontSize;
  final Color fontBgColor;                // 텍스트 영역 배경색
  final double fontBgOpacity;             // 배경 투명도(0~1)
  final bool textShadow;

  const OverlayFullAds({
    super.key,
    required this.onClose,
    // image
    this.imageUrl,
    this.assetFallback = 'assets/ads/over_ads.png',
    // text & style
    required this.title,
    this.summary,
    required this.titleColor,
    required this.titleFontSize,
    required this.summaryColor,
    required this.summaryFontSize,
    required this.fontBgColor,
    required this.fontBgOpacity,
    this.textShadow = false, // 기본 OFF
  });

  // API JSON → 위젯 생성 도우미
  factory OverlayFullAds.fromJson({
    required Map<String, dynamic> json,
    required VoidCb onClose,
    String assetFallback = 'assets/ads/over_ads.png',
  }) {
    Color parseHex(String? hex, {Color fallback = Colors.white}) {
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

    double toDouble(dynamic x, double dft) {
      if (x == null) return dft;
      if (x is num) return x.toDouble();
      return double.tryParse('$x') ?? dft;
    }

     bool toBool(dynamic v, {bool dft = false}) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        final s = v.trim().toLowerCase();
        return s == '1' || s == 'true' || s == 'y' || s == 'yes';
      }
      return dft;
    }


    // ✅ 요약 텍스트를 여러 후보 키에서 안전하게 추출
    String? pickSummary(Map<String, dynamic> j) {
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

    final String? summaryValue = pickSummary(json);

    return OverlayFullAds(
      onClose: onClose,
      imageUrl: (json['image_url'] ?? json['imageUrl']) as String?,
      assetFallback: assetFallback,
      title: (json['title'] ?? '') as String,
      summary: summaryValue, // ✅ 여기로 들어감
      titleColor: parseHex(json['title_color'] as String?, fallback: Colors.white),
      titleFontSize: toDouble(json['title_font_size'], 18),
      summaryColor: parseHex(json['summary_color'] as String?, fallback: Colors.white),
      summaryFontSize: toDouble(json['summary_font_size'], 14),
      fontBgColor: parseHex(json['font_bg_color'] as String?, fallback: Colors.black),
      fontBgOpacity: (toDouble(json['font_bg_opacity'], 0.2).clamp(0.0, 1.0) as double),
      textShadow: toBool(json['shadow'], dft: false),
    );
  }

  static List<Shadow> _kTextShadows(Color base) => [
    Shadow(offset: const Offset(0, 1.5), blurRadius: 6, color: base.withOpacity(0.55)),
    Shadow(offset: const Offset(0, 0),   blurRadius: 1, color: base.withOpacity(0.25)),
  ];

  static const _prefKeyHiddenUntil = 'overlay_ads_hidden_until';

  /// “오늘 하루 안보기” → 당일 23:59:59까지 숨김
  static Future<void> hideForToday() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    await prefs.setInt(_prefKeyHiddenUntil, endOfDay.millisecondsSinceEpoch);
  }

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_prefKeyHiddenUntil);
    if (until == null) return true;
    final now = DateTime.now().millisecondsSinceEpoch;
    return now >= until;
  }

  // ⬇️ OverlayFullAds._buildImage()만 교체
  Widget _buildImage(BuildContext context) {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) {
      return Image.asset(assetFallback, fit: BoxFit.cover);
    }

    // 화면에 실제로 그릴 크기 계산 (여기선 가득 채우는 풀스크린 이미지)
    final size = MediaQuery.of(context).size;
    final dpr  = MediaQuery.of(context).devicePixelRatio;
    final memW = (size.width  * dpr).round();
    final memH = (size.height * dpr).round();

    return CachedNetworkImage(
      imageUrl: url,
      width: size.width,
      height: size.height,
      fit: BoxFit.cover,                 // 꽉 채우되 넘치는 부분은 크롭
      memCacheWidth: memW,               // ← 디코딩 해상도 제한(중요)
      memCacheHeight: memH,              // ← 높이도 제한하면 더 안정적
      filterQuality: FilterQuality.low,  // GPU 비용 절약
      placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
      errorWidget: (_, __, ___) => Image.asset(assetFallback, fit: BoxFit.cover),
    );
  }



  Widget _buildTextPanel() {
    final hasSummary = (summary != null && summary!.trim().isNotEmpty);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.all(16.w),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: fontBgColor.withOpacity(fontBgOpacity),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: titleColor,
                fontSize: titleFontSize.sp,
                fontWeight: FontWeight.w800,
                height: 1.2,
                shadows: textShadow ? _kTextShadows(Colors.black) : null,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (hasSummary) SizedBox(height: 6.h),
            if (hasSummary)
              Text(
                summary!,
                style: TextStyle(
                  color: summaryColor,
                  fontSize: summaryFontSize.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                  shadows: textShadow ? _kTextShadows(Colors.black) : null,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1) 뒷배경 딤
          Container(color: Colors.black.withOpacity(0.6)),

          // 2) 메인 이미지
          Positioned.fill(child: _buildImage(context)),

          // 3) 텍스트 패널(하단)
          Positioned.fill(child: _buildTextPanel()),

          // 4) 좌상단 “오늘 하루 안보기”
          Positioned(
            left: 16.w,
            top: 31.h,
            child: InkWell(
              borderRadius: BorderRadius.circular(8.r),
              onTap: () async {
                await hideForToday();
                onClose();
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2), // 20% 검은 배경
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20.w,
                      height: 20.w,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Icon(Icons.check, size: 16.w, color: Colors.black),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '오늘 하루 안보기',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 5) 우상단 X 닫기
          Positioned(
            right: 12.w,
            top: 31.h,
            child: InkWell(
              onTap: onClose,
              customBorder: const CircleBorder(),
              child: Container(
                width: 36.w,
                height: 36.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black54,
                ),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// endpoint에서 scheme/host/port를 뽑아 상대경로를 절대경로로 바꿔줍니다.
String _toAbsoluteUrl(String baseEndpoint, String? maybePath) {
  if (maybePath == null || maybePath.isEmpty) return '';
  if (maybePath.startsWith('http://') || maybePath.startsWith('https://')) {
    return maybePath;
  }
  final base = Uri.parse(baseEndpoint);
  final path = maybePath.startsWith('/') ? maybePath : '/$maybePath';
  final hostPort = base.hasPort ? '${base.host}:${base.port}' : base.host;
  return '${base.scheme}://$hostPort$path';
}
