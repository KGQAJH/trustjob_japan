import 'package:flutter/material.dart';
import 'components/top_navigation_bar_nomal_form_info.dart';
import 'components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hrm_page.dart';
import 'option_page.dart';
import 'in_app_notic_and_event.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'SubscriptionPage.dart'; // ✅ 기업용 구독/충전 페이지
import 'SubscriptionPageUser.dart'; // ✅ 개인용 구독/충전 페이지
import 'package:image_picker/image_picker.dart'; // ✅ 이미지 선택 기능
import 'dart:io'; // ✅ File 사용

class MyInfoPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String corpName;
  final String profileImageUrl;
  final int coin;
  final String currentUserType;

  const MyInfoPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.corpName,
    required this.profileImageUrl,
    required this.coin,
    required this.currentUserType,
  });

  @override
  State<MyInfoPage> createState() => _MyInfoPageState();
}

class _MyInfoPageState extends State<MyInfoPage> {
  String? userId;
  String userName = '';
  String companyName = '';
  bool isLoading = true;
  String userImageUrl = ''; // ← 프로필 이미지 URL 저장용
  int _viewCount = 0; // ✅ '내 프로필 조회' 실시간 카운트
  int _coin = 0; // ✅ 잔여 코인(서버에서 동기화)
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

  /// ✅ 기업 계정일 때 서버에서 잔여 코인 조회
  Future<void> _fetchCorpCoin() async {
    if (widget.currentUserType != 'corp') return;
    final cid = (widget.corpId).toString().trim();
    if (cid.isEmpty || cid == '0') {
      debugPrint('🟥 [MyInfoPage] corpId 비어있음 → 코인 조회 스킵');
      return;
    }
    try {
      final url = Uri.parse(
        'https://api.itlab.io.kr/purchase/corp/total_balance?corp_id=$cid',
      );
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parsed =
            int.tryParse('${data['balance'] ?? 0}') ?? 0; // 문자열/숫자 모두 대응
        if (!mounted) return;
        setState(() => _coin = parsed);
        debugPrint('🟢 [MyInfoPage] 코인 동기화=_coin=$_coin');
      } else {
        debugPrint(
            '🟥 [MyInfoPage] 코인 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      debugPrint('🟥 [MyInfoPage] 코인 조회 예외: $e');
    }
  }

  /// ✅ 개인 계정일 때 서버에서 잔여 코인 조회
  Future<void> _fetchUserCoin() async {
    if (widget.currentUserType != 'user') return;
    final cid = (widget.userId).toString().trim();
    if (cid.isEmpty || cid == '0') {
      debugPrint('🟥 [MyInfoPage] userId 비어있음 → 코인 조회 스킵');
      return;
    }
    try {
      final url = Uri.parse(
        'https://api.itlab.io.kr/purchase/user/total_balance?user_id=$cid',
      );
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parsed =
            int.tryParse('${data['balance'] ?? 0}') ?? 0; // 문자열/숫자 모두 대응
        if (!mounted) return;
        setState(() => _coin = parsed);
        debugPrint('🟢 [MyInfoPage] 코인 동기화=_coin=$_coin');
      } else {
        debugPrint(
            '🟥 [MyInfoPage] 코인 조회 실패 status=${res.statusCode} body=${res.body}');
      }
    } catch (e) {
      debugPrint('🟥 [MyInfoPage] 코인 조회 예외: $e');
    }
  }

