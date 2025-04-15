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
import 'info_page_corp.dart';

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

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    await _getCurrentLocation();
    if (_mapReady) await _loadNearbyCorps();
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

            setState(() {
              _nearbyCorps.add({
                'id': corpId,
                'name': name,
                'job': corpjob,
                'location': address,
                'latLng': loc,
                'image': image,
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

  Widget _buildSearchFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                hintText: '회사 검색',
                border: InputBorder.none,
              ),
              onChanged: (value) {
                setState(() {
                  _searchText = value;

                  // 검색 결과 중 첫 번째 회사로 지도 이동
                  final filtered = _nearbyCorps
                      .where((corp) => corp['name']
                          .toLowerCase()
                          .contains(value.toLowerCase()))
                      .toList();

                  if (filtered.isNotEmpty && _mapController != null) {
                    final firstCorpLatLng = filtered[0]['latLng'] as NLatLng;
                    _mapController!.updateCamera(
                      NCameraUpdate.scrollAndZoomTo(
                          target: firstCorpLatLng, zoom: 16),
                    );
                  }
                });
              },
            ),
          ),
          const Icon(Icons.filter_list, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _buildDraggableBottomSheet() {
    final filteredCorps = _nearbyCorps
        .where((corp) =>
            corp['name'].toLowerCase().contains(_searchText.toLowerCase()))
        .toList();
    print("✔ 전체 기업 수: ${_nearbyCorps.length}");

    return DraggableScrollableSheet(
      initialChildSize: 0.2,
      minChildSize: 0.1,
      maxChildSize: 0.6,
      builder: (context, scrollController) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        child: ListView.builder(
          controller: scrollController,
          itemCount: filteredCorps.length,
          itemBuilder: (context, index) {
            final corp = filteredCorps[index];
            final distanceStr = (corp['distance'] / 1000).toStringAsFixed(2);

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: corp['image'] != null
                    ? Image.network(corp['image'], width: 50, fit: BoxFit.cover)
                    : const Icon(Icons.business),
                title: Text(corp['name'] ?? ''),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(corp['job'] ?? ''), // 카테고리
                    Text(
                        '${corp['location']}\n거리: ${distanceStr}km'), // 주소 + 거리
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InfoPageCorp(
                        corpId: corp['id'].toString(),
                        userId: '', // 또는 corp['corp_id']에 따라 수정
                      ),
                    ),
                  );
                },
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
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: _buildSearchFilterBar(),
          ),
          _buildDraggableBottomSheet(),
        ],
      ),
    );
  }
}
