import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/bottom_nv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../components/popup/option_tcu.dart';
import '../components/popup/option_open_source.dart';
import '../components/popup/option_itLAB_information.dart';
import 'change_password_page.dart'; // ★ 추가
import '../components/popup/msgbox_delete.dart';
import '../components/popup/msgbox_cardhide.dart';
import '../questions_page.dart';
import '../services/alarm_onoff.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class OptionPage extends StatefulWidget {
  final String userId;
  final String corpId;
  final String currentUserType;
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부

  const OptionPage({
    super.key,
    required this.userId,
    required this.corpId,
    required this.currentUserType,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
  });

  @override
  State<OptionPage> createState() => _OptionPageState();
}

class _OptionPageState extends State<OptionPage> {
  String? userId;
  String userName = '';
  String companyName = '';
  bool isLoading = true;
  String userImageUrl = ''; // ← 프로필 이미지 URL 저장용

  /// 0=공개, 1=숨김, null=로딩 전
  int? _profileHidden;
  bool _loadingHidden = false;

  // ───────────────────────────────
  // 유저/기업 공용: 현재 숨김 상태 조회
  // ───────────────────────────────
  int _asHiddenInt(Object? v) {
    if (v == null) return 0;
    if (v is bool) return v ? 1 : 0;
    if (v is num) return v.toInt() == 1 ? 1 : 0;
    return v.toString().trim() == '1' ? 1 : 0;
  }

  Future<String?> _getIdFromPrefs(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(key);
    if (s != null && s.trim().isNotEmpty) return s.trim();
    final i = prefs.getInt(key);
    if (i != null) return i.toString();
    return null;
  }

  Future<void> _loadProfileHidden() async {
    setState(() => _loadingHidden = true);
    try {
      // 현재 화면/위젯에서 구분 (예: 'user' | 'corp')
      final bool isCorp = (widget.currentUserType == 'corp');
      final String? id = await _getIdFromPrefs(isCorp ? 'corpId' : 'userId');
      if (id == null) {
        _profileHidden = 0;
      } else {
        final uri = Uri.parse(
          '${AppConfig.apiBaseUrl}/cardhide/self_visibility'
          '?actorType=${isCorp ? 'corp' : 'user'}&id=$id',
        );
        final res = await http.get(uri);
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          // { ok:true, hidden: 0|1 }
          _profileHidden = _asHiddenInt(data['hidden']);
        } else {
          _profileHidden = 0; // 실패 시 기본 공개
        }
      }
    } catch (_) {
      _profileHidden = 0;
    } finally {
      if (mounted) setState(() => _loadingHidden = false);
    }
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
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _loadProfileHidden();

