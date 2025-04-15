import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'components/bottom_navigation_bar_corp.dart';
import 'profile_user.dart';
import 'info_page_user.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NaverMapSdk.instance.initialize(clientId: 'uuywra4cwo');
  runApp(const MaterialApp(home: NaverMapAppCorp()));
}

class NaverMapAppCorp extends StatefulWidget {
  const NaverMapAppCorp({super.key});

  @override
  State<NaverMapAppCorp> createState() => _NaverMapAppState();
}

class _NaverMapAppState extends State<NaverMapAppCorp> {
  NaverMapController? _mapController;
  NLatLng? _currentPosition;
  final NLatLng _defaultPosition = const NLatLng(37.506932, 127.055786);
  final NLatLng _fallbackPosition = const NLatLng(37.507750, 127.058570);

  final List<Map<String, dynamic>> _nearbyusers = [];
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
    if (_mapReady) await _loadNearbyusers();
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

  Future<void> _loadNearbyusers() async {
    final url = Uri.parse('http://43.203.226.194:3000/alluser');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final List users = jsonData['data'];
      _nearbyusers.clear();
      _nearbyMarkers.clear();

      for (var user in users) {
        final address = user['address'] ?? '';
        final name = user['name'];
        final birthdateStr = user['birthdate'];
        final userId = user['id'];
        final userjob = user['job_experience'];
        final image = user['user_image'];

        // (A) birthdate -> age 변환
        int? computedAge;
        if (birthdateStr is String && birthdateStr.isNotEmpty) {
          final parsedDate = DateTime.tryParse(birthdateStr);
          if (parsedDate != null) {
            final now = DateTime.now();
            int ageVal = now.year - parsedDate.year;
            // 아직 생일이 안 지났다면 -1
            final nowMonthDay = now.month * 100 + now.day;
            final birthMonthDay = parsedDate.month * 100 + parsedDate.day;
            if (nowMonthDay < birthMonthDay) {
              ageVal--;
            }
            computedAge = ageVal;
          }
        }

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
              id: 'user_$userId',
              position: loc,
              caption: NOverlayCaption(text: name),
            ));

            setState(() {
              _nearbyusers.add({
                'id': userId,
                'name': name,
                'age': computedAge,
                'job': userjob,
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

      _nearbyusers.sort((a, b) => a['distance'].compareTo(b['distance']));
      _updateMarkers();
    } else {
      debugPrint('기업 전체 정보 요청 실패: ${response.statusCode}');
    }
    print("🔍 마커 수: ${_nearbyMarkers.length}");
    print("🔍 리스트에 보여줄 기업 수: ${_nearbyusers.length}");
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
    _loadNearbyusers(); // ✅ 이게 호출되어야 마커도 그리고 리스트도 나옴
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
                hintText: '유저 검색',
                border: InputBorder.none,
              ),
              onChanged: (value) {
                setState(() {
                  _searchText = value;

                  // 검색 결과 중 첫 번째 회사로 지도 이동
                  final filtered = _nearbyusers
                      .where((user) => user['name']
                          .toLowerCase()
                          .contains(value.toLowerCase()))
                      .toList();

                  if (filtered.isNotEmpty && _mapController != null) {
                    final firstuserLatLng = filtered[0]['latLng'] as NLatLng;
                    _mapController!.updateCamera(
                      NCameraUpdate.scrollAndZoomTo(
                          target: firstuserLatLng, zoom: 16),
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
    final filteredusers = _nearbyusers
        .where((user) =>
            user['name'].toLowerCase().contains(_searchText.toLowerCase()))
        .toList();
    print("✔ 전체 기업 수: ${_nearbyusers.length}");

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
          itemCount: filteredusers.length,
          itemBuilder: (context, index) {
            final user = filteredusers[index];
            final distanceStr = (user['distance'] / 1000).toStringAsFixed(2);

            // (A) 나이 불러오기
            final int? userAge = user['age'] as int?;
            final String ageText =
                (userAge != null) ? "$userAge 세" : "나이 정보 없음";

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: user['image'] != null
                    ? Image.network(user['image'], width: 50, fit: BoxFit.cover)
                    : const Icon(Icons.business),
                title: Text(user['name'] ?? ''),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${user['job'] is List ? user['job'].join(", ") : user['job'] ?? ""}'),
                    Text('나이: $ageText'), // <-- 여기서 보여주기

                    Text('${user['location']}\n거리: ${distanceStr}km'),
                  ], // 주소 + 거리                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InfoPageUser(
                        userId: user['id'].toString(),
                        corpId: '', // 또는 user['user_id']에 따라 수정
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
        selectedMenu: '내 주변 유저',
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
