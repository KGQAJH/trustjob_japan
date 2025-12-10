import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../components/top_navigation_bar_nomal_form_info.dart';
import '../components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'option_page.dart';
import '../services/in_app_notic_and_event.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../cash/SubscriptionPage.dart'; // ✅ 기업용 구독/충전 페이지
import '../cash/SubscriptionPageUser.dart'; // ✅ 개인용 구독/충전 페이지
import '../my_profile/user/profile_user.dart'; // ✅ 프로필 페이지
import '../my_profile/corp/profile_corp.dart'; // ✅ 기업 프로필 페이지
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class MyInfoPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String corpName;
  final String profileImageUrl;
  final int coin;
  final String currentUserType;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  const MyInfoPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.corpName,
    required this.profileImageUrl,
    required this.coin,
    required this.currentUserType,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  });

  @override
  State<MyInfoPage> createState() => _MyInfoPageState();
}

class _MyInfoPageState extends State<MyInfoPage> {
  String? userId;
  String userName = '';
  String companyName = '';
  String userImageUrl = ''; // ← 프로필 이미지 URL 저장용
  bool _imageLoadFailed = false; // 이미지 로딩 실패 여부
  int _viewCount = 0; // ✅ '내 프로필 조회' 실시간 카운트
  int _coin = 0; // ✅ 잔여 씨앗(서버에서 동기화)
  int _likeCount = 0; // ✅ '내가 받은 찜' 카운트

  @override
  void initState() {
    super.initState();
    print('✅ [MyInfoPage] userId: ${widget.userId}');
    print('✅ [MyInfoPage] corpId: ${widget.corpId}');
    print('✅ [MyInfoPage] currentUserType: ${widget.currentUserType}');
    _coin = widget.coin; // 화면 진입 즉시 기존 값(전달 값) 먼저 표시

    fetchUserInfo();
  }

  /// ✅ 기업 계정일 때 서버에서 잔여 씨앗 조회
  Future<void> _fetchCorpCoin() async {
    if (widget.currentUserType != 'corp') return;
    final cid = (widget.corpId).toString().trim();
    if (cid.isEmpty || cid == '0') {
      debugPrint('🟥 [MyInfoPage] corpId 비어있음 → 씨앗 조회 스킵');
      return;
    }
    try {
      final url = Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/corp/total_balance?corp_id=$cid',
      );
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parsed =
            int.tryParse('${data['balance'] ?? 0}') ?? 0; // 문자열/숫자 모두 대응
        if (!mounted) return;
        setState(() => _coin = parsed);
        debugPrint('🟢 [MyInfoPage] 씨앗 동기화=_coin=$_coin');
      } else {
        debugPrint(
            '🟥 [MyInfoPage] 씨앗 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      debugPrint('🟥 [MyInfoPage] 씨앗 조회 예외: $e');
    }
  }

