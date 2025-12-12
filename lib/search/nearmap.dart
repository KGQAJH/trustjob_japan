import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../components/popup/popup_info_mini_corp.dart';
import '../widgets/safe_network_image.dart';
import 'dart:async';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../utils/location_permission_disclosure.dart'; // ✅ Google Play 정책 준수용 명시적 고지
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

final String kApiBase = '${AppConfig.apiBaseUrl}'; // ← 서버 주소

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
  static const double _searchRadiusKm = 5.0;
  static const int _markerCount = 5;
  static const double _circleRadiusPx = 120;
  String? _currentAddress;

  final Random _rng = Random();
  bool _loading = false;
  bool _hasSearched = false; // ✅ 검색 시작 여부
  LatLng? _userLatLng;
  List<Map<String, dynamic>> _pickedCorps = [];
  int _visibleMarkerCount = 0;
  Timer? _markerTimer;
  NaverMapController? _mapController;
  bool _isMapReady = false; // 지도 로딩 완료 여부

  void _onMapReady(NaverMapController controller) async {
    // 지도 로딩 완료
    if (mounted) {
      setState(() {
        _isMapReady = true;
      });
    }
    _mapController = controller;
    if (_pickedCorps.isNotEmpty) {
      await _syncMapMarkers();
    }
    if (_userLatLng != null) {
      await _mapController!.updateCamera(
        NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(_userLatLng!.latitude, _userLatLng!.longitude),
          zoom: 12,
        ),
      );
    }
  }

  final Map<String, NMarker> _markers = {}; // 지도 마커 캐시
  final Map<String, Map<String, dynamic>> _markerPayloadById = {};

  // 서버에서 내려오는 회사 데이터 예시 형태
  // [{corpId: 1, name: "권상주의 백…", lat: 37.4979, lng: 127.0276, ...}, ...]
  List<Map<String, dynamic>> _corps = [];

  @override
  void initState() {
    super.initState();
    // ✅ 자동 검색 제거 - 사용자가 버튼 클릭 시에만 검색
  }

  // ✅ 캐시된 데이터 불러오기 (캐시 존재 여부 반환)
  Future<bool> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('nearmap_cached_data');
    final cachedAddress = prefs.getString('nearmap_cached_address');
    final cachedLat = prefs.getDouble('nearmap_cached_lat');
    final cachedLng = prefs.getDouble('nearmap_cached_lng');

    if (cachedData != null && cachedLat != null && cachedLng != null) {
      try {
        final List<dynamic> decoded = json.decode(cachedData);
        final List<Map<String, dynamic>> corps = decoded.map((item) {
          return {
            ...Map<String, dynamic>.from(item),
            'latLng': LatLng(
              (item['lat'] as num).toDouble(),
              (item['lng'] as num).toDouble(),
            ),
          };
        }).toList();

        setState(() {
          _userLatLng = LatLng(cachedLat, cachedLng);
          _currentAddress = cachedAddress;
          _pickedCorps = corps;
          _corps = corps;
          _visibleMarkerCount = corps.length;
          _loading = false;
        });

        // 지도에 마커 반영
        await _syncMapMarkers();
        if (_mapController != null && _userLatLng != null) {
          await _mapController!.updateCamera(
            NCameraUpdate.scrollAndZoomTo(
              target: NLatLng(_userLatLng!.latitude, _userLatLng!.longitude),
              zoom: 12,
            ),
          );
        }
        return true; // ✅ 캐시 데이터 로드 성공
      } catch (e) {
        debugPrint('캐시 데이터 로드 오류: $e');
        setState(() => _loading = false);
        return false; // ✅ 캐시 데이터 로드 실패
      }
    } else {
      setState(() => _loading = false);
      return false; // ✅ 캐시 데이터 없음
    }
  }

  // ✅ 데이터를 캐시에 저장
  Future<void> _saveCachedData(
      List<Map<String, dynamic>> corps, String? address, LatLng? latLng) async {
    if (latLng == null) return;

    final prefs = await SharedPreferences.getInstance();

    // LatLng 객체를 제외한 데이터만 저장
    final corpsForCache = corps.map((corp) {
      final Map<String, dynamic> copy = Map.from(corp);
      copy.remove('latLng'); // LatLng 객체 제거
      return copy;
    }).toList();

    await prefs.setString('nearmap_cached_data', json.encode(corpsForCache));
    await prefs.setString('nearmap_cached_address', address ?? '');
    await prefs.setDouble('nearmap_cached_lat', latLng.latitude);
    await prefs.setDouble('nearmap_cached_lng', latLng.longitude);
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _hasSearched = true; // ✅ 검색 시작됨
      _visibleMarkerCount = 0; // 💡 초기화
    });

    try {
      // 1) 현재 위치
      _userLatLng = await _getCurrentPosition();
      if (_userLatLng == null) {
        if (mounted) setState(() => _loading = false);
        return; // 위치 권한 거부/실패
      }

      // 2) 주소/주변 업체 불러오기 (현재 위치 기반)
      final addr = await _getAddressFromLatLng(_userLatLng!);
      final corps = await _fetchNearbyCorps();

      // 3) 상태 반영 및 캐시 저장
      if (mounted) {
        setState(() {
          _currentAddress = addr;
          _pickedCorps = corps;
          _corps = corps; // 🔗 지도 마커 로직과 데이터 소스 통일
          _visibleMarkerCount = corps.length;
        });

        // ✅ 캐시에 저장
        await _saveCachedData(corps, addr, _userLatLng);
      }

      // 4) 지도에 마커 반영 + 카메라 맞춤
      //    (NaverMapController가 준비된 뒤에도 다시 호출됨)
      await _syncMapMarkers(); // _pickedCorps → NMarker

      // 현재 위치 중심으로 카메라 이동 (반경 10km가 보이도록 줌 레벨 12)
      if (_mapController != null && _userLatLng != null) {
        await _mapController!.updateCamera(
          NCameraUpdate.scrollAndZoomTo(
            target: NLatLng(_userLatLng!.latitude, _userLatLng!.longitude),
            zoom: 12,
          ),
        );
      }
    } catch (e, st) {
      debugPrint('[_init] error: $e\n$st');
      if (mounted) {
        // 에러 메시지 노출이 필요하면 상태에 저장하세요.
        // _errorMessage = '위치 초기화에 실패했습니다.';
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    // ✅ _pickedCorps 세팅 후에 타이머 시작!
    if (_pickedCorps.isNotEmpty) {
      _markerTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
        if (_visibleMarkerCount < _pickedCorps.length) {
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

    // 1) 기존 마커 모두 삭제
    for (final marker in _markers.values) {
      try {
        await controller.deleteOverlay(marker.info);
      } catch (e) {
        debugPrint('마커 삭제 오류: $e');
      }
    }
    _markers.clear();
    _markerPayloadById.clear();

    // 2) 새 마커 모두 추가
    debugPrint('[마커 동기화] ${_pickedCorps.length}개 마커 추가 시작');

    for (final c in _pickedCorps) {
      final id = 'corp_${c['corpId']}';

      // 📍 서버 결과: {..., 'latLng': LatLng(latitude, longitude)}
      final LatLng ll = c['latLng'] as LatLng;
      final pos = NLatLng(ll.latitude, ll.longitude);

      // 새 마커 생성
      final marker = NMarker(id: id, position: pos);
      marker.setCaption(
          NOverlayCaption(text: c['corpName']?.toString() ?? '', textSize: 11));

      // ✅ 마커 탭 → 기업 팝업 노출
      marker.setOnTapListener((_) {
        _onMarkerTappedShowCorp(id);
        return true;
      });

      try {
        await controller.addOverlay(marker);
        _markers[id] = marker;
        _markerPayloadById[id] = Map<String, dynamic>.from(c);
        debugPrint('[마커 추가] $id - ${c['corpName']}');
      } catch (e) {
        debugPrint('[마커 추가 오류] $id: $e');
      }
    }

    debugPrint('[마커 동기화 완료] 총 ${_markers.length}개 마커 추가됨');
  }

  // ✅ 마커 탭 시: 기업 팝업 노출
  void _onMarkerTappedShowCorp(String markerId) {
    final corp = _markerPayloadById[markerId];
    if (corp == null) return;
    showDialog(
      context: context,
      builder: (_) => PopupInfoMiniCorp(corp: corp),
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
      debugPrint('🔍 위치 서비스 확인 중...');

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('❌ 위치 서비스 비활성화됨');
        // 위치 서비스 비활성화 시 설정 화면 안내
        if (mounted) {
          await _showLocationServiceDisabledDialog();
        }
        return null;
      }

      debugPrint('✅ 위치 서비스 활성화됨, 권한 확인 중...');

      // ✅ Google Play 정책 준수: 명시적 고지 다이얼로그 → 런타임 권한 요청
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint('📋 현재 권한 상태: $permission');

      if (permission == LocationPermission.denied) {
        if (!mounted) return null;

        // ✅ 명시적 고지 다이얼로그 표시 (Google Play 필수 요구사항)
        debugPrint('📋 위치 권한 명시적 고지 다이얼로그 표시 중...');
        permission = await LocationPermissionDisclosure
            .requestLocationPermissionWithDisclosure(context);
        debugPrint('📋 권한 요청 결과: $permission');

        if (permission == LocationPermission.denied) {
          debugPrint('❌ 위치 권한 거부됨');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('❌ 위치 권한 영구 거부됨');
        return null;
      }

      debugPrint('📍 현재 위치 획득 중...');

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      debugPrint(
          '✅ 위치 획득 성공: lat=${position.latitude}, lng=${position.longitude}');
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('❌ 현재 위치 가져오기 실패: $e');

      // 마지막 알려진 위치 시도
      try {
        debugPrint('🔄 마지막 알려진 위치 확인 중...');
        final lastPosition = await Geolocator.getLastKnownPosition();
        if (lastPosition != null) {
          debugPrint(
              '📍 마지막 위치 사용: lat=${lastPosition.latitude}, lng=${lastPosition.longitude}');
          return LatLng(lastPosition.latitude, lastPosition.longitude);
        }
      } catch (e2) {
        debugPrint('❌ 마지막 위치도 실패: $e2');
      }

      return null;
    }
  }

  /// 위치 서비스 비활성화 안내 다이얼로그
  Future<void> _showLocationServiceDisabledDialog() async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.location_off,
                  color: Color.fromARGB(255, 234, 179, 73), size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '위치 서비스 비활성화',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '주변 기업 검색 기능을 사용하려면 기기의 위치 서비스를 활성화해 주세요.',
            style: TextStyle(
              fontSize: 15,
              fontFamily: 'NotoSansKR',
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                '취소',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await Geolocator.openLocationSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color.fromARGB(255, 234, 179, 73),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                '설정 열기',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ],
        );
      },
    );
  }

