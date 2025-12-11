import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_detail_page.dart';
import '../maching_card/user/match_card_corp.dart';
import '../maching_card/corp/match_card_user.dart';
import '../main_container.dart'; // ✅ 메인 컨테이너 (하단 네비게이션 포함)
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class ChatAlarmRedirectPage extends StatefulWidget {
  final String? userId;
  final String? corpId;
  final String currentUserType;
  final Function(int)? onTabChange;
  final VoidCallback? onUnreadChanged;
  final VoidCallback? onUnreadNotiChanged;
  final VoidCallback? onNotificationRead; // ✅ 알림 읽음 콜백 (바텀 네비 빨간점 제거용)

  const ChatAlarmRedirectPage({
    super.key,
    this.userId,
    this.corpId,
    required this.currentUserType,
    this.onTabChange,
    this.onUnreadChanged,
    this.onUnreadNotiChanged,
    this.onNotificationRead, // ✅ 알림 읽음 콜백
  });

  @override
  State<ChatAlarmRedirectPage> createState() => _ChatAlarmRedirectPageState();
}

class _ChatAlarmRedirectPageState extends State<ChatAlarmRedirectPage> {
  List<Map<String, dynamic>> alarms = [];
  bool hasUnreadMessages = false;
  bool _isNavigating = false; // 중복 클릭 방지 플래그

  @override
  void initState() {
    super.initState();
    _fetchAlarms();
    _checkUnreadChats();
  }

  Future<void> _checkUnreadChats() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.userId ?? prefs.getString('userId');
    final corpId = widget.corpId ?? prefs.getString('corpId');

    Uri? url;
    if (userId != null && userId.isNotEmpty) {
      url = Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms/user?userId=$userId');
    } else if (corpId != null && corpId.isNotEmpty) {
      url = Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms?corpId=$corpId');
    }