  /// ✅ 개인 계정일 때 서버에서 잔여 씨앗 조회
  Future<void> _fetchUserCoin() async {
    if (widget.currentUserType != 'user') return;
    final cid = (widget.userId).toString().trim();
    if (cid.isEmpty || cid == '0') {
      debugPrint('🟥 [MyInfoPage] userId 비어있음 → 씨앗 조회 스킵');
      return;
    }
    try {
      final url = Uri.parse(
        '${AppConfig.apiBaseUrl}/purchase/user/total_balance?user_id=$cid',
      );
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parsed =
            int.tryParse('${data['balance'] ?? 0}') ?? 0; // 문자열/숫자 모두 대응
        if (!mounted) return;
        setState(() => _coin = parsed);
        debugPrint('🟢 [MyInfoPage] 씨앗 동기화=_coin=$_coin');
      } else {
        debugPrint(
            '🟥 [MyInfoPage] 씨앗 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      debugPrint('🟥 [MyInfoPage] 씨앗 조회 예외: $e');
    }
  }

  /// ✅ 잔여 씨앗 '+' 클릭 시: 계정 타입에 따라 해당 결제/구독 페이지로 이동
  void _openSubscription() {
    final isCorp = (widget.currentUserType == 'corp');
    if (isCorp) {
      // 기업 계정 → SubscriptionPage
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SubscriptionPage(
            userId: widget.userId,
            corpId: widget.corpId,
            currentUserType: widget.currentUserType,
            // 선택: SubscriptionPage에 initialCoin 파라미터가 있다면 즉시 표시용으로 전달
            initialCoin: widget.coin,
          ),
        ),
      );
    } else {
      // 개인 계정 → SubscriptionPageUser
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SubscriptionPageUser(
            userId: widget.userId,
            corpId: widget.corpId,
            currentUserType: widget.currentUserType,
          ),
        ),
      );
    }
  }

  /// ✅ '내 프로필 조회' 카운트 가져오기 (개인 계정일 때만)
  Future<void> _fetchProfileViewCount() async {
    if (widget.currentUserType != 'user') return;
    if (widget.userId.isEmpty) return;
    try {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/InquireUser/count?user_id=${widget.userId}');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        // ✅ ① /InquireCorp/count → { view_count: N } 형태
        // ✅ ② /InquireCorp/:id   → { data: { users: { profile_view_count: N }}} 형태도 대응
        final dynamic vcRaw = (json is Map && json.containsKey('view_count'))
            ? json['view_count']
            : (json is Map
                ? (json['data']?['users']?['profile_view_count'])
                : null);
        final int parsed = (vcRaw is int)
            ? vcRaw
            : int.tryParse(vcRaw?.toString() ?? '0') ?? 0;
        if (!mounted) return;
        setState(() => _viewCount = parsed);
        print('🟢 프로필 조회수 = $_viewCount');
      } else {
        print('🟥 프로필 조회수 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      print('🟥 프로필 조회수 조회 에러: $e');
    }
  }

  /// ✅ '내 프로필 조회' 카운트 가져오기 (기업 계정일 때만)
  Future<void> _fetchProfileViewCountCorp() async {
    if (widget.currentUserType != 'corp') return;

    // corpId 유효성 체크 (int/String 어떤 타입이든 문자열로 안전 변환)
    final String cid = (widget.corpId ?? '').toString().trim();
    if (cid.isEmpty || cid == '0') {
      print('🟥 corpId 비어있음: ${widget.corpId}');
      return;
    }
    try {
      final url =
          Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/count?corp_id=$cid');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        // ① 기본: { success:true, view_count: N }
        // ② 백엔드가 상세 응답을 줄 때: { data: { company: { profile_view_count: N }}}
        final dynamic vcRaw = (json is Map && json.containsKey('view_count'))
            ? json['view_count']
            : (json is Map
                ? (json['data']?['company']?['profile_view_count'])
                : null);
        final int parsed = (vcRaw is int)
            ? vcRaw
            : int.tryParse(vcRaw?.toString() ?? '0') ?? 0;
        if (!mounted) return;
        setState(() => _viewCount = parsed);
        print('🟢 프로필 조회수 = $_viewCount');
      } else {
        print('🟥 프로필 조회수 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      print('🟥 프로필 조회수 조회 에러: $e');
    }
  }

  /// ✅ 유저가 받은 찜 개수 가져오기 (기업이 유저를 찜한 수)
  Future<void> _fetchUserLikeCount() async {
    if (widget.currentUserType != 'user') return;
    if (widget.userId.isEmpty) return;
    try {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/favorites_corp/count/user?user_id=${widget.userId}');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final int count = int.tryParse(json['count']?.toString() ?? '0') ?? 0;
        if (!mounted) return;
        setState(() => _likeCount = count);
        print('🟢 유저 받은 찜 개수 = $_likeCount');
      } else {
        print('🟥 유저 받은 찜 개수 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      print('🟥 유저 받은 찜 개수 조회 에러: $e');
    }
  }

  /// ✅ 기업이 받은 지원 개수 가져오기 (유저가 기업에 지원한 수)
  Future<void> _fetchCorpApplyCount() async {
    if (widget.currentUserType != 'corp') return;
    final String cid = (widget.corpId ?? '').toString().trim();
    if (cid.isEmpty || cid == '0') return;
    try {
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/user_apply/count/corp?corp_id=$cid');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        final int count = int.tryParse(json['count']?.toString() ?? '0') ?? 0;
        if (!mounted) return;
        setState(() => _likeCount = count);
        print('🟢 기업 받은 지원 개수 = $_likeCount');
      } else {
        print('🟥 기업 받은 지원 개수 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      print('🟥 기업 받은 지원 개수 조회 에러: $e');
    }
  }

  Future<void> fetchUserInfo() async {
    try {
      if (widget.currentUserType == 'corp') {
        final res = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/${widget.corpId}'),
        );
        final json = jsonDecode(res.body);
        final userData = json['data']['users']; // ✅ userData 정의 필요
        userName = json['data']['users']['business_name'] ?? '';
        companyName = ''; // 기업은 업체명 미표시
        userImageUrl = userData['corp_image'] ?? ''; // ✅ 여기 추가
      } else {
        // 🔹 유저 이미지 조회
        try {
          final userRes = await http
              .get(
                Uri.parse(
                    '${AppConfig.apiBaseUrl}/InquireUser/${widget.userId}'),
              )
              .timeout(const Duration(seconds: 10)); // 타임아웃 추가

          if (userRes.statusCode == 200) {
            final userJson = jsonDecode(userRes.body);
            print('🟢 API 응답: ${userJson.toString()}');

            if (userJson['success'] == true &&
                userJson['data'] != null &&
                userJson['data']['users'] != null) {
              final users = userJson['data']['users'];
              userName = users['name'] ?? users['user_name'] ?? '이름없음';

              // user_image가 null이거나 빈 문자열인지 확인
              final imageUrl = users['user_image'];
              final newImageUrl =
                  (imageUrl != null && imageUrl.toString().trim().isNotEmpty)
                      ? imageUrl.toString().trim()
                      : '';

              print(
                  '🟢 프로필 이미지 URL: ${newImageUrl.isNotEmpty ? newImageUrl : "없음"}');
              print('🟢 사용자 이름: $userName');

              if (mounted) {
                setState(() {
                  userImageUrl = newImageUrl;
                  _imageLoadFailed = false; // 이미지 URL이 있으면 실패 플래그 리셋
                });
              }
            } else {
              print(
                  '🟥 API 응답 구조 오류: success=${userJson['success']}, data=${userJson['data']}');
              if (mounted) {
                setState(() {
                  userImageUrl = '';
                });
              }
            }
          } else {
            print(
                '🟥 API 호출 실패: statusCode=${userRes.statusCode}, body=${userRes.body}');
            if (mounted) {
              setState(() {
                userImageUrl = '';
              });
            }
          }
        } catch (e, stackTrace) {
          print('🟥 유저 이미지 조회 실패: $e');
          print('🟥 스택 트레이스: $stackTrace');
          if (mounted) {
            setState(() {
              userImageUrl = '';
            });
          }
        }
        // HRM 관련 항목 숨김 - companyName은 빈 문자열로 유지
        companyName = '';
      }
    } catch (e) {
      print('🟥 유저 정보 조회 실패: $e');
    }

    // ✅ 유저 정보 로딩 후, 프로필 조회수도 함께 갱신
    await _fetchProfileViewCount();
    await _fetchProfileViewCountCorp();
    await _fetchCorpCoin(); // ✅ 씨앗도 서버에서 최신값으로
    await _fetchUserCoin(); // ✅ 씨앗도 서버에서 최신값으로
    await _fetchUserLikeCount(); // ✅ 유저가 받은 찜 개수
    await _fetchCorpApplyCount(); // ✅ 기업이 받은 지원 개수
  }

  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  void _handleScroll() {
    if (_scrollController.hasClients) {
      final bool scrolled = _scrollController.offset > 10;
      if (scrolled != _isScrolled) {
        setState(() {
          _isScrolled = scrolled;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _scrollController.addListener(_handleScroll);
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 스크롤 컨텐츠
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        _profileInfoBox(
                            userName: userName, companyName: companyName),
                        const SizedBox(height: 24),
                        _profileStatsAndCoinBox(
                          viewCount: _viewCount, // ✅ 실제 조회수 반영
                          likeCount: _likeCount, // ✅ 실제 찜/지원 개수 반영
                          coin: _coin,
                        ),
                        const SizedBox(height: 24),
                        _buildMenuItem(
                            context,
                            'assets/icon_img/info/info_pen.svg',
                            '프로필',
                            '프로필을 수정하고 매칭률을 높혀보세요!', onTap: () async {
                          debugPrint(
                              "🟡 프로필 버튼 클릭 → userId: ${widget.userId} / corpId: ${widget.corpId} / type: ${widget.currentUserType}");

                          if (widget.currentUserType == 'user' &&
                              widget.userId.isNotEmpty) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => UserProfile(
                                  userId: widget.userId.toString(),
                                  currentUserType: widget.currentUserType,
                                ),
                              ),
                            );
                          } else if (widget.currentUserType == 'corp' &&
                              widget.corpId.isNotEmpty) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => CorpProfile(
                                  corpId: widget.corpId,
                                ),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text("로그인 정보가 올바르지 않습니다.")),
                            );
                          }
                        }),
                        buildDivider(),

                        /// 🔸 내 업체 버튼
                        _buildMenuItem(
                            context,
                            'assets/icon_img/info/info_market.svg',
                            '내 업체',
                            '우리 업체 직원들의 스케쥴 관리를 한번에!', onTap: () {
                          // ✅ 접근 불가 팝업 표시
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                title: const Text(
                                  '알림',
                                  style: TextStyle(
                                    fontFamily: 'NotoSansKR',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                content: const Text(
                                  '현재 접근이 불가능합니다',
                                  style: TextStyle(
                                    fontFamily: 'NotoSansKR',
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                    },
                                    child: const Text(
                                      '확인',
                                      style: TextStyle(
                                        fontFamily: 'NotoSansKR',
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }),
                        buildDivider(),

                        /// 🔸 공지사항 버튼 (비활성)
                        _buildMenuItem(
                            context,
                            'assets/icon_img/info/info_speaker.svg',
                            '공지사항/이벤트',
                            '사잇의 중요한 소식을 확인할 수 있어요!', onTap: () async {
                          final prefs = await SharedPreferences.getInstance();

                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) => InAppNoticAndEvent(
                                key: const ValueKey("notic_and_event"),
                                currentUserType:
                                    widget.currentUserType, // ✅ 누락된 인자 추가
                              ),
                              settings: RouteSettings(
                                name: '/notic_and_event',
                                arguments: {
                                  'currentUserType': widget
                                      .currentUserType, // ✅ arguments에도 포함
                                },
                              ),
                            ),
                          );
                        }),
                        buildDivider(),

                        /// 🔸 설정 버튼 (비활성)
                        _buildMenuItem(
                            context,
                            'assets/icon_img/info/info_option.svg',
                            '설정',
                            '모든 설정들을 바꿀 수 있어요!', onTap: () async {
                          final prefs = await SharedPreferences.getInstance();
                          final String? userId = prefs.getString('userId');
                          final String? corpId = prefs.getString('corpId');

                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) => OptionPage(
                                key: const ValueKey("option_page"),
                                userId: userId ?? '',
                                corpId: corpId ?? '',
                                currentUserType:
                                    widget.currentUserType, // ✅ 누락된 인자 추가
                              ),
                              settings: RouteSettings(
                                name: '/option_page',
                                arguments: {
                                  'userId': userId,
                                  'corpId': corpId,
                                  'currentUserType': widget
                                      .currentUserType, // ✅ arguments에도 포함
                                },
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormInfo(
              title: 'MY',
              currentUserType: widget.currentUserType,
              isScrolled: _isScrolled,
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBarWidget(
              selectedMenu: 'MY',
              currentUserType: widget.currentUserType,
            )
          : null, // ✅ MainContainer에서 사용 시 바텀바 숨김
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String formatNumber(int number) {
    return number.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})(?!\d))'),
          (match) => '${match[1]},',
        );
  }

  Widget buildDivider() {
    return const Divider(
      thickness: 0.5,
      height: 1,
      color: Color(0xFFE0E0E0),
      indent: 20,
      endIndent: 20,
    );
  }

  Widget _profileStatsAndCoinBox({
    required int viewCount,
    required int likeCount,
    required int coin,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 0),
          ),
        ],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// ✅ 프로필/좋아요 영역
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              /// ▶ 내 프로필 조회
              Column(
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icon_img/info/info_view.svg',
                        width: 20,
                        height: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '내 프로필 조회',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatNumber(viewCount)}회',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              /// ▶ 내가 받은 좋아요 / 지원한 이력서
              Column(
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icon_img/info/info_like.svg',
                        width: 20,
                        height: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.currentUserType == 'corp'
                            ? '지원받은 이력서'
                            : '내가 받은 찜',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatNumber(likeCount)}개',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(thickness: 0.5, height: 1, color: Color(0xFFE0E0E0)),
          const SizedBox(height: 16),

          /// ✅ 씨앗 영역
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Row(
              children: [
                Text(
                  '잔여 씨앗 수량',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    const SizedBox(width: 8),
                    Text(
                      '${formatNumber(coin)}개',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _openSubscription, // 원래 쓰던 콜백으로 교체
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Colors.red, width: 0.8),
                        ),
                        child:
                            const Icon(Icons.add, size: 16, color: Colors.red),
                      ),
                    )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileInfoBox({
    required String userName,
    required String companyName,
  }) {
    return Column(
      children: [
        // 프로필 이미지
        (userImageUrl.isNotEmpty && !_imageLoadFailed)
            ? CircleAvatar(
                radius: 60,
                backgroundImage: NetworkImage(userImageUrl),
                backgroundColor: const Color(0xFFC2C2C2),
                onBackgroundImageError: (exception, stackTrace) {
                  // 이미지 로딩 실패 시 기본 아이콘으로 fallback
                  print('🟥 프로필 이미지 로딩 실패: $exception');
                  if (mounted) {
                    setState(() {
                      _imageLoadFailed = true;
                    });
                  }
                },
                child: _imageLoadFailed
                    ? const Icon(Icons.person, size: 48, color: Colors.white)
                    : null,
              )
            : const CircleAvatar(
                radius: 60,
                backgroundColor: Color(0xFFC2C2C2),
                child: Icon(Icons.person, size: 48, color: Colors.white),
              ),
        const SizedBox(height: 12),
        // HRM 관련 항목 숨김 - 소속 업체명 표시 제거
        Text(
          userName,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    String svgAssetPath,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap, // 눌렀을 때만 실행
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(12),
        color: Colors.transparent, // 👉 터치 인식 보장
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 245, 245, 245),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: SvgPicture.asset(
                svgAssetPath,
                width: 24,
                height: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
