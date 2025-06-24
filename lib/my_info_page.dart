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
  



  @override
  void initState() {
    super.initState();
      print('✅ [MyInfoPage] userId: ${widget.userId}');
      print('✅ [MyInfoPage] corpId: ${widget.corpId}');
      print('✅ [MyInfoPage] currentUserType: ${widget.currentUserType}');

    fetchUserInfo();
  }

  Future<void> fetchUserInfo() async {
    try {
      if (widget.currentUserType == 'corp') {
        final res = await http.get(
          Uri.parse('http://43.203.226.194:3000/InquireCorp/${widget.corpId}'),
        );
        final json = jsonDecode(res.body);
        final userData = json['data']['users']; // ✅ userData 정의 필요
        userName = json['data']['users']['business_name'] ?? '';
        companyName = ''; // 기업은 업체명 미표시
        userImageUrl = userData['corp_image'] ?? ''; // ✅ 여기 추가
      } else {
        final profileRes = await http.get(
          Uri.parse('http://43.203.226.194:3000/hrm/employees/user/${widget.userId}/profile'),
        );

        if (profileRes.statusCode == 200) {
          final profileJson = jsonDecode(profileRes.body);
          final corpId = profileJson['corpId']?.toString() ?? '';
          userName = profileJson['employee']['userName'] ?? '이름없음';

          // 🔹 유저 이미지 조회
          final userRes = await http.get(
            Uri.parse('http://43.203.226.194:3000/InquireUser/${widget.userId}'),
          );
          if (userRes.statusCode == 200) {
            final userJson = jsonDecode(userRes.body);
            userImageUrl = userJson['data']['users']['user_image'] ?? '';
          }

          // 🔹 소속 회사명 조회
          if (corpId.isNotEmpty) {
            final corpRes = await http.get(
              Uri.parse('http://43.203.226.194:3000/hrm/corp/$corpId/info'),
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

    setState(() {
      isLoading = false;
    });
  }


  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const FixedBar(),
          TopNavigationBarNomalFormInfo(
            title: 'MY',
            currentUserType: widget.currentUserType,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 30),
                  _profileInfoBox(userName: userName, companyName: companyName),
                  const SizedBox(height: 24),
                  _profileStatsAndCoinBox(
                    viewCount: 0,
                    likeCount: 0,
                    coin: widget.coin,
                  ),
                  const SizedBox(height: 24),
                  _buildMenuItem(
                    context,
                    'assets/icon_img/info/info_pen.svg',
                    '프로필',
                    '프로필을 수정하고 매칭률을 높혀보세요!',
                    onTap: () async {
                      debugPrint("🟡 프로필 버튼 클릭 → userId: ${widget.userId} / corpId: ${widget.corpId} / type: ${widget.currentUserType}");

                      if (widget.currentUserType == 'user' && widget.userId.isNotEmpty) {
                        Navigator.of(context).pushNamed('/profile_user', arguments: {
                          'userId': widget.userId,
                        });
                      } else if (widget.currentUserType == 'corp' && widget.corpId.isNotEmpty) {
                        Navigator.of(context).pushNamed('/profile_corp', arguments: {
                          'corpId': widget.corpId,
                        });
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("로그인 정보가 올바르지 않습니다.")),
                        );
                      }
                    }
                  ),
                  buildDivider(),

                  /// 🔸 내 업체 버튼
                  _buildMenuItem(
                    context,
                    'assets/icon_img/info/info_market.svg',
                    '내 업체',
                    '우리 업체 직원들의 스케쥴 관리를 한번에!',
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      final uid = prefs.getString('userId') ?? '';
                      final cid = prefs.getString('corpId') ?? '';

                      if (uid.isEmpty && cid.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("로그인 정보가 없습니다.")),
                        );
                        return;
                      }

                      String? affiliationCode;

                      if (cid.isNotEmpty) {
                        // ✅ 기업 로그인 시, 회사 ID 그대로 사용
                        print("📡 기업 로그인 - corpId 그대로 사용");
                        affiliationCode = cid;
                      } else {
                        // ✅ 개인 로그인 시, HRM 소속 회사 ID 조회
                        print("📡 개인 로그인 - HRM 프로필 조회 시작");
                        final res = await http.get(
                          Uri.parse('http://43.203.226.194:3000/hrm/employees/user/$uid/profile'),
                        );

                        if (res.statusCode != 200) {
                          print("🟥 HRM 프로필 조회 실패 - status ${res.statusCode}");
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("소속 조회에 실패했습니다.")),
                          );
                          return;
                        }

                        final json = jsonDecode(res.body);
                        print("📄 HRM 응답: $json");
                        affiliationCode = json['corpId'];
                      }

                      // ✅ affiliationCode 최종 확인
                      print("🟢 최종 affiliationCode: $affiliationCode");

                      if (affiliationCode == null || affiliationCode.toString().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("소속된 업체가 없어 HRM에 접근할 수 없습니다.")),
                        );
                        return;
                      }

                      // 👉 HRM 이동
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => const HrmPage(key: ValueKey("hrm_page")),
                          settings: RouteSettings(
                            name: '/hrm_page',
                            arguments: {
                              'userId': uid,
                              'corpId': affiliationCode,
                            },
                          ),
                          transitionsBuilder: (_, animation, __, child) =>
                              FadeTransition(opacity: animation, child: child),
                          transitionDuration: const Duration(milliseconds: 200),
                        ),
                      );
                    }
                  ),
                  buildDivider(),

                      /// 🔸 공지사항 버튼 (비활성)
                      _buildMenuItem(
                        context,
                        'assets/icon_img/info/info_speaker.svg',
                        '공지사항/이벤트',
                        '잡팅의 중요한 소식을 확인할 수 있어요!',
                        onTap: () async { 
                          final prefs = await SharedPreferences.getInstance();

                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) => InAppNoticAndEvent(
                                key: const ValueKey("notic_and_event"),
                                currentUserType: widget.currentUserType, // ✅ 누락된 인자 추가
                              ),
                              settings: RouteSettings(
                                name: '/notic_and_event',
                                arguments: {
                                  'currentUserType': widget.currentUserType, // ✅ arguments에도 포함
                                },
                              ),
                            ),
                          );
                        }
                      ),
                      buildDivider(),

                      /// 🔸 설정 버튼 (비활성)
                      _buildMenuItem(
                        context,
                        'assets/icon_img/info/info_option.svg',
                        '설정',
                        '모든 설정들을 바꿀 수 있어요!',
                        onTap: () async { 
                          final prefs = await SharedPreferences.getInstance();
                          final String? userId = prefs.getString('userId');
                          final String? corpId = prefs.getString('corpId');

                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) => OptionPage(
                                key: const ValueKey("option_page"),
                                userId: userId ?? '',
                                corpId: corpId ?? '',
                                currentUserType: widget.currentUserType, // ✅ 누락된 인자 추가
                              ),
                              settings: RouteSettings(
                                name: '/option_page',
                                arguments: {
                                  'userId': userId,
                                  'corpId': corpId,
                                  'currentUserType': widget.currentUserType, // ✅ arguments에도 포함
                                },
                              ),
                            ),
                          );
                        }
                      ),
                  const SizedBox(height: 30),
                ],
              ),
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

  String formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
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

              /// ▶ 내가 받은 좋아요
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
                      const Text(
                        '내가 받은 좋아요',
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
                  '잔여 코인 수량',
                  style: TextStyle(
                    color: Color(0xFF9D9D9D),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icon_img/info/info_coin.svg',
                      width: 20,
                      height: 20,
                    ),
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
                    const Text(
                      '+',
                      style: TextStyle(
                        color: Color(0xFF7851A9),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
        if (companyName.trim().isNotEmpty)
          const SizedBox(height: 6),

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



class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