    // 🔹 기존 initState의 로깅 코드
    setState(() {
      isLoading = false;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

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
                        const SizedBox(height: 10),
                        _buildMenuItem(
                          context,
                          '알림',
                          '사잇의 모든 알림 수신을 허용/거부할 수 있어요!',
                          titleColor: Colors.black, // 원하는 색상 지정
                          onTap: () {
                            // ➡ 문의하기 페이지로 이동
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AlarmOnoff(
                                  userId: widget.userId,
                                  currentUserType: '',
                                ),
                              ),
                            );
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '문의하기',
                          '사잇의 도움이 필요하면 언제든지!',
                          titleColor: Colors.black, // 원하는 색상 지정
                          onTap: () {
                            // ➡ 문의하기 페이지로 이동
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuestionsPage(
                                  userId: widget.userId,
                                ),
                              ),
                            );
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '서비스 이용약관',
                          '꼭! 상세히 확인해보세요!',
                          titleColor: Colors.black,
                          onTap: () {
                            showTermsModal(context); // ← 팝업 띄우기 함수 호출
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '오픈소스',
                          '사잇 내 모든 오픈소스에 대한 저작권 안내',
                          titleColor: Colors.black, // 원하는 색상 지정
                          onTap: () {
                            showSourceModal(context);
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '기업정보',
                          'itLAB 기업정보',
                          titleColor: Colors.black, // 원하는 색상 지정
                          onTap: () {
                            itLABInformation(context);
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          (widget.currentUserType == 'corp')
                              ? '업체 카드 숨기기'
                              : '카드 숨기기',
                          _loadingHidden
                              ? '상태 확인 중...'
                              : ((_profileHidden ?? 0) == 1
                                  ? (widget.currentUserType == 'corp'
                                      ? '현재 업체 카드가 숨김 상태입니다.'
                                      : '현재 숨김 상태입니다.')
                                  : (widget.currentUserType == 'corp'
                                      ? '업체 카드를 숨길 수 있어요!'
                                      : '나의 카드를 숨길 수가 있어요!')),
                          titleColor: Colors.black,
                          onTap: _loadingHidden
                              ? null
                              : () async {
                                  final result = await showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (_) => MsgBoxCardHide(
                                      actorType:
                                          (widget.currentUserType == 'corp')
                                              ? 'corp'
                                              : 'user',
                                      userId: '', // 내부에서 SharedPreferences로 보강
                                      corpId: '', // 내부에서 SharedPreferences로 보강
                                      // 서버에서 로드한 최신 상태를 그대로 전달 → 팝업이 "숨기기/해제" 정확히 분기
                                      isHidden: (_profileHidden ?? 0) == 1,
                                    ),
                                  );
                                  if (result is Map &&
                                      result['changed'] == true) {
                                    final bool hiddenNow =
                                        result['hidden'] == true;
                                    setState(() {
                                      _profileHidden =
                                          hiddenNow ? 1 : 0; // 결과 즉시 반영
                                    });
                                  }
                                },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '비밀번호 변경',
                          '6개월 주기로 변경하는걸 추천드려요!',
                          titleColor: Colors.black, // 원하는 색상 지정

                          onTap: () async {
                            final prefs = await SharedPreferences.getInstance();
                            final uid =
                                prefs.getString('userId') ?? widget.userId;

                            // SNS 로그인 유저인지 확인
                            bool isSnsLogin = false;
                            try {
                              final response = await http.get(
                                Uri.parse(
                                    '${AppConfig.apiBaseUrl}/auth/check-sns-login/$uid'),
                              );

                              if (response.statusCode == 200) {
                                final data = jsonDecode(response.body);
                                isSnsLogin = data['isSnsLogin'] == true;
                              }
                            } catch (e) {
                              // SNS 로그인 확인 실패 시 일반 유저로 간주
                              isSnsLogin = false;
                            }

                            if (!mounted) return;

                            if (isSnsLogin) {
                              // SNS 로그인 유저인 경우 팝업 표시
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('비밀번호 변경 불가'),
                                  content: const Text(
                                      'SNS 로그인 고객은 비밀번호 변경을 사용하실 수 없습니다.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('확인'),
                                    ),
                                  ],
                                ),
                              );
                            } else {
                              // 일반 로그인 유저인 경우 비밀번호 변경 페이지로 이동
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ChangePasswordPage(userId: uid),
                                ),
                              );
                            }
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '회원탈퇴',
                          '언제든지 다시 볼 그날까지 기다릴게요!',
                          titleColor: Colors.black,
                          onTap: () {
                            final bool isCorp =
                                (widget.currentUserType == 'corp');

                            showDialog(
                              context: context,
                              barrierDismissible: true,
                              builder: (context) => MsgBoxDelete(
                                userId: widget.userId,
                                // 개인 계정에서만 필요하면 아래 줄 유지, 없다면 지우세요.
                                // onLogout: isCorp ? null : _handleLogout,
                                corpGuideMode: isCorp, // ✅ 기업 안내 모드 ON
                                guideTitle: '안내', // (GUI 동일, 텍스트만)
                                guideMessage: '업체 회원님의 경우 문의사항을 이용해 주세요',
                              ),
                            );
                          },
                        ),
                        buildDivider(),
                        _buildMenuItem(
                          context,
                          '로그아웃',
                          '활성화된 계정을 로그아웃할 수 있어요!',
                          titleColor: Colors.red,
                          onTap: () async {
                            final prefs = await SharedPreferences.getInstance();
                            final userId = prefs.getString('userId');
                            final corpId = prefs.getString('corpId');
                            final fcmToken = prefs.getString('fcm_token');

                            // ✅ FCM 토큰 해제 API 호출
                            try {
                              final targetType = userId != null ? 'user' : 'corp';
                              final targetId = userId ?? corpId;
                              if (targetId != null) {
                                await http.post(
                                  Uri.parse('${AppConfig.apiBaseUrl}/fcm_token/unregister'),
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode({
                                    'target_type': targetType,
                                    'target_id': targetId,
                                    'token': fcmToken,
                                  }),
                                );
                              }
                            } catch (e) {
                              // FCM 토큰 해제 실패해도 로그아웃 진행
                            }

                            await prefs.remove('userId');
                            await prefs.remove('corpId');
                            Navigator.pushReplacementNamed(context, "/login");
                          },
                        ),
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
            child: TopNavigationBarNomalForm(
              title: '설정',
              onBack: () => Navigator.pop(context),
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

  Widget buildDivider() {
    return const Divider(
      thickness: 0.5,
      height: 1,
      color: Color(0xFFE0E0E0),
      indent: 20,
      endIndent: 20,
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    String title,
    String subtitle, {
    Color titleColor = Colors.black, // ✅ title 색상 지정 가능
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(12),
        color: Colors.transparent, // 👉 터치 인식 보장
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: titleColor, // ✅ 적용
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
