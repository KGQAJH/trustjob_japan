import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'components/bottom_navigation_bar.dart';
import 'profile_corp.dart';
import 'match_card_user.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NaverMapSdk.instance.initialize(clientId: 'uuywra4cwo');
  runApp(const MaterialApp(home: NaverMapApp()));
}

class NaverMapApp extends StatefulWidget {
  const NaverMapApp({super.key});

  @override
  State<NaverMapApp> createState() => _NaverMapAppState();
}

class _NaverMapAppState extends State<NaverMapApp> {
  NaverMapController? _mapController;
  NLatLng? _currentPosition;
  final NLatLng _defaultPosition = const NLatLng(37.506932, 127.055786);
  final NLatLng _fallbackPosition = const NLatLng(37.507750, 127.058570);

  final List<Map<String, dynamic>> _nearbyCorps = [];
  final List<NMarker> _nearbyMarkers = [];
  String _searchText = '';
  bool _mapReady = false;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _initializeMap();
    _loadUserId(); // ✅ 추가
  }

  Future<void> _initializeMap() async {
    await _getCurrentLocation();
    if (_mapReady) await _loadNearbyCorps();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('userId') ?? '';
  }

  Future<void> _getCurrentLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return;
      }
    }
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentPosition = NLatLng(position.latitude, position.longitude);
      });
      if (_mapController != null) {
        _updateMarkers();
      }
    } catch (e) {
      debugPrint("현재 위치 가져오기 실패: $e");
    }
  }

  /// 현재 위치를 다시 얻어와서 카메라를 이동시킵니다.
  Future<void> _goToCurrentLocation() async {
    await _getCurrentLocation();
    if (_currentPosition != null && _mapController != null) {
      _mapController!.updateCamera(
        NCameraUpdate.scrollAndZoomTo(
          target: _currentPosition!,
          zoom: 13, // 필요에 따라 조정
        ),
      );
    }
  }

  Future<void> _loadNearbyCorps() async {
    final url = Uri.parse('http://43.203.226.194:3000/allcorp');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final List corps = jsonData['data'];
      _nearbyCorps.clear();
      _nearbyMarkers.clear();

      for (var corp in corps) {
        final address = corp['corpAdrees'] ?? '';
        final name = corp['corpName'];
        final corpId = corp['corp_id'];
        final corpjob = corp['category'];
        final image = corp['corp_image'];

        if (address.length < 6 || RegExp(r'^[0-9]+\$').hasMatch(address)) {
          debugPrint('⚠️ 무시된 잘못된 주소: $address');
          continue;
        }

        try {
          final locations = await locationFromAddress(address);
          final loc = locations.isNotEmpty
              ? NLatLng(locations.first.latitude, locations.first.longitude)
              : _fallbackPosition;

          final distance = Geolocator.distanceBetween(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            loc.latitude,
            loc.longitude,
          );

          if (distance <= 3000) {
            _nearbyMarkers.add(NMarker(
              id: 'corp_$corpId',
              position: loc,
              caption: NOverlayCaption(text: name),
            ));

            final image = corp['corp_images']; // ✅ 수정된 부분

            setState(() {
              _nearbyCorps.add({
                'corpId': corpId,
                'name': name,
                'job': corpjob,
                'location': address,
                'latLng': loc,
                'corp_images': image, // ✅ 여기 반드시 'corp_images'로 저장되어야 함
                'distance': distance,
              });
            });
          }
        } catch (e) {
          debugPrint('주소 변환 실패: $address, 에러: $e');
        }
      }

      _nearbyCorps.sort((a, b) => a['distance'].compareTo(b['distance']));
      _updateMarkers();
    } else {
      debugPrint('기업 전체 정보 요청 실패: ${response.statusCode}');
    }
    print("🔍 마커 수: ${_nearbyMarkers.length}");
    print("🔍 리스트에 보여줄 기업 수: ${_nearbyCorps.length}");
  }

  void _updateMarkers() {
    if (_mapController == null || _currentPosition == null) return;

    final currentMarker = NMarker(
      id: 'current',
      position: _currentPosition!,
    );

    _mapController!
      ..clearOverlays()
      ..addOverlayAll({currentMarker, ..._nearbyMarkers})
      ..updateCamera(
        NCameraUpdate.scrollAndZoomTo(
          target: _currentPosition!,
          zoom: 13,
        ),
      );
  }

  void _onMapCreated(NaverMapController controller) {
    _mapController = controller;
    _mapReady = true;
    if (_currentPosition != null) {
      _updateMarkers();
    }
    _loadNearbyCorps(); // ✅ 이게 호출되어야 마커도 그리고 리스트도 나옴
  }

  Widget _buildDraggableBottomSheet() {
    final filteredCorps = _nearbyCorps
        .where((corp) =>
            corp['name'].toLowerCase().contains(_searchText.toLowerCase()))
        .toList();
    print("✔ 전체 기업 수: ${_nearbyCorps.length}");

    return DraggableScrollableSheet(
      initialChildSize: 0.21,
      minChildSize: 0.1,
      maxChildSize: 0.6,
      builder: (context, scrollController) => Container(
        padding: const EdgeInsets.only(
            left: 16, right: 16, bottom: 8), // ✅ top padding 제거

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 6), // ✅ 내부 여백 제거

          controller: scrollController,
          itemCount: filteredCorps.length,
          itemBuilder: (context, index) {
            final corp = filteredCorps[index];
            final distanceStr = (corp['distance'] / 1000).toStringAsFixed(2);

            return GestureDetector(
              onTap: () {
                if (_userId == null || _userId!.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('userId를 찾을 수 없습니다')),
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MatchUserCardUnified(
                      item: corp,
                      userId: _userId!,
                      allCorps: filteredCorps,
                      currentIndex: index,
                    ),
                  ),
                );
              },
              child: Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Colors.black),
                  borderRadius: BorderRadius.circular(8),
                ),
                margin: const EdgeInsets.symmetric(vertical: 9),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: corp['corp_images'] != null &&
                                corp['corp_images'] is List &&
                                corp['corp_images'].isNotEmpty
                            ? Image.network(
                                corp['corp_images'][0],
                                fit: BoxFit.cover,
                                height: 80,
                              )
                            : const Icon(Icons.business,
                                size: 50, color: Colors.grey),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '회사명: ${corp['name'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              '직무: ${corp['job'] ?? ''}',
                              style: const TextStyle(color: Colors.black),
                            ),
                            Text(
                              '주소: ${corp['location']}\n나와의 거리: ${distanceStr}km',
                              style: const TextStyle(color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetPosition = _currentPosition ?? _defaultPosition;

    return Scaffold(
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '내 주변 회사',
      ),
      body: Stack(
        children: [
          NaverMap(
            options: NaverMapViewOptions(
              indoorEnable: true,
              locationButtonEnable: true,
              initialCameraPosition: NCameraPosition(
                target: targetPosition,
                zoom: 13,
              ),
            ),
            onMapReady: _onMapCreated,
          ),
          // 2) 내 위치 버튼 (우측 상단)
          Positioned(
            bottom: 180,
            right: 5,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white70,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: IconButton(
                icon: Icon(Icons.my_location, color: Colors.black87),
                onPressed: _goToCurrentLocation,
              ),
            ),
          ),

          // 3) 드래그 시트
          _buildDraggableBottomSheet(),
        ],
      ),
    );
  }
}
