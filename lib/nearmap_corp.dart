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
import 'package:flutter_naver_map/flutter_naver_map.dart';

const String kApiBase = 'http://15.165.253.125:3000'; // ← 서버 주소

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
  NaverMapController? _mapController;

  void _onMapReady(NaverMapController controller) async {
    _mapController = controller;
    if (_pickedUsers.isNotEmpty) {
      await _syncMapMarkers();
      await _fitToAllMarkers();
      return;
    }
    if (_corpLatLng != null) {
      await _mapController!.updateCamera(
        NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(_corpLatLng!.latitude, _corpLatLng!.longitude),
          zoom: 14,
        ),
      );
    }
  }

  final Map<String, NMarker> _markers = {}; // 지도 마커 캐시
  final Map<String, Map<String, dynamic>> _markerPayloadById = {};

  // 서버에서 내려오는 회사 데이터 예시 형태
  // [{corpId: 1, name: "권상주의 백…", lat: 37.4979, lng: 127.0276, ...}, ...]
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _visibleMarkerCount = 0; // 💡 초기화
    });

    try {
      // 1) 현재 위치
      _corpLatLng = await _getCurrentPosition();
      if (_corpLatLng == null) {
        if (mounted) setState(() => _loading = false);
        return; // 위치 권한 거부/실패
      }

      // 2) 주소/주변 업체 불러오기 (현재 위치 기반)
      final addr = await _getAddressFromLatLng(_corpLatLng!);
      final users = await _fetchNearbyUsers();

      // 3) 상태 반영
      if (mounted) {
        setState(() {
          _currentAddress = addr;
          _pickedUsers = users;
          _users = users; // 🔗 지도 마커 로직과 데이터 소스 통일
          _visibleMarkerCount = users.length;
        });
      }

      // 4) 지도에 마커 반영 + 카메라 맞춤
      //    (NaverMapController가 준비된 뒤에도 다시 호출됨)
      await _syncMapMarkers(); // _pickedCorps → NMarker
      await _fitToAllMarkers(); // 모든 마커가 보이도록 카메라
    } catch (e, st) {
      debugPrint('[_init] error: $e\n$st');
      if (mounted) {
        // 에러 메시지 노출이 필요하면 상태에 저장하세요.
        // _errorMessage = '위치 초기화에 실패했습니다.';
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    setState(() => _loading = false);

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

  Future<void> _syncMapMarkers() async {
    if (_mapController == null) return;
    final controller = _mapController!;

    // 1) 기존 마커 중 살아남는 것 추려내기
    final aliveIds = <String>{};

    for (final c in _pickedUsers) {
      final id = 'user_${c['userId']}';
      aliveIds.add(id);

      // 📍 서버 결과: {..., 'latLng': LatLng(latitude, longitude)}
      final LatLng ll = c['latLng'] as LatLng;
      final pos = NLatLng(ll.latitude, ll.longitude);

      // 이미 있는 마커면 위치/캡션만 갱신
      if (_markers.containsKey(id)) {
        final m = _markers[id]!;
        m.setPosition(pos); // ✅ position은 setter가 아니라 setPosition() 사용
        m.setCaption(
            NOverlayCaption(text: c['name']?.toString() ?? '', textSize: 11));
        // ✅ 탭 리스너(재설정 안전)
        m.setOnTapListener((_) {
          _onMarkerTappedShowCorp(id);
          return true;
        });
        // ✅ payload 최신화
        _markerPayloadById[id] = Map<String, dynamic>.from(c);
        continue;
      }

      // 새 마커 생성
      final marker = NMarker(id: id, position: pos);
      marker.setCaption(
          NOverlayCaption(text: c['name']?.toString() ?? '', textSize: 11));
      // 커스텀 아이콘 사용 시:
      // marker.setIcon(NOverlayImage.fromAssetImage('assets/pin_black.png'));
      // ✅ 마커 탭 → 기업 팝업 노출
      marker.setOnTapListener((_) {
        _onMarkerTappedShowCorp(id);
        return true;
      });

      await controller.addOverlay(marker);
      _markers[id] = marker;
      // ✅ payload 매핑 저장
      _markerPayloadById[id] = Map<String, dynamic>.from(c);
    }

    // 2) 데이터에 없는 마커 정리
    final removeIds =
        _markers.keys.where((k) => !aliveIds.contains(k)).toList();
    for (final id in removeIds) {
      // ✅ Flutter 플러그인에서는 컨트롤러로 제거
      // 플러그인 버전에 따라 아래 둘 중 하나가 존재합니다.
      await controller.deleteOverlay(id as NOverlayInfo); // ◀️ 이 메서드가 있으면 이걸 사용
      // await controller.deleteOverlayById(id); // ◀️ 있다면 이 버전 사용
      _markers.remove(id);
      _markerPayloadById.remove(id);
    }
  }

  // ✅ 마커 탭 시: 기업 팝업 노출
  void _onMarkerTappedShowCorp(String markerId) {
    final corp = _markerPayloadById[markerId];
    if (corp == null) return;
    showDialog(
      context: context,
      builder: (_) => PopupInfoMiniUser(user: corp),
    );
  }

  Future<void> _fitToAllMarkers() async {
    if (_mapController == null) return;
    if (_markers.isEmpty) return;
    final bounds =
        NLatLngBounds.from(_markers.values.map((m) => m.position).toList());
    await _mapController!.updateCamera(
      NCameraUpdate.fitBounds(bounds,
          padding: const EdgeInsets.fromLTRB(48, 120, 48, 160)),
    );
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
      final uri =
          Uri.parse('$kApiBase/map/geocode?q=${Uri.encodeComponent(address)}');
      final res = await http.get(uri);
      debugPrint('🔎 geocode status=${res.statusCode} | 요청: $address');
      debugPrint('📦 geocode raw = ${res.body}');

      final json = jsonDecode(res.body);
      // ✅ NCP 공식 문서에 맞춘 응답 구조 처리
      final addresses = json['addresses'];
      if (addresses == null || addresses.isEmpty) {
        debugPrint('❌ geocode 결과 없음');
        return null;
      }
      // ✅ 공식 문서: x(경도), y(위도) 형태
      final x = double.tryParse(addresses[0]['x'] ?? ''); // 경도
      final y = double.tryParse(addresses[0]['y'] ?? ''); // 위도
      if (x == null || y == null) {
        debugPrint('❌ 좌표 파싱 실패: x=$x, y=$y');
        return null;
      }

      debugPrint('✅ geocode 성공: lat=$y, lng=$x');
      return LatLng(y, x); // LatLng(위도, 경도) 순서
    } catch (e) {
      debugPrint('❗ 지오코딩 예외: $e');
      return null;
    }
  }

  Future<String?> _getAddressFromLatLng(LatLng latLng) async {
    try {
      final uri = Uri.parse(
          '$kApiBase/map/reverse?lon=${latLng.longitude}&lat=${latLng.latitude}');
      final response = await http.get(uri);
      debugPrint('🔎 reversegeocode status=${response.statusCode}');

      final json = jsonDecode(response.body);
      // ✅ 응답 구조에 따라 처리 (실제 응답 확인 후 수정)
      final results = json['results']; // 또는 json['data']?['results']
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

          final double listH = MediaQuery.of(context).size.height * 0.25;
          return Column(
            children: [
              SizedBox(
                height: max(200.0, constraints.maxHeight - listH),
                child: Stack(
                  children: [
                    // 네이버 지도를 상단에 고정 영역으로
                    Positioned.fill(
                      child: AbsorbPointer(
                        absorbing: false,
                        child: NaverMap(
                          onMapReady: _onMapReady,
                          options: const NaverMapViewOptions(
                            scrollGesturesEnable: true,
                            zoomGesturesEnable: true,
                            rotationGesturesEnable: false,
                            tiltGesturesEnable: false,
                            locationButtonEnable: false,
                            logoClickEnable: false,
                          ),
                        ),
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
                  ],
                ),
              ),
              // 하단에는 리스트를 분리해서 배치 (겹치지 않음)
              SafeArea(
                top: false,
                child: _BottomCorpList(
                  users: _pickedUsers.length <= 5
                      ? _pickedUsers
                      : _pickedUsers.take(5).toList(),
                  onTapItem: (user) {
                    final id = 'user_${user['userId']}';
                    _onCorpTapped(id);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ───────────────── 마커/리스트 탭: 카메라 이동 + 팝업 ─────────────────
  void _onCorpTapped(String markerId) async {
    // _markerPayloadById 를 쓰지 않더라도, 리스트의 corp map 을 그대로 활용 가능
    final user = _pickedUsers.firstWhere(
      (c) => 'user_${c['userId']}' == markerId,
      orElse: () => {},
    );
    if (user.isEmpty) return;

    // latLng 또는 lat/lng 형태를 지원
    NLatLng? target;
    if (user['latLng'] != null && user['latLng'] is LatLng) {
      final ll = user['latLng'] as LatLng;
      target = NLatLng(ll.latitude, ll.longitude);
    } else if (user['lat'] != null && user['lng'] != null) {
      target = NLatLng(
          (user['lat'] as num).toDouble(), (user['lng'] as num).toDouble());
    }
    if (target != null) {
      await _mapController?.updateCamera(
        NCameraUpdate.scrollAndZoomTo(target: target, zoom: 16),
      );
    }

    // 미니 팝업 열기 (이미 사용 중인 팝업 위젯에 맞춰 import 필요)
    showDialog(
      context: context,
      builder: (_) => PopupInfoMiniUser(user: user),
    );
  }
}

// ───────────────── 하단 리스트 위젯 ─────────────────
class _BottomCorpList extends StatelessWidget {
  final List<Map<String, dynamic>> users;
  final void Function(Map<String, dynamic> user) onTapItem;
  const _BottomCorpList({required this.users, required this.onTapItem});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const SizedBox.shrink();
    final double h = MediaQuery.of(context).size.height * 0.25; // 화면의 1/4

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              blurRadius: 10,
              spreadRadius: 2,
              offset: Offset(0, -2),
              color: Color(0x22000000))
        ],
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      height: h, // ✅ 동적 높이 (지도의 3/4와 맞물려 겹침 방지)
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: users.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final user = users[index];
          final name = (user['name'] ?? user['name'] ?? '이름').toString();
          // ✅ jobs: List 또는 JSON 문자열로 오는 경우가 있어 보기 좋게 정리
          final String jobs = (() {
            final raw = user['jobs'];
            if (raw is List) {
              return raw
                  .whereType<String>()
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .join(', ');
            } else if (raw is String) {
              final t = raw.trim();
              if (t.startsWith('[') && t.endsWith(']')) {
                try {
                  final parsed = jsonDecode(t);
                  if (parsed is List) {
                    return parsed
                        .whereType<String>()
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .join(', ');
                  }
                } catch (_) {/* fallback 아래 처리 */}
                return t
                    .replaceAll('[', '')
                    .replaceAll(']', '')
                    .replaceAll('"', '')
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .join(', ');
              }
              return t;
            }
            return '구직';
          })();
          final img =
              (user['images'] is List && (user['images'] as List).isNotEmpty)
                  ? (user['images'] as List).first.toString()
                  : null;
          return GestureDetector(
            onTap: () => onTapItem(user),
            child: Container(
              width: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x11000000)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: (img != null)
                        ? Image.network(img,
                            fit: BoxFit.cover, width: double.infinity)
                        : Container(
                            color: const Color(0xFFF1F3F5),
                            alignment: Alignment.center,
                            child: const Icon(Icons.apartment,
                                size: 26, color: Colors.black54),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      jobs,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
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
