import 'dart:convert';
import 'dart:math';
import 'components/bottom_nv.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'popup/popup_info_mini_user.dart';
import 'package:flutter_svg/flutter_svg.dart'; // ← SVG 로더
import 'function/searching_radar_loader.dart';
import 'dart:async';

class NearbyUserScreen extends StatefulWidget {
  final String currentUserType; // ✅ 추가

  const NearbyUserScreen({
    super.key,
    required this.currentUserType, // ✅ 필수 전달
  });

  @override
  State<NearbyUserScreen> createState() => _NearbyUsersScreenState();
}

class _NearbyUsersScreenState extends State<NearbyUserScreen> {
  static const double _searchRadiusKm = 10.0;
  static const int _markerCount = 5;
  static const double _circleRadiusPx = 120;
  String? _currentAddress;

  final Random _rng = Random();
  bool _loading = true;
  LatLng? _corpLatLng;
  List<Map<String, dynamic>> _pickedUsers = [];
  int _visibleMarkerCount = 0;
  Timer? _markerTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _loading = true);
    _visibleMarkerCount = 0; // 💡 초기화 꼭 필요!

    _corpLatLng = await _getCurrentPosition(); // ← 디바이스 위치 사용

    if (_corpLatLng != null) {
      _currentAddress = await _getAddressFromLatLng(_corpLatLng!); // 주소 추가

      _pickedUsers = await _fetchNearbyUsers();
    }

    setState(() => _loading = false);
    Future<void> _init() async {
      setState(() {
        _loading = true;
        _visibleMarkerCount = 0; // 💡 초기화 꼭 필요!
      });

      _corpLatLng = await _getCurrentPosition(); // ← 디바이스 위치 사용

      if (_corpLatLng != null) {
        _currentAddress = await _getAddressFromLatLng(_corpLatLng!); // 주소 추가
        _pickedUsers = await _fetchNearbyUsers();
      }

      setState(() => _loading = false);

      // ✅ _pickedCorps 세팅 후에 타이머 시작!
      if (_pickedUsers.isNotEmpty) {
        _markerTimer =
            Timer.periodic(const Duration(milliseconds: 300), (timer) {
          if (_visibleMarkerCount < _pickedUsers.length) {
            setState(() {
              _visibleMarkerCount++;
            });
          } else {
            _markerTimer?.cancel();
          }
        });
      }
    }

    // ✅ _pickedCorps 세팅 후에 타이머 시작!
    if (_pickedUsers.isNotEmpty) {
      _markerTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
        if (_visibleMarkerCount < _pickedUsers.length) {
          setState(() {
            _visibleMarkerCount++;
          });
        } else {
          _markerTimer?.cancel();
        }
      });
    }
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
    final corpId = prefs.getString('corpId');
    debugPrint('🔑 corpId = $corpId');

    // (corpId 가 다른 곳에 필요하면 그대로 사용)

    // ★ 주소 대신, 실시간 GPS 좌표 사용 ★
    final latlng = await _getCurrentLatLng();
    debugPrint('📍 현재 좌표 = $latlng');

    if (latlng != null && mounted) {
      setState(() => _corpLatLng = latlng);
      await _fetchNearbyUsers(); // ← 기존 로직 그대로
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

  Future<List<Map<String, dynamic>>> _fetchNearbyUsers() async {
    final res = await http.get(Uri.parse('http://15.165.253.125:3000/alluser'));
    if (res.statusCode != 200) return [];

    final List data = json.decode(res.body)['data'] ?? [];
    final result = <Map<String, dynamic>>[];
    final addedUserIds = <int>{};

    for (final user in data) {
      final addr = user['address'];
      final userId = user['id'] ?? -1;
      debugPrint('📦 userId = $userId, addr = $addr');
      if (userId == null) {
        debugPrint('❗ userId 없음: ${user['name']}');
        continue;
      }

      if (addr == null || userId == null || addedUserIds.contains(userId))
        continue;

      final userLatLng = await _addressToLatLng(addr);
      if (userLatLng == null) continue;

      final dist = Geolocator.distanceBetween(
        _corpLatLng!.latitude,
        _corpLatLng!.longitude,
        userLatLng.latitude,
        userLatLng.longitude,
      );

      // 🔍 10km 이내
      if (dist <= 10 * 1000) {
        addedUserIds.add(userId);
        result.add({...user, 'latLng': userLatLng, 'userId': userId});
      }
    }

    debugPrint('✅ 반경 10km 유저 수: ${result.length}');

    // 🎯 중복 없이 랜덤하게 최대 5개 선택
    result.shuffle();
    final picked = result.take(5).toList();

    return picked;
  }

  List<Widget> _buildMarkers(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final angleStep = 2 * pi / _pickedUsers.length;
    final radius = 180.0; // 🎯 반지름 고정값 (가장자리로 너무 밀리지 않도록 적당한 값)
    final verticalShift = 60.0; // 🎯 전체 마커를 위로 올릴 값

    return List.generate(_visibleMarkerCount, (i) {
      final angle = -pi / 2 + i * angleStep; // ⬅️ 12시 방향부터 시계방향으로 배치
      final offset = Offset(
        center.dx + radius * cos(angle),
        center.dy + radius * sin(angle) - verticalShift,
      );

      final user = _pickedUsers[i];
      final hasLogo = user['images'] != null &&
          user['images'] is List &&
          user['images'].isNotEmpty;

      return Positioned(
        left: offset.dx - 60, // 📍 마커 중앙 정렬 보정 (marker width의 절반)
        top: offset.dy - 12, // 📍 마커 중앙 정렬 보정 (marker height의 절반)
        child: GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => PopupInfoMiniUser(user: user),
            );
          },
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  // 🔲 핀 배경 이미지
                  Image.asset(
                    'assets/icon_img/pin.png',
                    width: 120,
                    height: 120,
                  ),
                  if (hasLogo)
                    Positioned(
                      top: 25,
                      child: ClipOval(
                        child: Image.network(
                          user['images'][0],
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(
                width: 80,
                child: Text(
                  user['name'] ?? '(이름없음)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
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
            // ✅ 배경 포함한 로딩 화면
            return Stack(
              children: [
                Positioned.fill(
                  child: SvgPicture.asset(
                    'assets/bg_pastel_map_soft.svg', // ← SVG 배경 경로
                    fit: BoxFit.cover,
                  ),
                ),
                const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SearchingRadarLoader(
                        color: Colors.black,
                      ),
                      SizedBox(height: 50),
                      Text(
                        '주변 유저를 불러오는 중...',
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          if (_corpLatLng == null) {
            return const Center(child: Text('위치 정보를 가져올 수 없습니다.'));
          }
          debugPrint('📡 build(): _userLatLng = $_corpLatLng');

          return Stack(
            children: [
              // ✅ 1. SVG 배경 이미지 추가
              Positioned.fill(
                child: SvgPicture.asset(
                  'assets/bg_pastel_map_soft.svg', // ← SVG 배경 경로
                  fit: BoxFit.cover,
                ),
              ),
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
                child: Image.asset(
                  'assets/icon_img/nearme.png', // ⬅︎ 새 SVG 경로
                  width: 150,
                  height: 150,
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
