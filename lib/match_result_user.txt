import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/match_card_detail.dart'; // MatchCardDetail이 정의된 파일
import 'dart:convert';

class MatchResultUser extends StatefulWidget {
  @override
  _MatchResultUserState createState() => _MatchResultUserState();
}

class _MatchResultUserState extends State<MatchResultUser> {
  late GoogleMapController mapController;
  LatLng _center = const LatLng(37.5665, 126.9780); // 초기 중심 좌표는 서울
  final Set<Marker> _markers = {};
  String _currentAddress = "위치 정보 불러오는 중..."; // 현재 위치 주소 저장

  @override
  void initState() {
    super.initState();
    _initializeUserLocation();
  }

  Future<void> _initializeUserLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 위치 서비스 활성화 여부 확인
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _currentAddress = "위치 서비스가 비활성화되어 있습니다.";
      });
      return;
    }

    // 위치 권한 확인 및 요청
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _currentAddress = "위치 권한이 거부되었습니다.";
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _currentAddress = "위치 권한이 영구적으로 거부되었습니다.";
      });
      return;
    }

    // 현재 위치 가져오기
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      _center = LatLng(position.latitude, position.longitude);
    });

    // 현재 위치 주소 가져오기
    _fetchCurrentAddress(position);
    _fetchCompanyLocations(position.latitude, position.longitude);
  }

  Future<void> _fetchCurrentAddress(Position position) async {
    try {
      final response = await http.get(Uri.parse(
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=${position.latitude},${position.longitude}&key=YOUR_GOOGLE_MAPS_API_KEY')); // Google Maps Geocoding API
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          setState(() {
            _currentAddress = data['results'][0]['formatted_address'];
          });
        } else {
          setState(() {
            _currentAddress = "주소 정보를 가져올 수 없습니다.";
          });
        }
      } else {
        setState(() {
          _currentAddress = "주소 정보를 가져오는 중 오류 발생.";
        });
      }
    } catch (e) {
      setState(() {
        _currentAddress = "주소 정보를 가져오는 중 오류 발생: $e";
      });
    }
  }

  Future<void> _fetchCompanyLocations(double latitude, double longitude) async {
    try {
      final response = await http.get(
        Uri.parse(
            'http://localhost:3000/companies?latitude=$latitude&longitude=$longitude'), // GPS 기반 API 호출
      );
      if (response.statusCode == 200) {
        final List<dynamic> companies = jsonDecode(response.body);
        setState(() {
          _markers.clear();
          for (var company in companies) {
            _markers.add(
              Marker(
                markerId: MarkerId(company['id'].toString()),
                position: LatLng(company['latitude'], company['longitude']),
                infoWindow: InfoWindow(
                  title: company['name'],
                  snippet: company['address'],
                ),
              ),
            );
          }
        });
      } else {
        print('Error fetching company locations: ${response.body}');
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 상단 고정 바와 타이틀 바
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "내 위치 주변"),

          // 상단 현재 위치 표시
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentAddress,
                    style: const TextStyle(fontSize: 14, color: Colors.black),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // 지도와 매칭 카드 리스트
          Expanded(
            child: Column(
              children: [
                // Google Maps 위젯
                Expanded(
                  flex: 2,
                  child: GoogleMap(
                    onMapCreated: _onMapCreated,
                    initialCameraPosition: CameraPosition(
                      target: _center,
                      zoom: 12.0,
                    ),
                    markers: _markers,
                  ),
                ),
                // 매칭 결과 리스트
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: MatchCardDetail(
                        data: [
                          {'name': '홍길동', 'location': '서울특별시 마포구', 'score': 4.8},
                          {'name': '제임스', 'location': '부산광역시 해운대구', 'score': 3.9},
                        ],
                        isRoundedAvatar: false, // 프로필 사진 둥글게 설정
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
