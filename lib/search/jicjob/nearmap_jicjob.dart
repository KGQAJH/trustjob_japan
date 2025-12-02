import 'dart:convert';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/safe_network_image.dart';
import 'dart:async';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:lottie/lottie.dart';
import '../../utils/location_permission_disclosure.dart';
import '../../jicjob/job_post_detail.dart';

const String kApiBase = 'https://api.itlab.io.kr';

class NearbyJobPostsScreen extends StatefulWidget {
  final String currentUserType;

  const NearbyJobPostsScreen({
    super.key,
    required this.currentUserType,
  });

  @override
  State<NearbyJobPostsScreen> createState() => _NearbyJobPostsScreenState();
}

class _NearbyJobPostsScreenState extends State<NearbyJobPostsScreen> {
  bool _loading = false;
  bool _hasSearched = false;
  LatLng? _userLatLng;
  String? _currentAddress;
  List<Map<String, dynamic>> _jobPosts = [];
  NaverMapController? _mapController;

  final Map<String, NMarker> _markers = {};
  final Map<String, Map<String, dynamic>> _markerPayloadById = {};

  @override
  void initState() {
    super.initState();
  }

  void _onMapReady(NaverMapController controller) async {
    _mapController = controller;
    if (_jobPosts.isNotEmpty) {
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

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _hasSearched = true;
    });

