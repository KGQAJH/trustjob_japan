// lib/components/ads_company.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdComponent extends StatefulWidget {
  final String corpId; // 미래 확장용
  const AdComponent({Key? key, required this.corpId}) : super(key: key);

  @override
  State<AdComponent> createState() => _AdComponentState();
}

class _AdComponentState extends State<AdComponent> {
  List<Map<String, dynamic>> ads = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchAds(); // 첫 로딩
  }

  Future<void> _fetchAds() async {
    try {
      // ad_type=A (A광고) 만 요청, 404 → 광고 없음으로 처리
      final url =
          Uri.parse('http://43.203.226.194:3000/api/ads/active?ad_type=A');
      final res = await http.get(url, headers: {'Accept': 'application/json'});

      if (res.statusCode == 404) {
        debugPrint('ℹ️ 활성 A광고 없음');
        ads = [];
        return;
      }
      if (res.statusCode != 200) {
        debugPrint('❌ ads/active HTTP ${res.statusCode}');
        return;
      }

      final jsonRes = jsonDecode(res.body);
      if (jsonRes is! Map || jsonRes['success'] != true) {
        debugPrint('❌ ads/active JSON 구조 이상');
        return;
      }

      ads = List<Map<String, dynamic>>.from(jsonRes['data'] ?? []);
      debugPrint('▶ ads length = ${ads.length}');
    } catch (e) {
      debugPrint('❌ 광고 로드 실패: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 단일 광고 카드
  Widget _buildAdCard(Map<String, dynamic> ad) {
    String? imgUrl =
        ad['corp_images'].isNotEmpty ? ad['corp_images'][0] as String : null;

    // placeholder URL 제거
    if (imgUrl == null || imgUrl.contains('via.placeholder')) imgUrl = null;

    return Card(
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: 220,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: imgUrl != null
                  ? Image.network(
                      imgUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Image.asset('assets/images/no_image.png'),
                    )
                  : Image.asset('assets/images/no_image.png',
                      fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ad['corpName'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (ad['category'] != null)
                    Text('회사 정보: ${ad['category']}',
                        style: const TextStyle(fontSize: 12)),
                  if (ad['corpJobs'] != null)
                    Text('구인 직무: ${ad['corpJobs']}',
                        style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || ads.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 170,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ads.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final ad = ads[i];
          final imgUrl = (ad['corp_images'] as List?)?.isNotEmpty == true
              ? ad['corp_images'][0] as String
              : null;

          return Card(
            child: Column(
              children: [
                Expanded(
                  child: imgUrl != null
                      ? Image.network(imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Image.asset('assets/images/no_image.png'))
                      : Image.asset('assets/images/no_image.png'),
                ),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ad['corpName'] ?? ''),
                      if (ad['category'] != null)
                        Text('카테고리: ${ad['category']}'),
                      if (ad['corpJobs'] != null)
                        Text('구인 직무: ${ad['corpJobs']}'),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