    if (url == null) return;

    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);

        // ✅ chatRooms 배열만 추출 + 타입 체크
        final chatRooms = (body is Map && body['chatRooms'] is List)
            ? List<Map<String, dynamic>>.from(
                body['chatRooms'].where((e) => e is Map))
            : <Map<String, dynamic>>[];

        // ✅ 안전하게 unread_count 확인
        final hasUnread = chatRooms.any(
          (room) => (room['unread_count'] ?? 0) > 0,
        );

        setState(() {
          hasUnreadMessages = hasUnread;
        });
      } else {
        debugPrint('[채팅방 응답 실패] ${res.statusCode} - ${res.body}');
      }
    } catch (e) {
      debugPrint('[채팅 읽음 확인 오류] $e');
    }
  }

  Future<void> _fetchAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = widget.userId ?? prefs.getString('userId');
    final corpId = widget.corpId ?? prefs.getString('corpId');

    final queryParam = (userId != null && userId.isNotEmpty)
        ? 'user_id=$userId'
        : (corpId != null && corpId.isNotEmpty)
            ? 'corp_id=$corpId'
            : null;

    if (queryParam == null) return;

    final url = Uri.parse("${AppConfig.apiBaseUrl}/notifications?$queryParam");

    final res = await http.get(url);
    print('🔔 알림 조회 API 호출: $url');
    print('🔔 알림 조회 응답 상태: ${res.statusCode}');
    print('🔔 알림 조회 응답 본문: ${res.body}');

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);

      if (data['success'] == true && data['notifications'] is List) {
        final List<dynamic> list = data['notifications'];
        print('🔔 조회된 알림 수: ${list.length}');

        setState(() {
          alarms = list
              .map((e) => {
                    'id': e['id'],
                    'message': e['message'] ?? '',
                    'created_at': e['created_at'] ?? '',
                    'senderType': e['sender_type'],
                    'senderId': e['sender_id'],
                    'linkUrl': e['link_url'],
                    'is_read': e['is_read'], // ✔️ UI에서 회색 처리도 가능하게 함
                    'type_code': e['type_code'], // ✅ type_code 추가
                    'job_post_id': e['job_post_id'], // ✅ job_post_id 추가
                  })
              .toList();
        });

        // ✅ 알림 전체 읽음 처리 요청 추가
        final readAllUrl =
            Uri.parse("${AppConfig.apiBaseUrl}/notifications/read_all");

        final readAllBody = (userId != null && userId.isNotEmpty)
            ? {'user_id': int.tryParse(userId) ?? userId}
            : (corpId != null && corpId.isNotEmpty)
                ? {'corp_id': int.tryParse(corpId) ?? corpId}
                : {};

        final patchRes = await http.patch(
          readAllUrl,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(readAllBody),
        );
        print(
            '[readAll trigger] result: ${patchRes.statusCode} ${patchRes.body}');
      } else {
        debugPrint('❌ 응답 내에 notifications 필드 없음: $data');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('알림을 불러오지 못했습니다.')),
        );
      }
    } else {
      debugPrint('❌ 알림 API 실패: ${res.statusCode} - ${res.body}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('서버 오류로 알림을 가져올 수 없습니다.')),
      );
    }
  }

  // 주소를 시/군/구까지만 추출 (job_post_list.dart와 동일한 로직)
  String _extractLocalAddress(String fullAddress) {
    if (fullAddress.isEmpty) return '위치 정보 없음';

    // 시/군/구 추출 로직 (마지막에 오는 것을 찾음)
    final patterns = ['시 ', '군 ', '구 '];
    int lastIndex = -1;
    String lastPattern = '';

    for (var pattern in patterns) {
      final index = fullAddress.lastIndexOf(pattern);
      if (index != -1 && index > lastIndex) {
        lastIndex = index;
        lastPattern = pattern;
      }
    }

    if (lastIndex != -1) {
      // 공백 제거하고 반환
      return fullAddress.substring(0, lastIndex + lastPattern.trim().length);
    }

    return fullAddress;
  }

  // 프로필 정보 다이얼로그 표시
  Future<void> _showProfileDialog(String senderId, String senderType,
      {String? jobPostId, bool showButtons = true}) async {
    try {
      // 상대방 프로필 정보 가져오기
      Map<String, dynamic> profileData = {};

      if (senderType == 'user') {
        // 사용자 프로필 정보 가져오기
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/$senderId'),
        );
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true && data['data'] != null) {
            // 사용자 데이터는 data.users에 있음
            profileData = data['data']['users'] ?? {};
          }
        }
      } else if (senderType == 'corp') {
        // 기업 프로필 정보 가져오기
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/$senderId'),
        );
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true && data['data'] != null) {
            // 기업 데이터는 data.users에 있음
            profileData = data['data']['users'] ?? {};
          }
        }
      }

      if (profileData.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('프로필 정보를 불러올 수 없습니다.')),
        );
        return;
      }

      // ✅ 리뷰 통계 가져오기
      Map<String, dynamic> reviewStats = {};
      try {
        final reviewResponse = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/job_review/stats/$senderType/$senderId'),
        );
        if (reviewResponse.statusCode == 200) {
          final reviewData = jsonDecode(reviewResponse.body);
          if (reviewData['success'] == true) {
            reviewStats = reviewData['stats'] ?? {};
          }
        }
      } catch (e) {
        debugPrint('[리뷰 통계 조회 오류] $e');
      }

      // 프로필 정보 추출
      String name = '';
      String age = '';
      String address = '';
      String profileImage = '';

      if (senderType == 'user') {
        name = profileData['name'] ?? '';
        // 나이 계산 (생년월일에서)
        if (profileData['birthdate'] != null) {
          try {
            final birthDate = DateTime.parse(profileData['birthdate']);
            final now = DateTime.now();
            age = (now.year - birthDate.year).toString();
          } catch (e) {
            age = '';
          }
        }
        address = profileData['address'] ?? '';
        profileImage = profileData['user_image'] ?? '';
      } else if (senderType == 'corp') {
        name = profileData['business_name'] ?? '';
        age = ''; // 기업은 나이 정보 없음
        address = profileData['address'] ?? '';
        profileImage = profileData['corp_image'] ?? ''; // 기업 로고 presigned URL
      }

      // 이름 마스킹 처리 (성**)
      String maskedName = name;
      if (name.length > 1) {
        maskedName = name[0] + '*' * (name.length - 1);
      }

      // 주소 처리 (~구까지만)
      String localAddress = _extractLocalAddress(address);

      // ✅ 리뷰 항목 리스트 생성 (user가 받은 리뷰 = buyer 항목, corp가 받은 리뷰 = seller 항목)
      List<Map<String, dynamic>> reviewItems = [];
      final totalReviews = reviewStats['totalReviews'] ?? 0;

      if (senderType == 'user' && totalReviews > 0) {
        // 유저가 받은 리뷰 (기업이 작성) - buyer 항목
        if ((reviewStats['buyerKind'] ?? 0) > 0) {
          reviewItems.add({'label': '친절해요!', 'count': reviewStats['buyerKind']});
        }
        if ((reviewStats['buyerResponse'] ?? 0) > 0) {
          reviewItems.add({'label': '잇톡 응답이 빨라요!', 'count': reviewStats['buyerResponse']});
        }
        if ((reviewStats['buyerSkilled'] ?? 0) > 0) {
          reviewItems.add({'label': '일잘러에요!', 'count': reviewStats['buyerSkilled']});
        }
        if ((reviewStats['buyerPunctual'] ?? 0) > 0) {
          reviewItems.add({'label': '근무 시간을 잘 지켜요!', 'count': reviewStats['buyerPunctual']});
        }
        if ((reviewStats['buyerRehire'] ?? 0) > 0) {
          reviewItems.add({'label': '다음에도 일을 맡기고 싶어요!', 'count': reviewStats['buyerRehire']});
        }
      } else if (senderType == 'corp' && totalReviews > 0) {
        // 기업이 받은 리뷰 (유저가 작성) - seller 항목
        if ((reviewStats['sellerDetailed'] ?? 0) > 0) {
          reviewItems.add({'label': '해야할 일에 대해 자세히 설명해줬어요!', 'count': reviewStats['sellerDetailed']});
        }
        if ((reviewStats['sellerResponse'] ?? 0) > 0) {
          reviewItems.add({'label': '잇톡 응답이 빨라요!', 'count': reviewStats['sellerResponse']});
        }
        if ((reviewStats['sellerPayment'] ?? 0) > 0) {
          reviewItems.add({'label': '페이 지급이 빨라요!', 'count': reviewStats['sellerPayment']});
        }
        if ((reviewStats['sellerKind'] ?? 0) > 0) {
          reviewItems.add({'label': '친절해요!', 'count': reviewStats['sellerKind']});
        }
        if ((reviewStats['sellerTimekeeping'] ?? 0) > 0) {
          reviewItems.add({'label': '약속된 시간을 잘 지켜요!', 'count': reviewStats['sellerTimekeeping']});
        }
      }

      // msgbox.dart와 동일한 디자인으로 다이얼로그 표시
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: MediaQuery.of(context).size.width * 0.8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      offset: const Offset(0, 0),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 닫기 버튼 (우측 상단)
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 20,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 프로필 사진 (원형)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.grey[300],
                        backgroundImage: profileImage.isNotEmpty
                            ? NetworkImage(profileImage)
                            : null,
                        child: profileImage.isEmpty
                            ? Icon(
                                Icons.person,
                                size: 40,
                                color: Colors.grey[600],
                              )
                            : null,
                      ),
                    ),

                    // 이름
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Text(
                        maskedName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'NotoSansKR',
                          color: Colors.black,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),

                    // 나이 (사용자인 경우만)
                    if (senderType == 'user' && age.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Text(
                          '${age}세',
                          style: const TextStyle(
                            fontSize: 17,
                            fontFamily: 'NotoSansKR',
                            fontWeight: FontWeight.normal,
                            color: Colors.black87,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),

                    // 주소
                    if (localAddress.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        child: Text(
                          localAddress,
                          style: const TextStyle(
                            fontSize: 17,
                            fontFamily: 'NotoSansKR',
                            fontWeight: FontWeight.normal,
                            color: Colors.black87,
                            decoration: TextDecoration.none,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    // ✅ 리뷰 정보 섹션
                    if (totalReviews > 0) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Container(
                          width: double.infinity,
                          height: 1,
                          color: Colors.grey[300],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.star, size: 18, color: Colors.amber),
                            const SizedBox(width: 4),
                            Text(
                              '받은 리뷰 $totalReviews개',
                              style: const TextStyle(
                                fontSize: 14,
                                fontFamily: 'NotoSansKR',
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (reviewItems.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: reviewItems.take(3).map((item) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey[300]!,
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  '${item['label']} ${item['count']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ] else ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        child: Text(
                          '아직 받은 리뷰가 없어요',
                          style: TextStyle(
                            fontSize: 13,
                            fontFamily: 'NotoSansKR',
                            fontWeight: FontWeight.normal,
                            color: Colors.grey[500],
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],

                    // 거절/수락 버튼 (msgbox.dart와 동일한 스타일)
                    if (showButtons)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context, rootNavigator: true)
                                      .pop();
                                  // 거절 처리 로직
                                  _handleReject(senderId, senderType,
                                      jobPostId: jobPostId);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                ),
                                child: const Text(
                                  '거절',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context, rootNavigator: true)
                                      .pop();
                                  // 수락 처리 로직
                                  _handleAccept(senderId, senderType,
                                      jobPostId: jobPostId);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                ),
                                child: const Text(
                                  '수락',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!showButtons)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context, rootNavigator: true).pop();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                            ),
                            child: const Text(
                              '확인',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontFamily: 'NotoSansKR',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('프로필 정보 가져오기 오류: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('프로필 정보를 불러오는 중 오류가 발생했습니다.')),
      );
    }
  }

  // 거절 처리
  Future<void> _handleReject(String senderId, String senderType,
      {String? jobPostId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = widget.userId ?? prefs.getString('userId');
      final currentCorpId = widget.corpId ?? prefs.getString('corpId');

      if (currentUserId == null && currentCorpId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('사용자 정보를 찾을 수 없습니다.')),
        );
        return;
      }

      // 현재 사용자 타입과 상대방 타입에 따라 처리
      String currentUserType = '';
      String currentUserIdForApi = '';

      if (currentUserId != null && currentUserId.isNotEmpty) {
        currentUserType = 'user';
        currentUserIdForApi = currentUserId;
      } else if (currentCorpId != null && currentCorpId.isNotEmpty) {
        currentUserType = 'corp';
        currentUserIdForApi = currentCorpId;
      }

      // 거절 API 호출 (job_card 시스템)
      debugPrint('🔔 [거절 API 호출 시작]');
      debugPrint(
          '🔔 [요청 데이터] current_user_id: $currentUserIdForApi, current_user_type: $currentUserType, sender_id: $senderId, sender_type: $senderType, job_post_id: $jobPostId');

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/notifications/reject'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'current_user_id': currentUserIdForApi,
          'current_user_type': currentUserType,
          'sender_id': senderId,
          'sender_type': senderType,
          'job_post_id': jobPostId,
        }),
      );

      debugPrint('🔔 [거절 API 응답] statusCode: ${response.statusCode}');
      debugPrint('🔔 [거절 API 응답] body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('🔔 [거절 성공] data: $data');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('거절 처리되었습니다.')),
        );
        // 알림 목록 새로고침
        _fetchAlarms();
      } else {
        debugPrint(
            '🔔 [거절 API 오류] statusCode: ${response.statusCode}, body: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('거절 처리 중 오류가 발생했습니다. (${response.statusCode})')),
        );
      }
    } catch (e) {
      debugPrint('🔔 [거절 처리 예외] error: $e');
      debugPrint('🔔 [거절 처리 예외] stackTrace: ${StackTrace.current}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('거절 처리 중 오류가 발생했습니다: $e')),
      );
    }
  }

  // 수락 처리
  Future<void> _handleAccept(String senderId, String senderType,
      {String? jobPostId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = widget.userId ?? prefs.getString('userId');
      final currentCorpId = widget.corpId ?? prefs.getString('corpId');

      if (currentUserId == null && currentCorpId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('사용자 정보를 찾을 수 없습니다.')),
        );
        return;
      }

      // 현재 사용자 타입과 상대방 타입에 따라 처리
      String currentUserType = '';
      String currentUserIdForApi = '';

      if (currentUserId != null && currentUserId.isNotEmpty) {
        currentUserType = 'user';
        currentUserIdForApi = currentUserId;
      } else if (currentCorpId != null && currentCorpId.isNotEmpty) {
        currentUserType = 'corp';
        currentUserIdForApi = currentCorpId;
      }

      // 수락 API 호출 (job_card 시스템)
      debugPrint('🔔 [수락 API 호출 시작]');
      debugPrint(
          '🔔 [요청 데이터] current_user_id: $currentUserIdForApi, current_user_type: $currentUserType, sender_id: $senderId, sender_type: $senderType, job_post_id: $jobPostId');

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/notifications/accept'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'current_user_id': currentUserIdForApi,
          'current_user_type': currentUserType,
          'sender_id': senderId,
          'sender_type': senderType,
          'job_post_id': jobPostId,
        }),
      );

      debugPrint('🔔 [수락 API 응답] statusCode: ${response.statusCode}');
      debugPrint('🔔 [수락 API 응답] body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('🔔 [수락 성공] data: $data');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? '수락 처리되었습니다.')),
        );

        // 채팅방이 생성된 경우 채팅 페이지로 이동
        if (data['chat_room_id'] != null) {
          debugPrint('🔔 [채팅방 생성됨] chat_room_id: ${data['chat_room_id']}');

          // 서버 응답에서 채팅방 정보 추출
          final chatUserId = data['chat_user_id']?.toString() ?? '';
          final chatCorpId = data['chat_corp_id']?.toString() ?? '';

          debugPrint('🔔 [채팅방 이동] userId: $chatUserId, corpId: $chatCorpId');

          // chatUserId와 chatCorpId가 비어있지 않은지 확인
          if (chatUserId.isEmpty || chatCorpId.isEmpty) {
            debugPrint('❌ [채팅방 이동 실패] userId 또는 corpId가 비어있음');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('채팅방 정보를 불러올 수 없습니다.')),
            );
            return;
          }

          // 잠시 대기 후 채팅방으로 이동 (서버에서 채팅방이 완전히 생성될 시간을 줌)
          await Future.delayed(const Duration(milliseconds: 1500));

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailPage(
                userId: chatUserId,
                corpId: chatCorpId,
                currentUserType: widget.currentUserType,
              ),
            ),
          );
        }

        // 알림 목록 새로고침
        _fetchAlarms();
      } else if (response.statusCode == 400) {
        // ✅ 이미 수락된 지원자가 있는 경우
        final data = jsonDecode(response.body);
        debugPrint('🔔 [수락 API 오류] already_accepted: ${data['already_accepted']}');

        if (data['already_accepted'] == true) {
          // 팝업 표시
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                '알림',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: const Text(
                '이미 요청이 완료되었습니다.',
                style: TextStyle(fontSize: 16),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // 알림 목록 새로고침
                    _fetchAlarms();
                  },
                  child: const Text(
                    '확인',
                    style: TextStyle(
                      color: Color.fromARGB(255, 234, 179, 73),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? '수락 처리 중 오류가 발생했습니다.')),
          );
        }
      } else {
        debugPrint(
            '🔔 [수락 API 오류] statusCode: ${response.statusCode}, body: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('수락 처리 중 오류가 발생했습니다. (${response.statusCode})')),
        );
      }
    } catch (e) {
      debugPrint('🔔 [수락 처리 예외] error: $e');
      debugPrint('🔔 [수락 처리 예외] stackTrace: ${StackTrace.current}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('수락 처리 중 오류가 발생했습니다: $e')),
      );
    }
  }

  String formatKoreanDate(String input) {
    try {
      // UTC 시간으로 파싱 후 KST(UTC+9)로 변환
      final utcTime = DateTime.parse(input);
      final dt = utcTime.add(const Duration(hours: 9));
      final now = DateTime.now();
      final koreanWeekday = ['월', '화', '수', '목', '금', '토', '일'][dt.weekday - 1];
      final amPm = dt.hour < 12 ? '오전' : '오후';
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final showYear = dt.year != now.year;
      final yearPart = showYear ? '${dt.year % 100}년 ' : '';
      return '$yearPart${dt.month}월 ${dt.day}일(${koreanWeekday}) $amPm $hour시 $minute분';
    } catch (_) {
      return input;
    }
  }

  // 유저 카드로 이동 (기업이 유저를 볼 때)
  Future<void> _navigateToUserCard(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = widget.corpId ?? prefs.getString('corpId') ?? '';

      if (corpId.isEmpty) {
        debugPrint('🔔 [유저 카드 이동 오류] corpId가 없습니다.');
        return;
      }

      // ✅ 매칭 API를 사용하여 유저 데이터 가져오기 (찜/지원 상태 포함)
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/matching_corp_user?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> dataList = jsonDecode(response.body);

        // userId에 해당하는 유저 찾기
        final userData = dataList.firstWhere(
          (e) => e['userId']?.toString() == userId,
          orElse: () => null,
        );

        if (userData != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MatchUserCardFromCorp(
                userData: userData,
                matchScore: userData['matchScore'] ?? {},
                userId: userId,
                corpId: corpId,
                allUsers: List<Map<String, dynamic>>.from(dataList),
                currentIndex: dataList.indexWhere((e) => e['userId']?.toString() == userId),
                onLike: (liked) {},
                isLiked: userData['isLiked'] ?? false,
                summaryText: userData['summary'] ?? '',
                item: userData,
                adType: '',
                viewerId: corpId,
              ),
            ),
          );
        } else {
          // 매칭 목록에 없으면 기본 API로 조회
          debugPrint('🔔 [유저 카드] 매칭 목록에 없음, 기본 API 사용');
          final basicResponse = await http.get(
            Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/$userId'),
          );
          if (basicResponse.statusCode == 200) {
            final data = jsonDecode(basicResponse.body);
            if (data['success'] == true) {
              final basicUserData = data['data']['users'] ?? {};
              basicUserData['userId'] = userId; // userId 추가

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardFromCorp(
                    userData: basicUserData,
                    matchScore: {},
                    userId: userId,
                    corpId: corpId,
                    allUsers: [],
                    currentIndex: 0,
                    onLike: (liked) {},
                    isLiked: false,
                    summaryText: '',
                    item: basicUserData,
                    adType: '',
                    viewerId: corpId,
                  ),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('🔔 [유저 카드 이동 오류] $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카드를 불러오는데 실패했습니다.')),
      );
    }
  }

  // 기업 카드로 이동 (유저가 기업을 볼 때)
  Future<void> _navigateToCorpCard(String corpId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.userId ?? prefs.getString('userId') ?? '';

      if (userId.isEmpty) {
        debugPrint('🔔 [기업 카드 이동 오류] userId가 없습니다.');
        return;
      }

      // ✅ 매칭 API를 사용하여 기업 데이터 가져오기 (지원 상태 포함)
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/matching_user_corp?userId=$userId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> dataList = jsonDecode(response.body);

        // corpId에 해당하는 기업 찾기
        final corpData = dataList.firstWhere(
          (e) => e['corpId']?.toString() == corpId,
          orElse: () => null,
        );

        if (corpData != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MatchUserCardUnified(
                item: corpData,
                userId: userId,
                allCorps: List<Map<String, dynamic>>.from(dataList),
                currentIndex: dataList.indexWhere((e) => e['corpId']?.toString() == corpId),
                corpId: corpId,
                adType: '',
                matchScore: corpData['matchScore'],
              ),
            ),
          );
        } else {
          // 매칭 목록에 없으면 기본 API로 조회
          debugPrint('🔔 [기업 카드] 매칭 목록에 없음, 기본 API 사용');
          final basicResponse = await http.get(
            Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/$corpId'),
          );
          if (basicResponse.statusCode == 200) {
            final data = jsonDecode(basicResponse.body);
            if (data['success'] == true) {
              final basicCorpData = data['data']['users'] ?? {};
              basicCorpData['corpId'] = corpId; // corpId 추가

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MatchUserCardUnified(
                    item: basicCorpData,
                    userId: userId,
                    allCorps: [],
                    currentIndex: 0,
                    corpId: corpId,
                    adType: '',
                  ),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('🔔 [기업 카드 이동 오류] $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('카드를 불러오는데 실패했습니다.')),
      );
    }
  }

  // ✅ 직잡 히스토리 탭으로 이동 (하단 네비게이션 포함)
  void _navigateToJobHistory() {
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => MainContainer(
          currentUserType: widget.currentUserType,
          initialIndex: 2, // 직잡 탭 (인덱스 2)
          jobPostInitialTabIndex: 2, // 히스토리 서브탭 (인덱스 2)
        ),
      ),
      (route) => false, // 모든 이전 라우트 제거
    );
  }

  // ✅ 지원 상태 확인 API 호출 (이미 수락/거절 되었는지)
  Future<String?> _checkApplyStatus(String jobPostId, String applicantId, String applicantType) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/$jobPostId/apply_status?user_id=$applicantId&user_type=$applicantType'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['status']; // 'applied', 'accepted', 'rejected', null
        }
      }
    } catch (e) {
      debugPrint('🔔 [지원 상태 확인 오류] $e');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Scaffold 제거 - PageView 내부에서 사용되므로 직접 위젯 반환
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // ✅ 탭과 내용 사이 점선
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: DashedLine(),
          ),
          Expanded(child: _buildAlarmList()),
        ],
      ),
    );
  }

  Widget _buildAlarmList() {
    if (alarms.isEmpty) {
      return const Center(child: Text('알림이 없습니다.'));
    }

    alarms.sort((a, b) => b['created_at']!.compareTo(a['created_at']!));

    return ListView.builder(
      padding: EdgeInsets.zero, // ← 반드시 추가
      itemCount: alarms.length,
      itemBuilder: (context, index) {
        final alarm = alarms[index];
        return GestureDetector(
          behavior: HitTestBehavior.opaque, // ✅ 터치 영역 확장
          onTap: () async {
            debugPrint('🔔🔔🔔 [알림 터치] index: $index, alarm: ${alarm['message']}'); // ✅ 터치 로그

            // 중복 클릭 방지
            if (_isNavigating) {
              debugPrint('🔔 [중복 클릭 방지] 이미 처리 중입니다.');
              return;
            }

            _isNavigating = true;

            final alarmId = alarm['id'];
            final linkUrl = alarm['linkUrl'] ?? alarm['fallback'];
            final senderId = alarm['senderId'];
            final senderType = alarm['senderType'];

            // ✅ 알림 읽음 처리
            await http.patch(
              Uri.parse("${AppConfig.apiBaseUrl}/notifications/$alarmId/read"),
            );

            // ✅ 바텀 네비 빨간점 제거 콜백 호출
            widget.onNotificationRead?.call();

            // 채팅 상세 페이지로 이동하는 경우
            if (linkUrl != null &&
                linkUrl.toString().contains('/chat_detail')) {
              final uri = Uri.parse(linkUrl);
              final userId = uri.queryParameters['user_id'];
              final corpId = uri.queryParameters['corp_id'];

              if (userId != null && corpId != null) {
                if (!mounted) {
                  _isNavigating = false;
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailPage(
                      userId: userId,
                      corpId: corpId,
                      currentUserType: widget.currentUserType,
                    ),
                  ),
                ).then((_) {
                  _isNavigating = false; // 플래그 리셋
                  _checkUnreadChats(); // 자기 레드닷 갱신
                  widget.onUnreadChanged?.call(); // ✅ 상위 탭바 레드닷 갱신 요청
                  widget.onUnreadNotiChanged?.call(); // ✅ 알림 레드닷 갱신 요청
                });
                return; // ✅ 아래 프로필 다이얼로그 표시 막기
              }
            }

            // 알림 타입 확인
            final typeCode = alarm['type_code'] ?? '';

            // ✅ 페이 지급 확인/요청 알림인 경우 직잡 히스토리 탭으로 이동
            if (typeCode == 'payment_confirmed' || typeCode == 'payment_requested') {
              debugPrint('🔔 [페이 지급 알림 클릭] 직잡 히스토리 탭으로 이동, typeCode: $typeCode');
              _navigateToJobHistory();
              return;
            }

            // 수락 알림인 경우 채팅방으로 이동
            if (typeCode == 'job_accept') {
              debugPrint('🔔 [수락 알림 클릭] 채팅방으로 이동');

              // 알림 데이터에서 채팅방 정보 추출
              final chatRoomId = alarm['chat_room_id']?.toString();
              final chatUserId = alarm['chat_user_id']?.toString();
              final chatCorpId = alarm['chat_corp_id']?.toString();

              debugPrint(
                  '🔔 [채팅방 정보] chatRoomId: $chatRoomId, chatUserId: $chatUserId, chatCorpId: $chatCorpId');

              if (!mounted) {
                _isNavigating = false;
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatDetailPage(
                    userId: chatUserId ?? widget.userId ?? '',
                    corpId: chatCorpId ?? widget.corpId ?? '',
                    currentUserType: widget.currentUserType,
                  ),
                ),
              ).then((_) {
                _isNavigating = false; // 플래그 리셋
              });
              return;
            }

            // job_apply 알림 처리
            debugPrint(
                '🔔 [알림 클릭] typeCode: $typeCode, senderId: $senderId, senderType: $senderType');

            if (typeCode == 'job_apply') {
              final message = alarm['message'] ?? '';

              debugPrint('🔔 [job_apply 알림] message: $message');

              // 알림 데이터에서 job_post_id 추출
              String? jobPostId;

              // 1. link_url에서 job_post_id 추출 시도
              final linkUrlForApply = alarm['link_url'] ?? '';
              if (linkUrlForApply.contains('postId=')) {
                final match = RegExp(r'postId=(\d+)').firstMatch(linkUrlForApply);
                jobPostId = match?.group(1);
              }

              // 2. message에서 job_post_id 추출 시도
              if (jobPostId == null) {
                if (message.contains('job_post_id:')) {
                  final match =
                      RegExp(r'job_post_id:(\d+)').firstMatch(message);
                  jobPostId = match?.group(1);
                }
              }

              // 3. 알림 데이터에서 직접 추출 시도
              if (jobPostId == null) {
                jobPostId = alarm['job_post_id']?.toString();
              }

              debugPrint(
                  '🔔 [job_apply job_post_id 추출] linkUrl: $linkUrlForApply, jobPostId: $jobPostId');
              debugPrint(
                  '🔔 [job_apply 상대방 프로필] senderId: $senderId, senderType: $senderType');

              // ✅ 이미 수락/거절 되었는지 확인 (메시지 기반 + API 기반)
              if (message.contains('함께 하게되었어요') || message.contains('수락')) {
                debugPrint('🔔 [이미 수락된 알림] 직잡 히스토리 탭으로 이동');
                _navigateToJobHistory();
                return;
              }

              // ✅ 백엔드 API로 지원 상태 확인 (senderId=지원자, jobPostId=게시물)
              if (jobPostId != null && senderId != null && senderType != null) {
                final applyStatus = await _checkApplyStatus(jobPostId, senderId, senderType);
                debugPrint('🔔 [지원 상태 확인] status: $applyStatus');

                if (applyStatus == 'accepted' || applyStatus == 'rejected') {
                  // 이미 수락/거절된 경우 히스토리 탭으로 이동
                  debugPrint('🔔 [이미 처리된 지원] 직잡 히스토리 탭으로 이동 (status: $applyStatus)');
                  _navigateToJobHistory();
                  return;
                }
              }

              // 상대방 프로필 다이얼로그 표시 (거절/수락 버튼 포함)
              await _showProfileDialog(senderId, senderType,
                  jobPostId: jobPostId);
              _isNavigating = false; // 플래그 리셋
              return; // ✅ 아래 로직 실행 방지
            }

            // job_card 관련 알림인지 확인 (더 정확한 조건)
            final hasJobPostId = alarm['job_post_id'] != null;
            final hasPostIdInLink =
                (alarm['link_url'] ?? '').contains('postId=');
            final hasGameulInMessage = (alarm['message'] ?? '').contains('게시물');
            final hasJobPostIdInMessage =
                (alarm['message'] ?? '').contains('job_post_id:');

            final isJobCardNotification = typeCode == 'job_apply' &&
                (hasJobPostId ||
                    hasPostIdInLink ||
                    hasGameulInMessage ||
                    hasJobPostIdInMessage);

            debugPrint('🔔 [알림 구분] typeCode: $typeCode');
            debugPrint('🔔 [알림 구분] hasJobPostId: $hasJobPostId');
            debugPrint('🔔 [알림 구분] hasPostIdInLink: $hasPostIdInLink');
            debugPrint('🔔 [알림 구분] hasGameulInMessage: $hasGameulInMessage');
            debugPrint(
                '🔔 [알림 구분] hasJobPostIdInMessage: $hasJobPostIdInMessage');
            debugPrint(
                '🔔 [알림 구분] isJobCardNotification: $isJobCardNotification');

            if (isJobCardNotification) {
              // job_card 관련 알림: 프로필 다이얼로그 표시 (거절/수락 버튼 포함)
              debugPrint('🔔 [job_card 알림] 프로필 다이얼로그 표시 (거절/수락 버튼 포함)');

              // 알림 데이터에서 job_post_id 추출
              String? jobPostId;

              // 1. link_url에서 job_post_id 추출 시도
              final linkUrl = alarm['link_url'] ?? '';
              if (linkUrl.contains('postId=')) {
                final match = RegExp(r'postId=(\d+)').firstMatch(linkUrl);
                jobPostId = match?.group(1);
              }

              // 2. message에서 job_post_id 추출 시도
              if (jobPostId == null) {
                final message = alarm['message'] ?? '';
                if (message.contains('job_post_id:')) {
                  final match =
                      RegExp(r'job_post_id:(\d+)').firstMatch(message);
                  jobPostId = match?.group(1);
                }
              }

              // 3. 알림 데이터에서 직접 추출 시도
              if (jobPostId == null) {
                jobPostId = alarm['job_post_id']?.toString();
              }

              // 4. sender_id를 job_post_id로 사용 (fallback)
              if (jobPostId == null) {
                jobPostId = senderId;
              }

              debugPrint(
                  '🔔 [job_post_id 추출] linkUrl: $linkUrl, jobPostId: $jobPostId');
              debugPrint(
                  '🔔 [상대방 프로필] senderId: $senderId, senderType: $senderType');

              // 상대방 프로필 다이얼로그 표시 (거절/수락 버튼 포함)
              await _showProfileDialog(senderId, senderType,
                  jobPostId: jobPostId);
              _isNavigating = false; // 플래그 리셋
            } else if (senderId != null && senderType != null) {
              // ✅ 지원/찜 알림: match_card로 이동 (apply, corp_favorite 등)
              debugPrint('🔔 [지원/찜 알림] match_card로 이동, typeCode: $typeCode');

              // match_card로 이동
              if (senderType == 'user') {
                // 기업이 유저 카드를 봐야 함 - MatchUserCardFromCorp
                debugPrint('🔔 [apply/corp_favorite] 유저가 기업에 지원 → MatchUserCardFromCorp로 이동');

                // 유저 데이터를 가져와서 match_card로 이동
                await _navigateToUserCard(senderId);
                _isNavigating = false; // 플래그 리셋
              } else if (senderType == 'corp') {
                // 유저가 기업 카드를 봐야 함 - MatchUserCardUnified
                debugPrint('🔔 [apply/corp_favorite] 기업이 유저를 찜 → MatchUserCardUnified로 이동');

                // 기업 데이터를 가져와서 match_card로 이동
                await _navigateToCorpCard(senderId);
                _isNavigating = false; // 플래그 리셋
              }
            } else {
              debugPrint(
                  '⛔️ 알림 처리 불가: senderId=$senderId, senderType=$senderType, typeCode=$typeCode');
              _isNavigating = false; // 플래그 리셋
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.only(bottom: 0, top: 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color.fromARGB(255, 234, 179, 73),
                      radius: 20,
                      child: const Text(
                        '잇팅',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'NotoSansKR',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alarm['message'] ?? '',
                            style: TextStyle(
                              color: alarm['is_read'] == 1
                                  ? Colors.grey
                                  : Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            formatKoreanDate(alarm['created_at'] ?? ''),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 10),
                const SizedBox(
                  width: double.infinity,
                  child: DashedLine(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DashedLine extends StatelessWidget {
  final double height;
  final Color color;
  final double dashWidth;
  final double dashSpacing;

  const DashedLine({
    super.key,
    this.height = 1,
    this.color = const Color(0xFFCCCCCC),
    this.dashWidth = 4,
    this.dashSpacing = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color,
          dashWidth: dashWidth,
          dashSpacing: dashSpacing,
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpacing;

  _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashSpacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
