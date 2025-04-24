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
import 'match_card_corp.dart';
import 'package:shared_preferences/shared_preferences.dart'; // corpId 저장소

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
  String? _corpId;

  @override
  void initState() {
    super.initState();
    _initializeMap();
    _loadCorpId();
  }

  Future<void> _initializeMap() async {
    await _getCurrentLocation();
    if (_mapReady) await _loadNearbyusers();
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    _corpId = prefs.getString('corpId') ?? ''; // 없으면 빈 문자열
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
        final userjob = user['jobs'];
        final image = user['user_image'];

        // (A) 나이 불러오기
        final int? userAge = user['age'] as int?;
        final String ageText = (userAge != null) ? "$userAge 세" : "나이 정보 없음";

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

            final image = user['user_image']; // ✅ 수정된 부분

            setState(() {
              _nearbyusers.add({
                'id': userId,
                'name': name,
                'age': computedAge,
                'job': userjob,
                'location': address,
                'latLng': loc,
                'user_image': image, // ✅ 여기 반드시 'corp_images'로 저장되어야 함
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

//직무 대문자 파싱 코드
  String _parseJob(dynamic rawJob) {
    try {
      if (rawJob is List) {
        return rawJob.join(', ');
      } else if (rawJob is String && rawJob.startsWith('[')) {
        final decoded = jsonDecode(rawJob);
        if (decoded is List) {
          return decoded.join(', ');
        }
      } else if (rawJob is String) {
        return rawJob;
      }
    } catch (e) {
      print('❌ 직무 파싱 오류: $e');
    }
    return '';
  }

  void _onMapCreated(NaverMapController controller) {
    _mapController = controller;
    _mapReady = true;
    if (_currentPosition != null) {
      _updateMarkers();
    }
    _loadNearbyusers(); // ✅ 이게 호출되어야 마커도 그리고 리스트도 나옴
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
          padding: const EdgeInsets.symmetric(vertical: 6), // ✅ 내부 여백 제거

          controller: scrollController,
          itemCount: filteredusers.length,
          itemBuilder: (context, index) {
            final user = filteredusers[index];
            final distanceStr = (user['distance'] / 1000).toStringAsFixed(2);

            return GestureDetector(
              onTap: () {
                if (_corpId == null || _corpId!.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('corpId 를 찾을 수 없습니다')),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MatchUserCardFromCorp(
                      userId: user['id'].toString(),
                      corpId: _corpId!,
                      allUsers: filteredusers,
                      currentIndex: index,
                      userData: user,
                      matchScore: {},
                      onLike: (bool liked) {
                        setState(() {
                          user['isLiked'] = liked; // 리스트 카드 즉시 갱신
                        });
                      },
                      summaryText: '',
                      item: {},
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
                        child: user['user_image'] != null &&
                                user['user_image'] is String
                            ? Image.network(
                                user['user_image'],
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
                              '이름: ${user['name'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              '직무: ${_parseJob(user['job'])}',
                              style: const TextStyle(color: Colors.black),
                            ),
                            Text(
                              '주소: ${user['location']}\n나와의 거리: ${distanceStr}km',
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