// ───────── 현재 위치 얻기 헬퍼 ─────────
  Future<LatLng?> _getCurrentLatLng() async {
    // ① 서비스 켜져 있는지 확인
    if (!await Geolocator.isLocationServiceEnabled()) {
      // 위치 서비스 꺼져 있음 → 설정 화면으로 유도
      if (mounted) {
        await _showLocationServiceDisabledDialog();
      }
      return null;
    }

    // ② 권한 체크 및 요청 (Google Play 정책 준수: 명시적 고지 포함)
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      if (!mounted) return null;
      // ✅ 명시적 고지 다이얼로그 표시
      perm = await LocationPermissionDisclosure
          .requestLocationPermissionWithDisclosure(context);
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

  Future<List<Map<String, dynamic>>> _fetchNearbyCorps() async {
    if (_userLatLng == null) {
      debugPrint('❌ _fetchNearbyCorps: 사용자 위치 없음');
      return [];
    }

    // 검색 반경을 점진적으로 확장 (5km → 10km → 15km → 20km)
    final radiusList = [5, 10, 15, 20];
    final targetCount = 5; // 목표 기업 수

    try {
      for (final radius in radiusList) {
        debugPrint('🔍 [니어 탭] 검색 반경: ${radius}km로 시도...');
        final startTime = DateTime.now();

        final uri = Uri.parse('${AppConfig.apiBaseUrl}/nearby-corps').replace(
          queryParameters: {
            'lat': _userLatLng!.latitude.toString(),
            'lng': _userLatLng!.longitude.toString(),
            'radius': radius.toString(),
            'limit': targetCount.toString(),
          },
        );

        final res = await http.get(uri);

        if (res.statusCode != 200) {
          debugPrint('⚠️ ${radius}km 검색 실패, 다음 반경 시도...');
          continue;
        }

        final responseData = json.decode(res.body);
        final elapsed = DateTime.now().difference(startTime).inMilliseconds;

        debugPrint('✅ [니어 탭] API 응답 성공: ${elapsed}ms');
        debugPrint('📊 반환된 기업 수: ${responseData['meta']['returned']}개');
        debugPrint('📊 총 주변 기업: ${responseData['meta']['total']}개');

        final List data = responseData['data'] ?? [];

        if (data.length >= targetCount) {
          debugPrint('✅ ${radius}km에서 ${data.length}개 발견! 검색 완료');

          return data.map<Map<String, dynamic>>((corp) {
            return <String, dynamic>{
              'corpId': corp['corpId'],
              'corp_id': corp['corpId'],
              'corpName': corp['corpName'],
              'corpAdrees': corp['address'],
              'address': corp['address'],
              'category': corp['category'],
              'corp_images': corp['corp_images'] ?? [],
              'corpImage1': corp['corpImage1'], // ✅ match_card와 동일한 첫번째 이미지
              'short_form_url': corp['short_form_url'],
              'corpLocations': corp['corpLocations'],
              'corpJobs': corp['corpJobs'],
              'corpWorkTypes': corp['corpWorkTypes'],
              'workPay': corp['workPay'],
              'careerNoPref': corp['careerNoPref'],
              'workerAge': corp['workerAge'],
              'genderNoPref': corp['genderNoPref'],
              'nationalityNoPref': corp['nationalityNoPref'],
              'latLng': LatLng(
                (corp['lat'] as num).toDouble(),
                (corp['lng'] as num).toDouble(),
              ),
              'distance': corp['distance'],
            };
          }).toList();
        } else {
          debugPrint('⚠️ ${radius}km에서 ${data.length}개만 발견, 반경 확장...');

          // 마지막 반경인 경우, 찾은 만큼이라도 반환
          if (radius == radiusList.last && data.isNotEmpty) {
            debugPrint('ℹ️ 최대 반경(${radius}km) 도달, ${data.length}개 반환');

            return data.map<Map<String, dynamic>>((corp) {
              return <String, dynamic>{
                'corpId': corp['corpId'],
                'corp_id': corp['corpId'],
                'corpName': corp['corpName'],
                'corpAdrees': corp['address'],
                'address': corp['address'],
                'category': corp['category'],
                'corp_images': corp['corp_images'] ?? [],
                'corpImage1': corp['corpImage1'], // ✅ match_card와 동일한 첫번째 이미지
                'short_form_url': corp['short_form_url'],
                'corpLocations': corp['corpLocations'],
                'corpJobs': corp['corpJobs'],
                'corpWorkTypes': corp['corpWorkTypes'],
                'workPay': corp['workPay'],
                'careerNoPref': corp['careerNoPref'],
                'workerAge': corp['workerAge'],
                'genderNoPref': corp['genderNoPref'],
                'nationalityNoPref': corp['nationalityNoPref'],
                'latLng': LatLng(
                  (corp['lat'] as num).toDouble(),
                  (corp['lng'] as num).toDouble(),
                ),
                'distance': corp['distance'],
              };
            }).toList();
          }
        }
      }

      debugPrint('❌ 모든 반경에서 충분한 기업을 찾지 못함');
      return [];
    } catch (e) {
      debugPrint('❌ _fetchNearbyCorps 오류: $e');
      return [];
    }
  }

  List<Widget> _buildMarkers(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final angleStep = 2 * pi / _pickedCorps.length;
    final radius = 180.0; // 🎯 반지름 고정값 (가장자리로 너무 밀리지 않도록 적당한 값)
    final verticalShift = 60.0; // 🎯 전체 마커를 위로 올릴 값

    return List.generate(_visibleMarkerCount, (i) {
      final angle = -pi / 2 + i * angleStep; // ⬅️ 12시 방향부터 시계방향으로 배치
      final offset = Offset(
        center.dx + radius * cos(angle),
        center.dy + radius * sin(angle) - verticalShift,
      );

      final corp = _pickedCorps[i];
      final hasLogo = corp['corp_images'] != null &&
          corp['corp_images'] is List &&
          corp['corp_images'].isNotEmpty;

      return Positioned(
        left: offset.dx - 60, // 📍 마커 중앙 정렬 보정 (marker width의 절반)
        top: offset.dy - 12, // 📍 마커 중앙 정렬 보정 (marker height의 절반)
        child: GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => PopupInfoMiniCorp(corp: corp),
            );
          },
          child: Column(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  corp['corpName'] ?? '(이름없음)',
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
    return Container(
      color: const Color(0xFFF4F6FA),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // ✅ 검색 시작 전: 검색 완료 레이아웃 + 지도에 버튼 표시
          if (!_hasSearched) {
            final double listH = MediaQuery.of(context).size.height * 0.25;
            return Column(
              children: [
                SizedBox(
                  height: max(200.0, constraints.maxHeight - listH),
                  child: Stack(
                    children: [
                      // 배경 이미지
                      Positioned.fill(
                        child: Image.asset(
                          'assets/nearmap.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            // 이미지 로드 실패 시 대체 배경
                            return Container(
                              color: const Color(0xFFE8EDF3),
                              child: Center(
                                child: Icon(
                                  Icons.map_outlined,
                                  size: 100,
                                  color: Colors.grey[300],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      // 흐림 효과
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Container(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                      ),
                      // 중앙 검색 버튼
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _init();
                          },
                          icon: const Icon(Icons.search, size: 24),
                          label: const Text(
                            '주변 검색',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color.fromARGB(255, 234, 179, 73),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // 하단 안내 메시지
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            blurRadius: 10,
                            spreadRadius: 2,
                            offset: Offset(0, -2),
                            color: Color(0x22000000))
                      ],
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    height: listH,
                    child: const Center(
                      child: Text(
                        '검색 버튼을 클릭하여 주변 기업을 찾아보세요!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          if (_loading) {
            // ✅ 세련된 로딩 화면
            final double listH = MediaQuery.of(context).size.height * 0.25;
            return Column(
              children: [
                SizedBox(
                  height: max(200.0, constraints.maxHeight - listH),
                  child: Stack(
                    children: [
                      // 배경 이미지
                      Positioned.fill(
                        child: Image.asset(
                          'assets/nearmap.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: const Color(0xFFE8EDF3),
                            );
                          },
                        ),
                      ),
                      // 어두운 오버레이
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withOpacity(0.5),
                        ),
                      ),
                      // 로딩 인디케이터 + 메시지
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  SizedBox(
                                    width: 100,
                                    height: 100,
                                    child: Lottie.asset(
                                      'assets/lottie/loading_ui.json',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    '주변 기업을 검색하고 있습니다',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    '잠시만 기다려주세요...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 하단 안내 메시지
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            blurRadius: 10,
                            spreadRadius: 2,
                            offset: Offset(0, -2),
                            color: Color(0x22000000))
                      ],
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    height: listH,
                    child: const Center(
                      child: Text(
                        '검색 버튼을 클릭하여 주변 기업을 찾아보세요!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color.fromARGB(255, 234, 179, 73),
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          if (_userLatLng == null) {
            return const Center(child: Text('위치 정보를 가져올 수 없습니다.'));
          }
          debugPrint('📡 build(): _userLatLng = $_userLatLng');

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
                    // 지도 로딩 오버레이 (지도 로딩 완료 전까지 표시)
                    if (!_isMapReady)
                      Positioned.fill(
                        child: Container(
                          color: Colors.grey.shade200,
                          child: Center(
                            child: SizedBox(
                              width: 80,
                              height: 80,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    // 주소 표시
                    Positioned(
                      top: 60,
                      left: 16,
                      right: 16,
                      child: Text(
                        _currentAddress ?? '현재 위치를 불러오는 중...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white, // ✅ 흰색으로 변경
                          shadows: const [
                            // ✅ 드롭섀도우 강화
                            Shadow(
                              offset: Offset(0, 0),
                              blurRadius: 8.0,
                              color: Colors.black87,
                            ),
                            Shadow(
                              offset: Offset(2.0, 2.0),
                              blurRadius: 6.0,
                              color: Colors.black54,
                            ),
                            Shadow(
                              offset: Offset(-2.0, -2.0),
                              blurRadius: 6.0,
                              color: Colors.black54,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 새로고침 버튼
                    Positioned(
                      top: 0,
                      right: 16,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.white.withOpacity(0.5), // ✅ 불투명도 50%
                          foregroundColor: Colors.black,
                          elevation: 0, // ✅ 드롭섀도우 제거
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(0), // ✅ 정사각형 (둥글기 0)
                          ),
                        ),
                        onPressed: () async {
                          // 새로고침: 현재 위치 재획득 후 검색
                          setState(() => _loading = true);

                          // 현재 위치 다시 가져오기
                          final newPosition = await _getCurrentPosition();
                          debugPrint(
                              '[새로고침] 현재 위치: lat=${newPosition?.latitude}, lng=${newPosition?.longitude}');

                          if (newPosition != null) {
                            _userLatLng = newPosition;

                            // 주소 업데이트
                            final addr =
                                await _getAddressFromLatLng(newPosition);
                            debugPrint('[새로고침] 주소: $addr');

                            // 주변 기업 재검색
                            final corps = await _fetchNearbyCorps();
                            debugPrint('[새로고침] 검색된 기업 수: ${corps.length}');

                            if (mounted) {
                              setState(() {
                                _currentAddress = addr;
                                _pickedCorps = corps;
                                _corps = corps;
                                _visibleMarkerCount = corps.length;
                                _loading = false;
                              });

                              // ✅ 캐시에 저장
                              await _saveCachedData(corps, addr, newPosition);

                              // 플러그인 준비 대기
                              await Future.delayed(
                                  const Duration(milliseconds: 300));

                              // 마커 업데이트
                              try {
                                await _syncMapMarkers();
                              } catch (e) {
                                debugPrint('[새로고침] 마커 업데이트 오류: $e');
                              }

                              // 카메라 이동
                              if (_mapController != null) {
                                try {
                                  debugPrint(
                                      '[새로고침] 카메라 이동 시작: lat=${newPosition.latitude}, lng=${newPosition.longitude}, zoom=12');
                                  await _mapController!.updateCamera(
                                    NCameraUpdate.scrollAndZoomTo(
                                      target: NLatLng(newPosition.latitude,
                                          newPosition.longitude),
                                      zoom: 12,
                                    ),
                                  );
                                  debugPrint('[새로고침] 카메라 이동 완료');
                                } catch (e) {
                                  debugPrint('[새로고침] 카메라 업데이트 오류: $e');
                                }
                              }
                            }
                          } else {
                            if (mounted) {
                              setState(() => _loading = false);
                            }
                          }
                        },
                        child: const Text(
                          '새로고침',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 하단에는 리스트를 분리해서 배치 (겹치지 않음)
              SafeArea(
                top: false,
                bottom: false,
                child: _BottomCorpList(
                  corps: _pickedCorps.length <= 5
                      ? _pickedCorps
                      : _pickedCorps.take(5).toList(),
                  onTapItem: (corp) {
                    final id = 'corp_${corp['corpId']}';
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
    final corp = _pickedCorps.firstWhere(
      (c) => 'corp_${c['corpId']}' == markerId,
      orElse: () => {},
    );
    if (corp.isEmpty) return;

    // latLng 또는 lat/lng 형태를 지원
    NLatLng? target;
    if (corp['latLng'] != null && corp['latLng'] is LatLng) {
      final ll = corp['latLng'] as LatLng;
      target = NLatLng(ll.latitude, ll.longitude);
    } else if (corp['lat'] != null && corp['lng'] != null) {
      target = NLatLng(
          (corp['lat'] as num).toDouble(), (corp['lng'] as num).toDouble());
    }
    if (target != null) {
      await _mapController?.updateCamera(
        NCameraUpdate.scrollAndZoomTo(target: target, zoom: 16),
      );
    }

    // 미니 팝업 열기 (이미 사용 중인 팝업 위젯에 맞춰 import 필요)
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => PopupInfoMiniCorp(corp: corp),
    );
  }
}

// ───────────────── 하단 리스트 위젯 ─────────────────
class _BottomCorpList extends StatelessWidget {
  final List<Map<String, dynamic>> corps;
  final void Function(Map<String, dynamic> corp) onTapItem;
  const _BottomCorpList({required this.corps, required this.onTapItem});

  @override
  Widget build(BuildContext context) {
    final double h = MediaQuery.of(context).size.height * 0.25; // 화면의 1/4

    // 결과가 없을 때 안내 메시지 표시
    if (corps.isEmpty) {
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
        height: h,
        child: const Center(
          child: Text(
            '주변에 기업이 없습니다',
            style: TextStyle(
              fontSize: 16,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      height: h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: corps.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final corp = corps[index];
          final name = (corp['name'] ?? corp['corpName'] ?? '회사명').toString();
          final category =
              (corp['category'] ?? corp['category'] ?? '카테고리').toString();
          // ✅ 첫 번째 이미지 (corpImage1) 우선 사용
          final img = corp['corpImage1']?.toString() ??
              ((corp['corp_images'] is List &&
                      (corp['corp_images'] as List).isNotEmpty)
                  ? (corp['corp_images'] as List).first.toString()
                  : null);
          return GestureDetector(
            onTap: () => onTapItem(corp),
            child: SizedBox(
              width: 180,
              height: h - 16, // ✅ 패딩(8*2)을 제외한 높이
              child: Container(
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
                      child: SafeNetworkImage(
                        imageUrl: img ?? '',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorWidget: Container(
                          color: const Color(0xFFF1F3F5),
                          alignment: Alignment.center,
                          child: const Icon(Icons.apartment,
                              size: 26, color: Colors.black54),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                      child: Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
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
