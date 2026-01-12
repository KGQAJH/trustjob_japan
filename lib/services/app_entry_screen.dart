import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import '../login.dart';
import '../maching_card/user/match_card_all_list.dart';
import '../maching_card/corp/match_card_all_list_corp.dart';
import '../ads/full_overlay_ads.dart';
import '../input_data/user/0_upload_shape.dart'; // ✅ 추가: 이미지 등록 페이지
import '../input_data/user/1_input_school.dart'; // ✅ 추가: 학력 입력 페이지
import '../input_data/user/2_input_career.dart'; // ✅ 추가: 경력 입력 페이지 (UserCareerInput)
import '../input_data/user/3_select_job_category.dart'; // ✅ 추가: 근무위치/업종 선택 페이지
import '../input_data/user/4_select_work_type.dart'; // ✅ 추가: 근무형태 선택 페이지
import '../input_data/user/5_select_personality.dart'; // ✅ 추가: 키워드 입력 페이지
import '../input_data/user/6_input_self_introduce.dart'; // ✅ 추가: 자기소개 입력 페이지
import '../input_data/corp/0_upload_shape.dart'; // ✅ 추가: 기업 이미지 등록 페이지
import '../input_data/corp/1_select_info.dart'; // ✅ 추가: 기업 정보 입력 페이지
import '../input_data/corp/2_select_future_and_mood.dart'; // ✅ 추가: 기업 카테고리 선택 페이지
import '../input_data/corp/3_input_self_comment.dart'; // ✅ 추가: 기업 소개 입력 페이지
import '../input_data/corp/4_select_target_info.dart'; // ✅ 추가: 기업 타겟 설정 페이지
import '../input_data/corp/5_select_job_opening_info.dart'; // ✅ 추가: 기업 타겟 설정 2 페이지
import '../input_data/corp/6_select_target_type.dart'; // ✅ 추가: 기업 키워드 입력 페이지
import '../input_data/corp/7_select_target_personality.dart'; // ✅ 추가: 기업 키워드 3 페이지
import '../main_container.dart'; // ✅ 추가: 데일리 탭 이동
import '../my_profile/user/profile_user.dart'; // ✅ 유저 프로필 페이지
import '../my_profile/corp/profile_corp.dart'; // ✅ 기업 프로필 페이지
// ✅ 추가: 서버 모니터, 권한/로그인 팝업들
import '../services/server_monitor.dart';
// ✅ 추가: 정보 누락 체크 및 팝업
import '../services/input_data_checker.dart';
import '../components/popup/input_data_missing_popup.dart';
// import '../components/popup/popup_login.dart'; // 사용 안 함
import '../ads/ads_repository.dart';
import 'proposal_notification_service.dart';
import 'socket_service.dart'; // ✅ 글로벌 Socket.io 서비스
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class AppEntryScreen extends StatefulWidget {
  final bool showAdOnEnter;
  const AppEntryScreen({super.key, this.showAdOnEnter = false});

  @override
  _AppEntryScreenState createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool? isLoggedIn;
  Widget? _targetScreen; // 미리 준비된 화면
  bool _updateRequired = false; // 업데이트 필요 여부
  bool _needsProfilePopup = false; // ✅ 프로필 미입력 팝업 필요 여부
  bool _needsOptionalProfilePopup = false; // ✅ 선택 프로필 미완료 팝업 필요 여부
  String _userType = ''; // ✅ 'user' 또는 'corp'
  String _userId = ''; // ✅ 유저 ID
  String _corpId = ''; // ✅ 기업 ID

  @override
  void initState() {
    super.initState();

    // ✅ 앱 실행 시 글로벌 Socket.io 연결 (동시접속자 추적용)
    SocketService().initialize();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // ✅ 서버 버전 체크 (먼저 실행 - 426 에러 시 업데이트 화면 표시)
      final versionOk = await _checkServerVersion();
      if (!versionOk) {
        // 업데이트 필요 - 더 이상 진행하지 않음
        return;
      }

      // ✅ 기존 버전 체크 (CloudFront JSON)
      await _checkVersion();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('event_popup_active', false);

      // ① 패널 광고 이미지 프리패치 (SVG/PNG 모두)
      await AdsRepository.I.prefetchOnAppStart(context);

      // ✅ 최초 실행 시 권한/로그인 안내 팝업
      await _checkFirstRunAndShowPermissionPopups();

      // ✅ 서버 모니터링 시작 (전역 네비게이터 기반)
      ServerMonitor().startMonitoring();

      // ✅ 스플래시 단계에서 모든 데이터 로딩 완료 (화면은 미리 준비만)
      await _prepareTargetScreen();

      if (!mounted) return;

      // ✅ 자동 로그인 시 정보 누락 체크 및 팝업 표시
      await _checkInputDataMissing();

      // ✅ 로딩 완료 후 광고 표시
      if (widget.showAdOnEnter && await OverlayFullAdsHelper.shouldShow()) {
        if (!mounted) return;

        // 광고 다이얼로그를 비동기로 표시 (백그라운드에서 실행)
        final adFuture = showGeneralDialog(
          context: context,
          barrierLabel: 'overlay_ads',
          barrierDismissible: true,
          barrierColor: Colors.transparent,
          pageBuilder: (_, __, ___) {
            return OverlayFullAdsLoader(
              endpoint: '${AppConfig.apiBaseUrl}/post-ads/overlay',
            );
          },
          transitionDuration: const Duration(milliseconds: 180),
          transitionBuilder: (ctx, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        );

        // 광고가 표시된 후 잠시 대기
        await Future.delayed(const Duration(milliseconds: 500));

        // ✅ 광고가 표시되는 중간에 팝업 표시 (광고 위에)
        if (mounted && (_needsProfilePopup || _needsOptionalProfilePopup)) {
          if (_needsProfilePopup) {
            await _showProfileSelectionPopup();
            return; // 팝업에서 이미 네비게이션 처리됨
          } else if (_needsOptionalProfilePopup) {
            await _showOptionalProfilePopup();
            return; // 팝업에서 이미 네비게이션 처리됨
          }
        }

        // 광고 다이얼로그가 완전히 닫힐 때까지 대기
        await adFuture;
      }

      // ✅ 광고 닫힌 후 미리 준비된 화면으로 즉시 전환
      if (!mounted) return;

      // ✅ _targetScreen이 null인 경우 (API 실패 등) - 기본 화면 설정
      if (_targetScreen == null) {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId');
        final corpId = prefs.getString('corpId');

        if (userId != null && userId != "-1") {
          _targetScreen = MatchCardAllList(
            title: "데일리",
            userId: userId,
            currentUserType: 'user',
          );
        } else if (corpId != null && corpId != "-1") {
          _targetScreen = MatchCardAllListCorp(
            title: "데일리",
            corpId: corpId,
          );
        } else {
          _targetScreen = const LoginScreen();
        }
      }

      // ✅ 광고가 없었을 경우 팝업 표시
      if (_needsProfilePopup) {
        await _showProfileSelectionPopup();
      } else if (_needsOptionalProfilePopup) {
        await _showOptionalProfilePopup();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => _targetScreen!),
        );
      }
    });
  }

  /// ✅ 프로필 미입력 시 "프로필 등록" 또는 "로그인 화면으로" 선택 팝업
  Future<void> _showProfileSelectionPopup() async {
    if (!mounted) return;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '프로필 등록 안내',
          style: TextStyle(
            fontFamily: 'NotoSansKR',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '콘텐츠 이용을 위해서\n프로필 등록이 필요합니다!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 24),
            // 프로필 등록 버튼
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop('profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEAB349),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  '프로필 등록',
                  style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 로그인 화면으로 버튼
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop('login'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black54,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Colors.grey),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  '로그인 화면으로',
                  style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;

    if (result == 'profile') {
      // 프로필 등록 페이지로 이동
      Widget targetPage;
      if (_userType == 'user') {
        targetPage = UserCareerImage(userId: _userId);
      } else {
        targetPage = CorpCareerImage(corpId: _corpId);
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => targetPage),
      );
    } else if (result == 'login') {
      // 로그인 화면으로 이동 (로그아웃 처리)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('userId');
      await prefs.remove('corpId');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      // 취소 시 (barrierDismissible: false이므로 여기 도달 안 함)
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => _targetScreen!),
      );
    }
  }

  /// ✅ 선택 프로필 미완료 시 팝업 표시
  Future<void> _showOptionalProfilePopup() async {
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();

    // ✅ 팝업 활성화 플래그 설정 (광고 타이머 중지)
    await prefs.setBool('event_popup_active', true);

    // 팝업 메시지 (유저/기업에 따라 다름)
    final message = _userType == 'corp'
        ? '프로필을 완성하면\n우리업체에 알맞은 인재를\n추천 받을 수 있어요!'
        : '프로필을 완성하면\n나에게 알맞은 업체를\n추천 받을 수 있어요!';

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: true, // 광고 위에 표시
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '프로필 완성 안내',
          style: TextStyle(
            fontFamily: 'NotoSansKR',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'NotoSansKR',
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('confirm'),
            child: const Text(
              '확인',
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                color: Color(0xFF5B7FFF), // 파란색
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('profile'),
            child: const Text(
              '프로필 작성하기',
              style: TextStyle(
                fontFamily: 'NotoSansKR',
                color: Color(0xFFEAB349),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    // ✅ 팝업이 닫히면 플래그 해제 (광고 타이머 재개)
    await prefs.setBool('event_popup_active', false);

    if (!mounted) return;

    if (result == 'profile') {
      // 프로필 작성하기 선택 시 프로필 페이지로 이동
      Widget profilePage;
      if (_userType == 'corp' && _corpId.isNotEmpty) {
        profilePage = CorpProfile(
          corpId: _corpId,
          currentUserType: 'corp',
        );
      } else if (_userId.isNotEmpty) {
        profilePage = UserProfile(
          userId: _userId,
          currentUserType: 'user',
        );
      } else {
        // userId/corpId가 없으면 홈 화면으로 이동
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => _targetScreen!),
        );
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => profilePage),
      );
    } else {
      // 확인 버튼 클릭 시 홈 화면으로 이동
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => _targetScreen!),
      );
    }
  }

  /// 서버 API를 통한 버전 체크 (426 에러 감지)
  Future<bool> _checkServerVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final appVersion = '${info.version}+${info.buildNumber}';
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/ping'),
        headers: {'app-version': appVersion},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 426) {
        // 업데이트 필요
        if (!mounted) return false;

        setState(() {
          _updateRequired = true;
        });

        final body = jsonDecode(response.body);
        final minimumVersion = body['minimum_version'] ?? '최신 버전';

        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: const Text(
                '업데이트 필요',
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                '새 버전이 출시되었습니다.\n앱을 업데이트해 주세요.\n\n현재 버전: $appVersion\n최소 버전: $minimumVersion',
                style: const TextStyle(fontFamily: 'NotoSansKR'),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    // 스토어로 이동
                    final storeUrl = Platform.isIOS
                        ? 'https://apps.apple.com/kr/app/%EC%82%AC%EC%9E%87/id6751824018'
                        : 'https://play.google.com/store/apps/details?id=com.itlab.saet';
                    final uri = Uri.parse(storeUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Text(
                    '업데이트',
                    style: TextStyle(
                      fontFamily: 'NotoSansKR',
                      color: Color(0xFFEAB349),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return false;
      }

      return true;
    } catch (e) {
      // 네트워크 오류 시 일단 통과 (오프라인 상태 등)
      return true;
    }
  }

  /// 스플래시 단계에서 데이터 로딩하고 타겟 화면 준비
  Future<void> _prepareTargetScreen() async {
    final prefs = await SharedPreferences.getInstance();

    // ✅ 서버 점검으로 인한 강제 재시작 체크
    final forceRestart = prefs.getBool('force_restart') ?? false;
    if (forceRestart) {
      // 플래그 초기화
      await prefs.setBool('force_restart', false);
      // 로그인 상태 초기화하여 로그인 화면부터 시작
      await prefs.setBool('isLoggedIn', false);
      _targetScreen = const LoginScreen();
      setState(() {
        isLoggedIn = false;
      });
      return;
    }

    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    setState(() {
      isLoggedIn = loggedIn;
    });

    if (!loggedIn) {
      _targetScreen = const LoginScreen();
      return;
    }

    // 로그인된 경우 사용자 데이터 로딩
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      // 경력/학력 정보 체크 (API 먼저 호출)
      try {
        final response = await http
            .get(Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=$userId'))
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          final hasCareer = responseData['hasCareer'] == true;
          final hasEducation = responseData['hasEducation'] == true;
          final isProfileComplete = responseData['isProfileComplete'] == true;
          final isOptionalProfileComplete = responseData['isOptionalProfileComplete'] == true;

          // ✅ 진행 상태 체크
          final careerProgress = prefs.getString('career_input_progress_$userId');

          // ✅ 프로필이 완료된 경우 진행 상태 삭제 후 홈으로 이동
          if (isProfileComplete || hasCareer || hasEducation) {
            // 프로필 완료 시 이전 진행 상태 삭제
            if (careerProgress != null) {
              await prefs.remove('career_input_progress_$userId');
            }
            // ✅ 선택 프로필 미완료 시 팝업 표시 플래그 설정
            if (!isOptionalProfileComplete) {
              _needsOptionalProfilePopup = true;
              _userType = 'user';
              _userId = userId;
            }
            // 홈 화면으로 이동 (아래 _targetScreen = MatchCardAllList 실행)
          } else if (careerProgress != null && careerProgress != 'career_complete') {
            // 프로필 미완료 + 진행 중인 경우 → 이어서 진행
            // career_3_2는 마지막 단계이므로 완료 상태로 간주
            if (careerProgress != 'career_3_2') {
              _targetScreen = _getCareerPageWidget(userId, careerProgress);
              return;
            }
          } else {
            // 프로필 미입력 시 팝업 표시를 위해 플래그 설정
            _needsProfilePopup = true;
            _userType = 'user';
            _userId = userId;
            // 데일리 탭으로 이동하도록 설정 (팝업은 이후에 표시)
            _targetScreen = const MainContainer(
              currentUserType: 'user',
              initialIndex: 0,
            );
            return;
          }
        }
      } catch (e) {}

      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);

      _targetScreen = MatchCardAllList(
        title: "데일리",
        userId: userId,
        currentUserType: 'user',
      );
    } else if (corpId != null && corpId != "-1") {
      // 기업 정보 체크 (API 먼저 호출)
      try {
        final response = await http
            .get(Uri.parse('${AppConfig.apiBaseUrl}/corp-data?corpId=$corpId'))
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          final hasCorpInfo = responseData['hasCorpinformation'] == true;
          final isProfileComplete = responseData['isProfileComplete'] == true;
          final isOptionalProfileComplete = responseData['isOptionalProfileComplete'] == true;

          // ✅ 진행 상태 체크
          final corpCareerProgress =
              prefs.getString('corp_career_input_progress_$corpId');

          // ✅ 프로필이 완료된 경우 진행 상태 삭제 후 홈으로 이동
          if (isProfileComplete || hasCorpInfo) {
            // 프로필 완료 시 이전 진행 상태 삭제
            if (corpCareerProgress != null) {
              await prefs.remove('corp_career_input_progress_$corpId');
            }
            // ✅ 선택 프로필 미완료 시 팝업 표시 플래그 설정
            if (!isOptionalProfileComplete) {
              _needsOptionalProfilePopup = true;
              _userType = 'corp';
              _corpId = corpId;
            }
            // 홈 화면으로 이동 (아래 _targetScreen = MatchCardAllListCorp 실행)
          } else {
            // ✅ 필수 프로필 미완료 - 유저와 동일하게 프로필 등록 팝업 표시 후 홈 화면으로 이동
            // 진행 상태가 있으면 삭제 (강제 이동하지 않음)
            if (corpCareerProgress != null) {
              await prefs.remove('corp_career_input_progress_$corpId');
            }
            // ✅ 유저와 동일하게 프로필 등록 팝업 표시 플래그 설정
            _needsProfilePopup = true;
            _userType = 'corp';
            _corpId = corpId;
            // 홈 화면으로 이동 (아래 _targetScreen = MatchCardAllListCorp 실행)
          }
        }
      } catch (e) {}

      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);

      _targetScreen = MatchCardAllListCorp(
        title: "데일리",
        corpId: corpId,
      );
    } else {
      _targetScreen = const LoginScreen();
    }
  }

  /// 개인 사용자 경력 입력 페이지 위젯 반환
  Widget _getCareerPageWidget(String userId, String progress) {
    switch (progress) {
      case 'career_0':
        return UserCareerImage(userId: userId);
      case 'career_1':
        return UserEducationInput(userId: userId);
      case 'career_2':
        return const UserCareerInput(userId: '');
      case 'career_2_2':
        return const UserCareerInputJob();
      case 'career_2_3':
        return const UserCareerInputJobType();
      case 'career_3':
        return const UserCareerInputKeyWord();
      case 'career_3_2':
        return const UserCareerInputSelfIntro();
      default:
        return UserCareerImage(userId: userId);
    }
  }

  /// 기업 경력 입력 페이지 위젯 반환
  Widget _getCorpCareerPageWidget(String corpId, String progress) {
    switch (progress) {
      case 'corp_0':
        return CorpCareerImage(corpId: corpId);
      case 'corp_1':
        return CorpCareerInput(corpId: corpId);
      case 'corp_2':
        return CorpCareerInputData(corpId: corpId);
      case 'corp_3':
        return const CorpCareerInputTarget();
      case 'corp_3_2':
        return const CorpCareerInputTarget2();
      case 'corp_4':
        return const CorpCareerInputKeyWord();
      case 'corp_4_2':
        return const CorpCareerInputKeyWord3();
      case 'corp_4_3':
        return const CorpCareerInputKeyWord3();
      default:
        return CorpCareerImage(corpId: corpId);
    }
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    setState(() {
      isLoggedIn = loggedIn;
    });

    if (!loggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      _navigateToHome();
    }
  }

  Future<void> _navigateToHome() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      // ✅ 개인 사용자 경력/학력 체크
      try {
        final response = await http
            .get(
              Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=$userId'),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);

          // 경력과 학력 정보
          final hasCareer = responseData['hasCareer'] == true;
          final hasEducation = responseData['hasEducation'] == true;

          // ✅ 진행 상태 체크 (경력 입력 중인 경우)
          final careerProgress =
              prefs.getString('career_input_progress_$userId');

          // 경력과 학력 정보가 모두 없거나, 진행 중인 경우 → 팝업 표시
          if ((!hasCareer && !hasEducation) || careerProgress != null) {
            if (!mounted) return;

            // 팝업 표시
            final result = await showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (context) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text(
                  '프로필 등록 안내',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                content: const Text(
                  '프로필을 등록하면\n상세 정보를 확인 할 수 있어요!',
                  style: TextStyle(fontSize: 15, color: Colors.black87),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop('login');
                    },
                    child: const Text(
                      '로그인하러 가기',
                      style: TextStyle(
                        color: Color(0xFF5B7FFF), // 파란색 계열
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop('profile');
                    },
                    child: const Text(
                      '프로필 등록',
                      style: TextStyle(
                        color: Color(0xFFEAB349),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );

            if (!mounted) return;

            if (result == 'login') {
              // 로그인 화면으로 이동
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            } else {
              // 프로필 등록 - 진행 중인 경우 이어서, 아니면 처음부터
              if (careerProgress != null) {
                _navigateToCareerPage(userId, careerProgress);
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => UserCareerImage(userId: userId),
                  ),
                );
              }
            }
            return;
          }
        }
      } catch (e) {}

      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MatchCardAllList(
            title: "데일리",
            userId: userId,
            currentUserType: 'user',
          ),
        ),
      );
    } else if (corpId != null && corpId != "-1") {
      // ✅ 기업 사용자 정보 체크
      try {
        final response = await http
            .get(
              Uri.parse('${AppConfig.apiBaseUrl}/corp-data?corpId=$corpId'),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);

          // 기업 정보
          final hasCorpInfo = responseData['hasCorpinformation'] == true;

          // ✅ DB에서 실제 데이터 확인하여 적절한 페이지로 이동
          final corpAllDataResponse = await http
              .get(Uri.parse(
                  '${AppConfig.apiBaseUrl}/corp-data/all?corpId=$corpId'))
              .timeout(const Duration(seconds: 10));

          if (corpAllDataResponse.statusCode == 200) {
            final corpAllData = jsonDecode(corpAllDataResponse.body);
            if (corpAllData['ok'] == true && corpAllData['data'] != null) {
              final data = corpAllData['data'];

              // 필수 필드 체크하여 적절한 페이지로 이동
              final corpIntroduce =
                  data['corp_introduce']?.toString().trim() ?? '';
              final corpDifferent =
                  data['corp_different']?.toString().trim() ?? '';

              // 회사 소개가 비어있으면 해당 페이지로 이동
              if (corpIntroduce.isEmpty || corpDifferent.isEmpty) {
                if (!mounted) return;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => CorpCareerInputData(corpId: corpId),
                  ),
                );
                return;
              }
            }
          }

          // ✅ 진행 상태 체크 (기업 정보 입력 중인 경우)
          final corpCareerProgress =
              prefs.getString('corp_career_input_progress_$corpId');

          // 기업 정보가 입력되지 않았거나, 진행 중인 경우 → 팝업 표시
          if (!hasCorpInfo || corpCareerProgress != null) {
            if (!mounted) return;

            // 팝업 표시
            final result = await showDialog<String>(
              context: context,
              barrierDismissible: false,
              builder: (context) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text(
                  '프로필 등록 안내',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.black,
                  ),
                ),
                content: const Text(
                  '프로필을 등록하면\n상세 정보를 확인 할 수 있어요!',
                  style: TextStyle(fontSize: 15, color: Colors.black87),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop('login');
                    },
                    child: const Text(
                      '로그인하러 가기',
                      style: TextStyle(
                        color: Color(0xFF5B7FFF), // 파란색 계열
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop('profile');
                    },
                    child: const Text(
                      '프로필 등록',
                      style: TextStyle(
                        color: Color(0xFFEAB349),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );

            if (!mounted) return;

            if (result == 'login') {
              // 로그인 화면으로 이동
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            } else {
              // 프로필 등록 - 진행 중인 경우 이어서, 아니면 처음부터
              if (corpCareerProgress != null) {
                _navigateToCorpCareerPage(corpId, corpCareerProgress);
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => CorpCareerImage(corpId: corpId),
                  ),
                );
              }
            }
            return;
          }
        }
      } catch (e) {}

      // 제안 알림 서비스 시작
      ProposalNotificationService.startListening(context);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MatchCardAllListCorp(
            title: "데일리",
            corpId: corpId,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  /// 경력 입력 진행 상태에 따라 해당 페이지로 이동 (개인 사용자)
  void _navigateToCareerPage(String userId, String progress) {
    Widget targetPage;

    switch (progress) {
      case 'career_0':
        targetPage = UserCareerImage(userId: userId);
        break;
      case 'career_1':
        targetPage = UserEducationInput(userId: userId);
        break;
      case 'career_2':
        targetPage = const UserCareerInput(userId: ''); // ✅ 경력 입력 페이지
        break;
      case 'career_2_2':
        targetPage = const UserCareerInputJob(); // ✅ 근무위치/업종 선택
        break;
      case 'career_2_3':
        targetPage = const UserCareerInputJobType(); // ✅ 근무형태 선택
        break;
      case 'career_3':
        targetPage = const UserCareerInputKeyWord();
        break;
      case 'career_3_2':
        targetPage = const UserCareerInputSelfIntro();
        break;
      default:
        // 진행 상태가 없거나 인식할 수 없는 경우 처음부터 시작
        targetPage = UserCareerImage(userId: userId);
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => targetPage),
    );
  }

  /// 기업 경력 입력 진행 상태에 따라 해당 페이지로 이동 (기업 사용자)
  void _navigateToCorpCareerPage(String corpId, String progress) {
    Widget targetPage;

    switch (progress) {
      case 'corp_0':
        targetPage = CorpCareerImage(corpId: corpId);
        break;
      case 'corp_1':
        targetPage = CorpCareerInput(corpId: corpId);
        break;
      case 'corp_2':
        targetPage = CorpCareerInputData(corpId: corpId);
        break;
      case 'corp_3':
        targetPage = const CorpCareerInputTarget();
        break;
      case 'corp_3_2':
        targetPage = const CorpCareerInputTarget2();
        break;
      case 'corp_4':
        targetPage = const CorpCareerInputKeyWord();
        break;
      case 'corp_4_3':
        targetPage = const CorpCareerInputKeyWord3();
        break;
      case 'corp_5':
        targetPage = const CorpCareerInputKeyWordIntro();
        break;
      default:
        // 진행 상태가 없거나 인식할 수 없는 경우 처음부터 시작
        targetPage = CorpCareerImage(corpId: corpId);
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => targetPage),
    );
  }

  Future<void> _checkVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final current = info.version; // e.g. '1.2.0'

      final url =
          Uri.parse('https://dj28w9sb1co2m.cloudfront.net/app/latest_ios.json');
      final res = await http.get(url).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return;

      final body = jsonDecode(res.body);
      final latest = body is Map ? (body['ios'] as String?) : null;
      if (latest == null || latest.isEmpty) return;

      if (_isLowerVersion(current, latest)) {
        if (!mounted) return;
        _showForceUpdateDialog(latest);
      }
    } catch (_) {
      // 네트워크 오류 등은 무시
    }
  }

  bool _isLowerVersion(String cur, String latest) {
    List<int> a = cur.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    List<int> b = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = (a.length > b.length) ? a.length : b.length;
    a = List<int>.from(a)..length = len;
    b = List<int>.from(b)..length = len;
    for (int i = 0; i < len; i++) {
      final ai = a[i] ?? 0, bi = b[i] ?? 0;
      if (ai < bi) return true;
      if (ai > bi) return false;
    }
    return false;
  }

  void _showForceUpdateDialog(String latest) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('업데이트 필요'),
        content: Text('새 버전 $latest 가 출시되었습니다.\n업데이트 후 계속 이용해 주세요.'),
        actions: [
          TextButton(
            onPressed: () async {
              const storeUrl = 'https://apps.apple.com/app/id6751824018';
              final uri = Uri.parse(storeUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: const Text('업데이트'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkFirstRunAndShowPermissionPopups() async {
    final prefs = await SharedPreferences.getInstance();
    final firstRun = prefs.getBool('first_run') ?? true;
    if (!firstRun) return;

    // ✅ 권한 동의 팝업 비활성화
    // await _showConstrainedDialog(
    //   context: context,
    //   child: PopupAccess(onConfirm: () => Navigator.of(context).pop()),
    // );

    // ✅ 마케팅 동의 팝업 비활성화
    // await _showConstrainedDialog(
    //   context: context,
    //   child: MarketingConsentPopup(
    //     onAccept: () => Navigator.of(context).pop(),
    //     onDecline: () => Navigator.of(context).pop(),
    //   ),
    // );

    // ✅ 로그인 안내 팝업 - full_overlay_ads에서만 표시
    // await _showConstrainedDialog(
    //   context: context,
    //   child: LoginPopup(onConfirm: () => Navigator.of(context).pop()),
    // );

    await prefs.setBool('first_run', false);
  }

  Future<T?> _showConstrainedDialog<T>({
    required BuildContext context,
    required Widget child,
    double maxWidth = 360,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 스플래시 이미지 배경
          Positioned.fill(
            child: Image.asset('assets/app_splash2.png', fit: BoxFit.cover),
          ),
          // Lottie 로딩 애니메이션 (하단에 배치)
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 80,
                height: 80,
                child: Lottie.asset(
                  'assets/lottie/loading_ui.json',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 입력 데이터 누락 체크 및 팝업 표시
  Future<void> _checkInputDataMissing() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    // 자동 로그인 상태가 아니면 체크하지 않음
    if (!isLoggedIn) return;

    InputDataCheckResult? checkResult;

    if (userId != null && userId != "-1") {
      // User 계정 체크
      checkResult = await InputDataChecker.checkUserData(userId);
    } else if (corpId != null && corpId != "-1") {
      // Corp 계정 체크
      checkResult = await InputDataChecker.checkCorpData(corpId);
    }

    if (checkResult == null) return;

    // 우선순위에 따라 팝업 타입 결정
    final popupType = checkResult.popupType;
    if (popupType == null) return; // 팝업 표시 불필요

    if (!mounted) return;

    // 화면 이동 후 팝업 표시를 위해 약간의 지연
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // 팝업 타입에 따라 표시
    InputDataMissingPopupType popupTypeEnum;
    switch (popupType) {
      case 1:
        popupTypeEnum = InputDataMissingPopupType.popup1;
        break;
      case 2:
        popupTypeEnum = InputDataMissingPopupType.popup2;
        break;
      case 3:
        popupTypeEnum = InputDataMissingPopupType.popup3;
        break;
      default:
        return;
    }

    final userType = userId != null ? 'user' : 'corp';

    // 입력 페이지로 이동하는 함수
    void navigateToInputPage() {
      if (checkResult?.targetRoute == null) return;

      final route = checkResult!.targetRoute!;
      
      // User 경로 매핑
      if (userType == 'user') {
        switch (route) {
          case '/career_user_input_0':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerImage(userId: userId!),
              ),
            );
            break;
          case '/career_user_input_1':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserEducationInput(userId: userId!),
              ),
            );
            break;
          case '/career_user_input_1_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserCareerInput(userId: userId!),
              ),
            );
            break;
          case '/career_user_input_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const UserCareerInputJob(),
              ),
            );
            break;
          case '/career_user_input_2_2':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const UserCareerInputJobType(),
              ),
            );
            break;
          case '/career_user_input_3':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const UserCareerInputKeyWord(),
              ),
            );
            break;
        }
      } else {
        // Corp 경로 매핑
        switch (route) {
          case '/career_corp_input_0':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorpCareerImage(corpId: corpId!),
              ),
            );
            break;
          case '/career_corp_input_1':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorpCareerInput(corpId: corpId!),
              ),
            );
            break;
          case '/career_corp_input_3':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CorpCareerInputTarget(),
              ),
            );
            break;
        }
      }
    }

    // 팝업 표시
    await showInputDataMissingPopup(
      context: context,
      popupType: popupTypeEnum,
      userType: userType,
      onInputPressed: navigateToInputPage,
    );
  }
}
