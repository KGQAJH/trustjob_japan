import 'dart:convert';
import 'dart:math';
import 'components/bottom_nv.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ← SVG 로더
import 'popup/popup_info_mini_corp.dart';
import 'function/searching_radar_loader.dart';

class NearbyCorpsScreen extends StatefulWidget {
  final String currentUserType; // ✅ 추가

  const NearbyCorpsScreen({
    super.key,
    required this.currentUserType, // ✅ 필수 전달
  });

  @override
  State<NearbyCorpsScreen> createState() => _NearbyCorpsScreenState();
}

class _NearbyCorpsScreenState extends State<NearbyCorpsScreen> {
  static const double _searchRadiusKm = 10.0;
  static const int _markerCount = 5;
  static const double _circleRadiusPx = 120;
  String? _currentAddress;

  final Random _rng = Random();
  bool _loading = true;
  LatLng? _userLatLng;
  List<Map<String, dynamic>> _pickedCorps = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _loading = true);

    _userLatLng = await _getCurrentPosition(); // ← 디바이스 위치 사용

    if (_userLatLng != null) {
      _currentAddress = await _getAddressFromLatLng(_userLatLng!); // 주소 추가

      _pickedCorps = await _fetchNearbyCorps();
    }

    setState(() => _loading = false);
  }

  Future<LatLng?> _getCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('❌ 위치 서비스 비활성화됨');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('❌ 위치 권한 거부됨');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('❌ 위치 권한 영구 거부됨');
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('❌ 현재 위치 가져오기 실패: $e');
      return null;
    }
  }

