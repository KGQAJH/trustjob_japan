import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/maching_card/user/match_card_all_list.dart';
import 'package:trustjob/maching_card/corp/match_card_all_list_corp.dart';
import 'package:trustjob/search_main_page.dart'; // 검색 메인 페이지
import 'package:trustjob/jicjob/job_post_list.dart';
import 'package:trustjob/comunity/communication_tab_page.dart';
import 'package:trustjob/option/my_info_page.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'widgets/skeleton_loading.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

/// 바텀 네비게이션바를 고정하고 콘텐츠만 슬라이드 애니메이션으로 전환하는 메인 컨테이너
class MainContainer extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final int initialIndex; // 초기 선택 인덱스 (0: 데일리, 1: 서치, 2: 직잡, 3: 잇톡, 4: MY)
  final int jobPostInitialTabIndex; // 직잡 탭 내 초기 서브탭 인덱스 (0: 도와드림, 1: 함께해요, 2: 히스토리)

  const MainContainer({
    Key? key,
    required this.currentUserType,
    this.initialIndex = 0,
    this.jobPostInitialTabIndex = 0,
  }) : super(key: key);

  @override
  _MainContainerState createState() => _MainContainerState();
}

class _MainContainerState extends State<MainContainer>
    with TickerProviderStateMixin {
  late int _currentIndex;
  String? _userId;
  String? _corpId;
  bool _isLoading = true;

  // ✅ 잇톡 탭 빨간점 상태
  bool _hasUnreadNotification = false;
  bool _hasUnreadChat = false;

  // Lottie 애니메이션 컨트롤러
  late AnimationController _lottieController;
  bool _isLottieAnimating = false;

  // 네비게이션 아이콘 크기 애니메이션 컨트롤러들
  late List<AnimationController> _iconScaleControllers;
  late List<Animation<double>> _iconScaleAnimations;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    // Lottie 애니메이션 컨트롤러 초기화
    _lottieController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2), // 애니메이션 길이에 맞게 조정
    );

    // 네비게이션 아이콘 크기 애니메이션 컨트롤러들 초기화
    _iconScaleControllers = List.generate(
      5,
      (index) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 200),
      ),
    );

    _iconScaleAnimations = _iconScaleControllers
        .map((controller) => Tween<double>(begin: 1.0, end: 1.5)
            .animate(CurvedAnimation(
              parent: controller,
              curve: Curves.easeOut,
              reverseCurve: Curves.easeIn,
            )))
        .toList();

    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('userId');
      _corpId = prefs.getString('corpId');
      _isLoading = false;
    });
    // ✅ 읽지 않은 알림/채팅 상태 체크
    _checkUnreadStatus();
  }

  // ✅ 읽지 않은 알림/채팅 상태 체크
  Future<void> _checkUnreadStatus() async {
    final targetId = widget.currentUserType == 'user' ? _userId : _corpId;
    if (targetId == null || targetId.isEmpty) return;

    try {
      // 1. 읽지 않은 알림 체크
      final notifParam = widget.currentUserType == 'user'
          ? 'user_id=$targetId'
          : 'corp_id=$targetId';
      final notifUrl =
          Uri.parse("${AppConfig.apiBaseUrl}/notifications?$notifParam");
      final notifResponse = await http.get(notifUrl);

      bool hasUnreadNotif = false;
      if (notifResponse.statusCode == 200) {
        final notifData = json.decode(notifResponse.body);
        if (notifData['success'] == true) {
          final notifications = notifData['notifications'] as List;
          hasUnreadNotif = notifications.any((n) {
            final isRead = n['is_read'];
            return isRead == 0 || isRead == false;
          });
        }
      }

      // 2. 읽지 않은 채팅 체크
      final chatUrl = widget.currentUserType == 'user'
          ? Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms/user?userId=$targetId')
          : Uri.parse('${AppConfig.apiBaseUrl}/chat_rooms?corpId=$targetId');

      final chatResponse = await http.get(chatUrl);

      bool hasUnreadChat = false;
      if (chatResponse.statusCode == 200) {
        final chatData = json.decode(chatResponse.body);
        if (chatData['success'] == true) {
          final chatRooms = chatData['chatRooms'] as List;
          final totalUnread = chatRooms.fold<int>(0, (sum, room) {
            final unreadCount = room['unread_count'];
            return sum + (unreadCount is int ? unreadCount : 0);
          });
          hasUnreadChat = totalUnread > 0;
        }
      }

      if (mounted) {
        setState(() {
          _hasUnreadNotification = hasUnreadNotif;
          _hasUnreadChat = hasUnreadChat;
        });
      }
    } catch (e) {
      debugPrint('[MainContainer] 읽지 않은 상태 체크 오류: $e');
    }
  }

  // ✅ 알림 읽음 처리 콜백 (NotiPage에서 호출)
  void _onNotificationRead() {
    setState(() {
      _hasUnreadNotification = false;
    });
  }

  // ✅ 채팅 읽음 처리 콜백 (ChatMainPage에서 호출)
  void _onChatRead() {
    setState(() {
      _hasUnreadChat = false;
    });
  }

  void _onNavItemTapped(int index) {
    if (_currentIndex == index) return; // 같은 메뉴 클릭 시 무시
    if (_isLottieAnimating && index == 0) return; // 애니메이션 실행 중 데일리 탭 클릭 무시

    // 네비게이션 아이콘 크기 애니메이션 (서치, 직잡, 잇톡, MY만)
    if (index >= 1 && index <= 4) {
      _iconScaleControllers[index].forward().then((_) {
        _iconScaleControllers[index].reverse();
      });
    }

    setState(() {
      _currentIndex = index;
    });
    
    // 데일리 탭 클릭 시마다 Lottie 애니메이션 1회 실행
    if (index == 0) {
      _playLottieAnimation();
    }
  }
  
  void _playLottieAnimation() {
    // 애니메이션 실행 중이면 무시
    if (_isLottieAnimating) return;
    
    setState(() {
      _isLottieAnimating = true;
    });
    
    // 애니메이션을 처음부터 다시 시작
    _lottieController.reset();
    _lottieController.forward().then((_) {
      // 마지막 프레임에 멈추기 (value를 1.0으로 고정)
      _lottieController.value = 1.0;
      setState(() {
        _isLottieAnimating = false;
      });
    });
  }

  Widget _getCurrentPage() {
    if (_isLoading) {
      return const SkeletonLoading(
        type: SkeletonType.card,
        showIndicator: true,
      );
    }

    final id = widget.currentUserType == 'user' ? _userId : _corpId;

    if (id == null || id.isEmpty) {
      // 로그인 정보가 없으면 로그인 페이지로 이동
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/login');
      });
      return const SkeletonLoading(
        type: SkeletonType.card,
        showIndicator: true,
      );
    }

    // ✅ 각 페이지를 로드하되, showBottomNav: false로 바텀바 숨김
    Widget page;
    switch (_currentIndex) {
      case 0: // 데일리
        page = widget.currentUserType == 'corp'
            ? MatchCardAllListCorp(
                title: "데일리",
                corpId: id,
                showBottomNav: false, // ✅ MainContainer의 바텀바 사용
              )
            : MatchCardAllList(
                title: "데일리",
                userId: id,
                currentUserType: 'user',
                showBottomNav: false, // ✅ MainContainer의 바텀바 사용
              );
        break;

      case 1: // 서치
        page = SearchMainPage(
          currentUserType: widget.currentUserType,
          initialTabIndex: 0,
          showBottomNav: false, // MainContainer의 바텀바 사용
        );
        break;

      case 2: // 직잡
        page = JobPostListPage(
          currentUserType: widget.currentUserType,
          showBottomNav: false, // ✅ MainContainer의 바텀바 사용
          initialTabIndex: widget.jobPostInitialTabIndex, // ✅ 서브탭 인덱스 전달
        );
        break;

      case 3: // 잇톡
        page = CommunicationHubPage(
          userId: _userId ?? '',
          corpId: _corpId ?? '',
          currentUserType: widget.currentUserType,
          showBottomNav: false, // ✅ MainContainer의 바텀바 사용
          onNotificationRead: _onNotificationRead, // ✅ 알림 읽음 콜백
          onChatRead: _onChatRead, // ✅ 채팅 읽음 콜백
        );
        break;

      case 4: // MY
        page = MyInfoPage(
          userId: widget.currentUserType == 'user' ? id : '',
          corpId: widget.currentUserType == 'corp' ? id : '',
          corpName: '',
          profileImageUrl: '',
          coin: 0,
          currentUserType: widget.currentUserType,
          showBottomNav: false, // ✅ MainContainer의 바텀바 사용
        );
        break;

      default:
        return const Center(child: Text('알 수 없는 페이지'));
    }

    // ✅ showBottomNav: false로 각 페이지의 바텀바가 숨겨져 있으므로 그대로 반환
    return page;
  }

  @override
  void dispose() {
    _lottieController.dispose();
    for (var controller in _iconScaleControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 바텀 네비게이션바 높이 계산 (SafeArea 패딩 포함)
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final navBarHeight = 60.0 + bottomPadding;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 콘텐츠 영역 (애니메이션 적용) - 바텀바 영역만큼 하단 패딩
          Positioned.fill(
            child: Padding(
              padding:
                  EdgeInsets.only(bottom: navBarHeight), // ✅ 바텀바 높이만큼 하단 패딩
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  // 왼쪽에서 오른쪽으로 슬라이드
                  final offsetAnimation = Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeInOut,
                  ));

                  return SlideTransition(
                    position: offsetAnimation,
                    child: child,
                  );
                },
                child: Container(
                  key: ValueKey<int>(_currentIndex), // 페이지가 바뀔 때마다 애니메이션 트리거
                  child: _getCurrentPage(),
                ),
              ),
            ),
          ),

          // 바텀 네비게이션바 (고정) - 항상 최상단에 표시
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomNavigationBar(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    const List<String> labels = ['데일리', '서치', '직잡', '잇톡', 'MY'];
    const List<String> iconPaths = [
      'assets/icon_img/navigation/nv_card.svg',
      'assets/icon_img/navigation/nv_map.svg',
      'assets/icon_img/navigation/nv_gicjob.svg',
      'assets/icon_img/navigation/nv_noti_and_chat.svg',
      'assets/icon_img/navigation/nv_my.svg',
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color.fromARGB(77, 234, 179, 73),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB(77, 234, 179, 73),
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false, // 상단은 SafeArea 적용 안 함
        child: Container(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(5, (index) {
              final isSelected = _currentIndex == index;
              final isDailyTab = index == 0;
              
              return GestureDetector(
                onTap: () => _onNavItemTapped(index),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 데일리 탭인 경우 Lottie 애니메이션 표시
                    if (isDailyTab)
                      SizedBox(
                        width: 25,
                        height: 25,
                        child: isSelected && _isLottieAnimating
                            ? Lottie.asset(
                                'assets/lottie/nv_card.json',
                                controller: _lottieController,
                                width: 25,
                                height: 25,
                                fit: BoxFit.contain,
                                repeat: false,
                              )
                            : SvgPicture.asset(
                                iconPaths[index],
                                width: 25,
                                height: 25,
                                colorFilter: ColorFilter.mode(
                                  isSelected
                                      ? Color.fromARGB(255, 234, 179, 73)
                                      : Colors.grey,
                                  BlendMode.srcIn,
                                ),
                              ),
                      )
                    else
                      // 다른 탭들은 크기 애니메이션 적용
                      AnimatedBuilder(
                        animation: _iconScaleAnimations[index],
                        builder: (context, child) {
                          // ✅ 잇톡 탭(index 3)은 빨간점 표시
                          final isIttokTab = index == 3;
                          final showBadge = isIttokTab &&
                              (_hasUnreadNotification || _hasUnreadChat);

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Transform.scale(
                                scale: _iconScaleAnimations[index].value,
                                child: SvgPicture.asset(
                                  iconPaths[index],
                                  width: 25,
                                  height: 25,
                                  colorFilter: ColorFilter.mode(
                                    isSelected
                                        ? Color.fromARGB(255, 234, 179, 73)
                                        : Colors.grey,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              // ✅ 빨간점 표시
                              if (showBadge)
                                Positioned(
                                  right: -3,
                                  top: -3,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 4),
                    Text(
                      labels[index],
                      style: TextStyle(
                        color: isSelected
                            ? Color.fromARGB(255, 234, 179, 73)
                            : Colors.grey,
                        fontSize: 12,
                        fontFamily: 'NotoSansKR',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