    try {
      // 1) 현재 위치
      _userLatLng = await _getCurrentPosition();
      if (_userLatLng == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      // 2) 주소 및 주변 게시글 불러오기
      final addr = await _getAddressFromLatLng(_userLatLng!);
      final posts = await _fetchNearbyJobPosts();

      if (mounted) {
        setState(() {
          _currentAddress = addr;
          _jobPosts = posts;
        });
      }

      // 3) 지도에 마커 반영
      await _syncMapMarkers();

      // 현재 위치 중심으로 카메라 이동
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
    } finally {
      if (mounted) setState(() => _loading = false);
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
    debugPrint('[마커 동기화] ${_jobPosts.length}개 마커 추가 시작');

    for (final post in _jobPosts) {
      final id = 'post_${post['id']}';
      final lat = (post['lat'] as num?)?.toDouble();
      final lng = (post['lng'] as num?)?.toDouble();

      if (lat == null || lng == null) continue;

      final pos = NLatLng(lat, lng);
      final marker = NMarker(id: id, position: pos);
      marker.setCaption(
          NOverlayCaption(text: post['title']?.toString() ?? '', textSize: 11));

      marker.setOnTapListener((_) {
        _onMarkerTapped(id);
        return true;
      });

      try {
        await controller.addOverlay(marker);
        _markers[id] = marker;
        _markerPayloadById[id] = Map<String, dynamic>.from(post);
        debugPrint('[마커 추가] $id - ${post['title']}');
      } catch (e) {
        debugPrint('[마커 추가 오류] $id: $e');
      }
    }

    debugPrint('[마커 동기화 완료] 총 ${_markers.length}개 마커 추가됨');
  }

  void _onMarkerTapped(String markerId) {
    final post = _markerPayloadById[markerId];
    if (post == null) return;

    // 게시글 상세 페이지로 이동
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobPostDetailPage(
          postId: post['id'].toString(),
          currentUserType: widget.currentUserType,
        ),
      ),
    );
  }

  Future<LatLng?> _getCurrentPosition() async {
    try {
      debugPrint('위치 서비스 확인 중...');

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('위치 서비스 비활성화됨');
        if (mounted) {
          await _showLocationServiceDisabledDialog();
        }
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        if (!mounted) return null;
        permission = await LocationPermissionDisclosure
            .requestLocationPermissionWithDisclosure(context);

        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('현재 위치 가져오기 실패: $e');

      try {
        final lastPosition = await Geolocator.getLastKnownPosition();
        if (lastPosition != null) {
          return LatLng(lastPosition.latitude, lastPosition.longitude);
        }
      } catch (e2) {
        debugPrint('마지막 위치도 실패: $e2');
      }

      return null;
    }
  }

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
            '주변 직잡 게시글 검색 기능을 사용하려면 기기의 위치 서비스를 활성화해 주세요.',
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

  Future<String?> _getAddressFromLatLng(LatLng latLng) async {
    try {
      final uri = Uri.parse(
          '$kApiBase/map/reverse?lon=${latLng.longitude}&lat=${latLng.latitude}');
      final response = await http.get(uri);

      final json = jsonDecode(response.body);
      final results = json['results'];
      if (results != null && results.isNotEmpty) {
        return results[0]['region']['area1']['name'] +
            ' ' +
            results[0]['region']['area2']['name'];
      }

      return null;
    } catch (e) {
      debugPrint('reverse geocoding 오류: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchNearbyJobPosts() async {
    if (_userLatLng == null) {
      debugPrint('_fetchNearbyJobPosts: 사용자 위치 없음');
      return [];
    }

    final radiusList = [5, 10, 15, 20];
    final targetCount = 10;

    try {
      for (final radius in radiusList) {
        debugPrint('[니어 탭 - 직잡] 검색 반경: ${radius}km로 시도...');

        final uri = Uri.parse('$kApiBase/nearby-job-posts').replace(
          queryParameters: {
            'lat': _userLatLng!.latitude.toString(),
            'lng': _userLatLng!.longitude.toString(),
            'radius': radius.toString(),
            'limit': targetCount.toString(),
          },
        );

        final res = await http.get(uri);

        if (res.statusCode != 200) {
          debugPrint('${radius}km 검색 실패, 다음 반경 시도...');
          continue;
        }

        final responseData = json.decode(res.body);
        debugPrint('[니어 탭 - 직잡] API 응답 성공');
        debugPrint('반환된 게시글 수: ${responseData['meta']['returned']}개');

        final List data = responseData['data'] ?? [];

        if (data.length >= targetCount || radius == radiusList.last) {
          debugPrint('${radius}km에서 ${data.length}개 발견!');

          return data.map<Map<String, dynamic>>((post) {
            return <String, dynamic>{
              'id': post['id'],
              'authorType': post['authorType'],
              'authorCorpId': post['authorCorpId'],
              'authorUserId': post['authorUserId'],
              'authorName': post['authorName'],
              'authorImage': post['authorImage'],
              'type': post['type'],
              'title': post['title'],
              'content': post['content'],
              'locationText': post['locationText'],
              'lat': (post['lat'] as num?)?.toDouble(),
              'lng': (post['lng'] as num?)?.toDouble(),
              'payAmount': post['payAmount'],
              'payUnit': post['payUnit'],
              'workDateFrom': post['workDateFrom'],
              'workDateTo': post['workDateTo'],
              'slots': post['slots'],
              'views': post['views'],
              'createdAt': post['createdAt'],
              'imageUrl': post['imageUrl'],
              'postMode': post['postMode'],
              'distance': post['distance'],
            };
          }).toList();
        }
      }

      debugPrint('모든 반경에서 충분한 게시글을 찾지 못함');
      return [];
    } catch (e) {
      debugPrint('_fetchNearbyJobPosts 오류: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF4F6FA),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 검색 시작 전
          if (!_hasSearched) {
            final double listH = MediaQuery.of(context).size.height * 0.25;
            return Column(
              children: [
                SizedBox(
                  height: max(200.0, constraints.maxHeight - listH),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          'assets/nearmap.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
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
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Container(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                      ),
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _init();
                          },
                          icon: const Icon(Icons.search, size: 24),
                          label: const Text(
                            '주변 직잡 검색',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color.fromARGB(255, 76, 175, 80),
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
                        '검색 버튼을 클릭하여 주변 직잡 게시글을 찾아보세요!',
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
            final double listH = MediaQuery.of(context).size.height * 0.25;
            return Column(
              children: [
                SizedBox(
                  height: max(200.0, constraints.maxHeight - listH),
                  child: Stack(
                    children: [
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
                      Positioned.fill(
                        child: Container(
                          color: Colors.black.withOpacity(0.5),
                        ),
                      ),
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
                                    '주변 직잡 게시글을 검색하고 있습니다',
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
                        '검색 버튼을 클릭하여 주변 직잡 게시글을 찾아보세요!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color.fromARGB(255, 76, 175, 80),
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

          final double listH = MediaQuery.of(context).size.height * 0.25;
          return Column(
            children: [
              SizedBox(
                height: max(200.0, constraints.maxHeight - listH),
                child: Stack(
                  children: [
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
                      top: 60,
                      left: 16,
                      right: 16,
                      child: Text(
                        _currentAddress ?? '현재 위치를 불러오는 중...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: const [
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
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 16,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.5),
                          foregroundColor: Colors.black,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(0),
                          ),
                        ),
                        onPressed: () async {
                          setState(() => _loading = true);

                          final newPosition = await _getCurrentPosition();

                          if (newPosition != null) {
                            _userLatLng = newPosition;

                            final addr =
                                await _getAddressFromLatLng(newPosition);
                            final posts = await _fetchNearbyJobPosts();

                            if (mounted) {
                              setState(() {
                                _currentAddress = addr;
                                _jobPosts = posts;
                                _loading = false;
                              });

                              await Future.delayed(
                                  const Duration(milliseconds: 300));

                              try {
                                await _syncMapMarkers();
                              } catch (e) {
                                debugPrint('[새로고침] 마커 업데이트 오류: $e');
                              }

                              if (_mapController != null) {
                                try {
                                  await _mapController!.updateCamera(
                                    NCameraUpdate.scrollAndZoomTo(
                                      target: NLatLng(newPosition.latitude,
                                          newPosition.longitude),
                                      zoom: 12,
                                    ),
                                  );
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
              SafeArea(
                top: false,
                bottom: false,
                child: _BottomJobPostList(
                  posts: _jobPosts.length <= 10
                      ? _jobPosts
                      : _jobPosts.take(10).toList(),
                  onTapItem: (post) {
                    final id = 'post_${post['id']}';
                    _onPostTapped(id);
                  },
                  currentUserType: widget.currentUserType,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _onPostTapped(String markerId) async {
    final post = _jobPosts.firstWhere(
      (p) => 'post_${p['id']}' == markerId,
      orElse: () => {},
    );
    if (post.isEmpty) return;

    // 카메라 이동
    final lat = (post['lat'] as num?)?.toDouble();
    final lng = (post['lng'] as num?)?.toDouble();
    if (lat != null && lng != null) {
      await _mapController?.updateCamera(
        NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(lat, lng),
          zoom: 16,
        ),
      );
    }

    // 상세 페이지로 이동
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobPostDetailPage(
          postId: post['id'].toString(),
          currentUserType: widget.currentUserType,
        ),
      ),
    );
  }
}

// 하단 리스트 위젯
class _BottomJobPostList extends StatelessWidget {
  final List<Map<String, dynamic>> posts;
  final void Function(Map<String, dynamic> post) onTapItem;
  final String currentUserType;

  const _BottomJobPostList({
    required this.posts,
    required this.onTapItem,
    required this.currentUserType,
  });

  @override
  Widget build(BuildContext context) {
    final double h = MediaQuery.of(context).size.height * 0.25;

    if (posts.isEmpty) {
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
            '주변에 직잡 게시글이 없습니다',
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
        itemCount: posts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final post = posts[index];
          final title = (post['title'] ?? '제목 없음').toString();
          final authorName = (post['authorName'] ?? '작성자').toString();
          final payAmount = post['payAmount'];
          final payUnit = post['payUnit'] ?? '';
          final postMode = (post['postMode'] ?? '').toString();
          final img = post['imageUrl']?.toString();

          // 거리 표시
          final distance = post['distance'] as int?;
          String distanceText = '';
          if (distance != null) {
            if (distance >= 1000) {
              distanceText = '${(distance / 1000).toStringAsFixed(1)}km';
            } else {
              distanceText = '${distance}m';
            }
          }

          return GestureDetector(
            onTap: () => onTapItem(post),
            child: SizedBox(
              width: 200,
              height: h - 16,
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
                    // 이미지 또는 플레이스홀더
                    Expanded(
                      child: Stack(
                        children: [
                          img != null && img.isNotEmpty
                              ? SafeNetworkImage(
                                  imageUrl: img,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorWidget: Container(
                                    color: const Color(0xFFF1F3F5),
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.work_outline,
                                        size: 26, color: Colors.black54),
                                  ),
                                )
                              : Container(
                                  color: const Color(0xFFF1F3F5),
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.work_outline,
                                      size: 40, color: Colors.black38),
                                ),
                          // 게시글 타입 배지
                          if (postMode.isNotEmpty)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: postMode == '도와드림'
                                      ? Colors.blue
                                      : Colors.orange,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  postMode,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          // 거리 배지
                          if (distanceText.isNotEmpty)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  distanceText,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // 제목
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    // 작성자 + 급여
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                      child: Row(
                        children: [
                          Text(
                            authorName,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.black54),
                          ),
                          if (payAmount != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '$payAmount원/$payUnit',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color.fromARGB(255, 76, 175, 80)),
                            ),
                          ],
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
    );
  }
}

class LatLng {
  final double latitude;
  final double longitude;
  LatLng(this.latitude, this.longitude);
}