// ───────── 현재 위치 얻기 헬퍼 ─────────
  Future<LatLng?> _getCurrentLatLng() async {
    // ① 서비스 켜져 있는지 확인
    if (!await Geolocator.isLocationServiceEnabled()) {
      // 위치 서비스 꺼져 있음 → 설정 화면으로 유도
      await Geolocator.openLocationSettings();
      return null;
    }

    // ② 권한 체크 및 요청
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return null;
    }
    if (perm == LocationPermission.deniedForever) return null;

    // ③ 좌표 획득
    final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    return LatLng(p.latitude, p.longitude);
  }

  // ───────── 기존 메서드 수정 ─────────
  Future<void> _loadUserAndCorps() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    debugPrint('🔑 userId = $userId');

    // (userId 가 다른 곳에 필요하면 그대로 사용)

    // ★ 주소 대신, 실시간 GPS 좌표 사용 ★
    final latlng = await _getCurrentLatLng();
    debugPrint('📍 현재 좌표 = $latlng');

    if (latlng != null && mounted) {
      setState(() => _userLatLng = latlng);
      await _fetchNearbyCorps(); // ← 기존 로직 그대로
    }
  }

  Future<LatLng?> _addressToLatLng(String address) async {
    try {
      final res = await http.get(
        Uri.parse(
            'https://naveropenapi.apigw.ntruss.com/map-geocode/v2/geocode?query=${Uri.encodeComponent(address)}'),
        headers: {
          'X-NCP-APIGW-API-KEY-ID': 'uuywra4cwo',
          'X-NCP-APIGW-API-KEY': 'Y8NzvHYvrKfzUnZse3Moj5pVlkxeyvHrH0j49ayz',
        },
      );
      debugPrint('📦 지오코딩 요청: $address');

      debugPrint('📦 geocode raw = ${res.body}');

      final json = jsonDecode(res.body);
      final items = json['addresses'];
      if (items == null || items.isEmpty) return null;

      final lat = double.tryParse(items[0]['y'] ?? '');
      final lng = double.tryParse(items[0]['x'] ?? '');
      if (lat == null || lng == null) return null;

      return LatLng(lat, lng);
    } catch (e) {
      debugPrint('❗ 지오코딩 예외: $e');
      return null;
    }
  }

  Future<String?> _getAddressFromLatLng(LatLng latLng) async {
    try {
      final url = Uri.parse(
        'https://naveropenapi.apigw.ntruss.com/map-reversegeocode/v2/gc?coords=${latLng.longitude},${latLng.latitude}&orders=addr&output=json',
      );

      final response = await http.get(url, headers: {
        'X-NCP-APIGW-API-KEY-ID': 'uuywra4cwo',
        'X-NCP-APIGW-API-KEY': 'Y8NzvHYvrKfzUnZse3Moj5pVlkxeyvHrH0j49ayz',
      });

      final json = jsonDecode(response.body);
      final results = json['results'];
      if (results != null && results.isNotEmpty) {
        return results[0]['region']['area1']['name'] +
            ' ' +
            results[0]['region']['area2']['name'];
      }

      return null;
    } catch (e) {
      debugPrint('❌ reverse geocoding 오류: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchNearbyCorps() async {
    final res = await http.get(Uri.parse('http://43.203.226.194:3000/allcorp'));
    if (res.statusCode != 200) return [];

    final List data = json.decode(res.body)['data'] ?? [];
    final result = <Map<String, dynamic>>[];
    final addedCorpIds = <int>{};

    for (final corp in data) {
      final addr = corp['corpAdrees'];
      final corpId = corp['corpId'] ?? -1;
      debugPrint('📦 corpId = $corpId, addr = $addr');
      if (corpId == null) {
        debugPrint('❗ corpId 없음: ${corp['corpName']}');
        continue;
      }

      if (addr == null || corpId == null || addedCorpIds.contains(corpId))
        continue;

      final corpLatLng = await _addressToLatLng(addr);
      if (corpLatLng == null) continue;

      final dist = Geolocator.distanceBetween(
        _userLatLng!.latitude,
        _userLatLng!.longitude,
        corpLatLng.latitude,
        corpLatLng.longitude,
      );

      // 🔍 10km 이내
      if (dist <= 10 * 1000) {
        addedCorpIds.add(corpId);
        result.add({...corp, 'latLng': corpLatLng});
      }
    }

    debugPrint('✅ 반경 10km 기업 수: ${result.length}');

    // 🎯 중복 없이 랜덤하게 최대 5개 선택
    result.shuffle();
    final picked = result.take(5).toList();

    return picked;
  }

  List<Widget> _buildMarkers(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rand = Random(); // ← 난수 생성기
    final angleStep = 2 * pi / _pickedCorps.length;

    return List.generate(_pickedCorps.length, (i) {
      final angle = -pi / 2 + i * angleStep;
      // ▸ _circleRadiusPx(기본 반경) 에서 ±40px 범위로 무작위 분산
      final radiusJitter =
          (_circleRadiusPx - 10) + rand.nextDouble() * 80; /* [r-40 , r+40] */

      final offset = Offset(
        center.dx + radiusJitter * cos(angle),
        center.dy + radiusJitter * sin(angle),
      );

      final corp = _pickedCorps[i];
      final corpId = corp['corpId'];

      return Positioned(
        left: offset.dx - 24,
        top: offset.dy - 24,
        child: GestureDetector(
          onTap: () {
            final corp = _pickedCorps[i];
            showDialog(
              context: context,
              builder: (_) => PopupInfoMiniCorp(corp: corp),
            );
          },
          child: Column(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundImage: NetworkImage(
                  corp['corp_images']?.isNotEmpty == true
                      ? corp['corp_images'][0]
                      : 'https://via.placeholder.com/60',
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 80,
                child: Text(
                  corp['corpName'] ?? '(이름없음)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '니어',
        currentUserType: widget.currentUserType, // ✅ 전달
      ),
      backgroundColor: const Color(0xFFF4F6FA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (_loading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SearchingRadarLoader(
                    color: Colors.black,
                  ),
                  SizedBox(height: 50),
                  Text(
                    '주변 회사를 불러오는 중...',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          if (_userLatLng == null) {
            return const Center(child: Text('위치 정보를 가져올 수 없습니다.'));
          }
          debugPrint('📡 build(): _userLatLng = $_userLatLng');

          return Stack(
            children: [
              Positioned(
                top: 100,
                left: 16,
                right: 16,
                child: Text(
                  _currentAddress ?? '현재 위치를 불러오는 중...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              Center(
                child: SvgPicture.asset(
                  'assets/icon_img/map_button.svg', // ⬅︎ 새 SVG 경로
                  width: 100,
                  height: 100,
                ),
              ),
              ..._buildMarkers(
                  Size(constraints.maxWidth, constraints.maxHeight)),
            ],
          );
        },
      ),
    );
  }
}

class LatLng {
  final double latitude;
  final double longitude;
  LatLng(this.latitude, this.longitude);
}