  /// ✅ 잔여 코인 '+' 클릭 시: 계정 타입에 따라 해당 결제/구독 페이지로 이동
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
          'https://api.itlab.io.kr/InquireUser/count?user_id=${widget.userId}');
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
          Uri.parse('https://api.itlab.io.kr/InquireCorp/count?corp_id=$cid');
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
          'https://api.itlab.io.kr/favorites_corp/count/user?user_id=${widget.userId}');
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
          'https://api.itlab.io.kr/user_apply/count/corp?corp_id=$cid');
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
          Uri.parse('https://api.itlab.io.kr/InquireCorp/${widget.corpId}'),
        );
        final json = jsonDecode(res.body);
        final userData = json['data']['users']; // ✅ userData 정의 필요
        userName = json['data']['users']['business_name'] ?? '';
        companyName = ''; // 기업은 업체명 미표시
        userImageUrl = userData['corp_image'] ?? ''; // ✅ 여기 추가
      } else {
        final profileRes = await http.get(
          Uri.parse(
              'https://api.itlab.io.kr/hrm/employees/user/${widget.userId}/profile'),
        );

        if (profileRes.statusCode == 200) {
          final profileJson = jsonDecode(profileRes.body);
          final corpId = profileJson['corpId']?.toString() ?? '';
          userName = profileJson['employee']['userName'] ?? '이름없음';

          // 🔹 유저 이미지 조회
          final userRes = await http.get(
            Uri.parse('https://api.itlab.io.kr/InquireUser/${widget.userId}'),
          );
          if (userRes.statusCode == 200) {
            final userJson = jsonDecode(userRes.body);
            userImageUrl = userJson['data']['users']['user_image'] ?? '';
          }

          // 🔹 소속 회사명 조회
          if (corpId.isNotEmpty) {
            final corpRes = await http.get(
              Uri.parse('https://api.itlab.io.kr/hrm/corp/$corpId/info'),
            );

            if (corpRes.statusCode == 200) {
              final corpJson = jsonDecode(corpRes.body);
              companyName = corpJson['corp']['business_name'] ?? '';
            }
          }
        }
      }
    } catch (e) {
      print('🟥 유저 정보 조회 실패: $e');
    }

    // ✅ 유저 정보 로딩 후, 프로필 조회수도 함께 갱신
    await _fetchProfileViewCount();
    await _fetchProfileViewCountCorp();
    await _fetchCorpCoin(); // ✅ 코인도 서버에서 최신값으로
    await _fetchUserCoin(); // ✅ 코인도 서버에서 최신값으로
    await _fetchUserLikeCount(); // ✅ 유저가 받은 찜 개수
    await _fetchCorpApplyCount(); // ✅ 기업이 받은 지원 개수

    setState(() {
      isLoading = false;
    });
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
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    _scrollController.addListener(_handleScroll);
    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60; // top padding + title area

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
                            Navigator.of(context)
                                .pushNamed('/profile_user', arguments: {
                              'userId': widget.userId.toString(),
                              'currentUserType': widget.currentUserType,
                            });
                          } else if (widget.currentUserType == 'corp' &&
                              widget.corpId.isNotEmpty) {
                            Navigator.of(context)
                                .pushNamed('/profile_corp', arguments: {
                              'corpId': widget.corpId,
                            });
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
                          // ✅ 준비중 팝업 표시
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
                                  '아직은 준비중입니다',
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

                          // ========== 사용 안함: 기존 HRM 연동 로직 ==========
                          // final prefs = await SharedPreferences.getInstance();
                          // final uid = prefs.getString('userId') ?? '';
                          // final cid = prefs.getString('corpId') ?? '';
                          //
                          // if (uid.isEmpty && cid.isEmpty) {
                          //   ScaffoldMessenger.of(context).showSnackBar(
                          //     const SnackBar(content: Text("로그인 정보가 없습니다.")),
                          //   );
                          //   return;
                          // }
                          //
                          // String? affiliationCode;
                          //
                          // if (cid.isNotEmpty) {
                          //   // ✅ 기업 로그인 시, 회사 ID 그대로 사용
                          //   print("📡 기업 로그인 - corpId 그대로 사용");
                          //   affiliationCode = cid;
                          // } else {
                          //   // ✅ 개인 로그인 시, HRM 소속 회사 ID 조회
                          //   print("📡 개인 로그인 - HRM 프로필 조회 시작");
                          //   final res = await http.get(
                          //     Uri.parse(
                          //         'https://api.itlab.io.kr/hrm/employees/user/$uid/profile'),
                          //   );
                          //
                          //   if (res.statusCode != 200) {
                          //     print("🟥 HRM 프로필 조회 실패 - status ${res.statusCode}");
                          //     ScaffoldMessenger.of(context).showSnackBar(
                          //       const SnackBar(content: Text("소속 조회에 실패했습니다.")),
                          //     );
                          //     return;
                          //   }
                          //
                          //   final json = jsonDecode(res.body);
                          //   print("📄 HRM 응답: $json");
                          //   affiliationCode = json['corpId'];
                          // }
                          //
                          // // ✅ affiliationCode 최종 확인
                          // print("🟢 최종 affiliationCode: $affiliationCode");
                          //
                          // if (affiliationCode == null ||
                          //     affiliationCode.toString().isEmpty) {
                          //   ScaffoldMessenger.of(context).showSnackBar(
                          //     const SnackBar(
                          //         content: Text("소속된 업체가 없어 HRM에 접근할 수 없습니다.")),
                          //   );
                          //   return;
                          // }
                          //
                          // // 👉 HRM 이동
                          // Navigator.of(context).push(
                          //   PageRouteBuilder(
                          //     pageBuilder: (_, __, ___) =>
                          //         const HrmPage(key: ValueKey("hrm_page")),
                          //     settings: RouteSettings(
                          //       name: '/hrm_page',
                          //       arguments: {
                          //         'userId': uid,
                          //         'corpId': affiliationCode,
                          //       },
                          //     ),
                          //     transitionsBuilder: (_, animation, __, child) =>
                          //         FadeTransition(opacity: animation, child: child),
                          //     transitionDuration: const Duration(milliseconds: 200),
                          //   ),
                          // );
                          // ========== 사용 안함 끝 ==========
                        }),
                        buildDivider(),

                        /// 🔸 공지사항 버튼 (비활성)
                        _buildMenuItem(
                            context,
                            'assets/icon_img/info/info_speaker.svg',
                            '공지사항/이벤트',
                            '사-잇의 중요한 소식을 확인할 수 있어요!', onTap: () async {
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
                        Colors.black.withOpacity(0.15),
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
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: 'MY',
        currentUserType: widget.currentUserType,
      ),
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
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(60, 0, 0, 0),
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
                      const Text(
                        '내 프로필 조회',
                        style: TextStyle(
                          color: Color(0xFF9D9D9D),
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
                        style: const TextStyle(
                          color: Color(0xFF9D9D9D),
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

          /// ✅ 코인 영역
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Row(
              children: [
                const Text(
                  '잔여 씨앗 수량',
                  style: TextStyle(
                    color: Color(0xFF9D9D9D),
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

  /// ✅ 프로필 이미지 선택 다이얼로그
  Future<void> _showImageSourceDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('프로필 사진 선택'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('카메라로 촬영'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndUploadImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('갤러리에서 선택'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAndUploadImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// ✅ 이미지 선택 및 업로드
  Future<void> _pickAndUploadImage(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) {
        // 사용자가 취소한 경우
        return;
      }

      // 로딩 표시
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이미지 업로드 중...')),
      );

      // 서버에 업로드
      final success = await _uploadProfileImage(File(image.path));

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('프로필 사진이 업데이트되었습니다.')),
        );
        // 프로필 정보 새로고침
        await fetchUserInfo();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('이미지 업로드에 실패했습니다.')),
        );
      }
    } catch (e) {
      debugPrint('이미지 선택 오류: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 선택 중 오류가 발생했습니다: $e')),
      );
    }
  }

  /// ✅ 프로필 이미지 서버 업로드
  Future<bool> _uploadProfileImage(File imageFile) async {
    try {
      final String uploadUrl;
      final Map<String, String> fields = {};

      if (widget.currentUserType == 'corp') {
        uploadUrl = 'https://api.itlab.io.kr/upload/corp_profile_image';
        fields['corp_id'] = widget.corpId;
      } else {
        uploadUrl = 'https://api.itlab.io.kr/upload/user_profile_image';
        fields['user_id'] = widget.userId;
      }

      var request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      request.fields.addAll(fields);
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('업로드 시간이 초과되었습니다.');
        },
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        debugPrint('프로필 이미지 업로드 성공: $responseData');
        return true;
      } else {
        debugPrint('프로필 이미지 업로드 실패: ${response.statusCode} ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('프로필 이미지 업로드 오류: $e');
      return false;
    }
  }

  Widget _profileInfoBox({
    required String userName,
    required String companyName,
  }) {
    return Column(
      children: [
        Stack(
          children: [
            // 프로필 이미지
            userImageUrl.isNotEmpty
                ? CircleAvatar(
                    radius: 60,
                    backgroundImage: NetworkImage(userImageUrl),
                    backgroundColor: const Color(0xFFC2C2C2),
                  )
                : const CircleAvatar(
                    radius: 60,
                    backgroundColor: Color(0xFFC2C2C2),
                    child: Icon(Icons.person, size: 48, color: Colors.white),
                  ),
            // 카메라 아이콘 버튼 (오른쪽 하단)
            Positioned(
              right: 0,
              bottom: 0,
              child: GestureDetector(
                onTap: _showImageSourceDialog,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE0E0E0), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 20,
                    color: Color(0xFF666666),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (companyName.trim().isNotEmpty)
          Text(
            companyName,
            style: const TextStyle(
              color: Color(0xFF9D9D9D),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        if (companyName.trim().isNotEmpty) const SizedBox(height: 6),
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
                    style: const TextStyle(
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
                      color: Color(0xFF9D9D9D),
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
