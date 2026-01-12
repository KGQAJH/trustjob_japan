import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:video_player/video_player.dart'; // ✅ 동영상 플레이어 추가
import 'ads/full_overlay_ads.dart';
import 'login.dart';
import 'main.dart' as main_file;
import 'utils/http_client.dart';
import 'package:http/http.dart' as http;
import 'maching_card/user/match_card_all_list.dart';
import 'maching_card/corp/match_card_all_list_corp.dart';
import 'input_data/user/0_upload_shape.dart';
import 'input_data/user/1_input_school.dart';
import 'input_data/user/2_input_career.dart';
import 'input_data/user/3_select_job_category.dart';
import 'input_data/user/4_select_work_type.dart';
import 'input_data/user/5_select_personality.dart';
import 'input_data/user/6_input_self_introduce.dart';
import 'input_data/corp/0_upload_shape.dart';
import 'input_data/corp/1_select_info.dart';
import 'input_data/corp/3_input_self_comment.dart';
import 'input_data/corp/4_select_target_info.dart';
import 'input_data/corp/5_select_job_opening_info.dart';
// ✅ 7, 8번 페이지는 선택 사항이므로 import 제거
import 'services/server_monitor.dart';
// import 'components/popup/popup_login.dart'; // 사용 안 함
import 'ads/ads_repository.dart';
import 'services/proposal_notification_service.dart';
import 'services/socket_service.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import
import 'my_profile/user/profile_user.dart'; // ✅ 유저 프로필 페이지
import 'my_profile/corp/profile_corp.dart'; // ✅ 기업 프로필 페이지

class SplashStoryPage extends StatefulWidget {
  @override
  _SplashStoryPageState createState() => _SplashStoryPageState();
}

class _SplashStoryPageState extends State<SplashStoryPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  // 로딩 퍼센트 상태
  double _loadingPercent = 0.0;

  // 앱 버전 정보
  String _appVersion = '';

  // ✅ 동영상 플레이어 컨트롤러
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  // 사전 로드된 네비게이션 정보
  Widget? _targetPage;
  bool _needsInfoPopup = false; // 추가 정보 입력 필요 팝업 표시 여부
  bool _needsProofOkPopup = false; // proof_ok=2 사업자등록증 추가 확인 필요 팝업
  bool _needsOptionalProfilePopup = false; // 선택 프로필 미완료 팝업 표시 여부
  String _currentUserType = 'user'; // 현재 사용자 타입 (user/corp)
  bool _navigatedToProfile = false; // 프로필 페이지로 이동 완료 여부

  // 스플래시 진행 중 이미지 미리 받아서 캐시에 넣기(빠른 표시)
// 1) 베이스 URL은 서버에 맞게 한 군데에서 관리
  static final String _adsBase = '${AppConfig.apiBaseUrl}';

// 2) 상대경로를 절대경로로 바꿔주는 도우미
  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    // '/static/...' 또는 'static/...' 모두 대응
    final path = url.startsWith('/') ? url : '/$url';
    return '$_adsBase$path';
  }

  // 앱 버전 정보 로드
  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
        });
      }
    } catch (e) {
      // 버전 정보 로드 실패
    }
  }

  Future<void> _prefetchOverlayImage() async {
    try {
      setState(() => _loadingPercent = 10.0); // 프리패치 시작

      // ⚠️ 스플래시 화면에서는 AppHttpClient 대신 일반 http 사용
      // (Navigator가 준비되지 않았을 때 426 응답 처리 문제 방지)
      final res = await http
          .get(
            Uri.parse('${AppConfig.apiBaseUrl}/post-ads/overlay'),
            headers: AppHttpClient.defaultHeaders,
          )
          .timeout(const Duration(seconds: 5));

      // 426 응답 (업데이트 필요) 체크
      if (res.statusCode == 426) {
        main_file.updateRequired = true;
        setState(() => _loadingPercent = 30.0);
        return;
      }

      if (res.statusCode != 200) {
        setState(() => _loadingPercent = 30.0);
        return;
      }

      setState(() => _loadingPercent = 20.0); // API 응답 완료

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final enabled = data['enabled'] == true;
      final ad = (data['ad'] as Map?)?.cast<String, dynamic>();

      final adUrl = _resolveUrl(ad?['image_url'] as String?);
      final fbUrl = _resolveUrl(data['fallbackImageUrl'] as String?);
      final url = enabled ? adUrl : fbUrl;

      if (url == null || url.isEmpty) {
        setState(() => _loadingPercent = 30.0);
        return;
      }

      await precacheImage(NetworkImage(url), context);
      setState(() => _loadingPercent = 30.0); // 이미지 캐시 완료
    } catch (e) {
      setState(() => _loadingPercent = 30.0);
    }
  }

  // 네비게이션 한 군데로 모으기: 모든 로딩 완료 후 광고 표시 → 페이지 이동
  Future<void> _showOverlayThenGo() async {
    if (!mounted) return;

    // ✅ 버전 체크: 업데이트 필요 시 앱 종료
    if (main_file.updateRequired) {
      await _showUpdateRequiredDialog();
      return;
    }

    if (mounted) setState(() => _loadingPercent = 70.0);

    // ✅ 1단계: 백그라운드 초기화 및 로딩 작업
    await _performInitialization();

    if (mounted) setState(() => _loadingPercent = 90.0);

    // 짧은 딜레이
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    if (mounted) setState(() => _loadingPercent = 100.0);

    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    // ✅ 2단계: 모든 로딩 완료 후 광고 표시
    final shouldShow = await OverlayFullAdsHelper.shouldShow();

    if (shouldShow && mounted) {
      // 광고 다이얼로그를 non-await로 표시 (백그라운드에서 실행)
      final adFuture = showGeneralDialog(
        context: context,
        useRootNavigator: true,
        barrierLabel: 'overlay_ads',
        barrierDismissible: false,
        barrierColor: Colors.transparent, // 투명하게 해서 스플래시 보이도록
        pageBuilder: (_, __, ___) {
          return OverlayFullAdsLoader(
            endpoint: '${AppConfig.apiBaseUrl}/post-ads/overlay',
          );
        },
        transitionDuration: const Duration(milliseconds: 180),
        transitionBuilder: (ctx, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      );

      // 광고가 표시된 후 잠시 대기 (광고 로딩 완료 후 팝업 표시를 위해)
      await Future.delayed(const Duration(milliseconds: 500));

      // ✅ 광고가 표시되는 중간에 팝업 표시 (필수 프로필 미입력 또는 선택 프로필 미완료 시)
      if (mounted && (_needsInfoPopup || _needsProofOkPopup)) {
        await _showInfoPopupIfNeeded();
      }

      // ✅ 선택 프로필 미완료 팝업 (필수 프로필 팝업과 별개로 표시)
      if (mounted && _needsOptionalProfilePopup && !_navigatedToProfile && !_navigatedToLogin) {
        await _showOptionalProfilePopup();
      }

      // ✅ 팝업에서 프로필/로그인으로 이동한 경우 더 이상 진행하지 않음
      if (_navigatedToProfile || _navigatedToLogin) {
        return;
      }

      // 광고 다이얼로그가 완전히 닫힐 때까지 대기
      await adFuture;
    }

    // ✅ 3단계: 광고 종료 후 최종 페이지로 이동
    if (mounted && !_navigatedToProfile && !_navigatedToLogin) {
      await _navigateToFinalPage();
    }
  }

  // ✅ 백그라운드 초기화 및 체크 작업
  Future<void> _performInitialization() async {
    if (!mounted) return;

    // ✅ 버전 체크는 서버 Middleware (426 응답)로 처리됨
    // main.dart에서 앱 시작 시 /ping 호출 → 426이면 updateRequired = true
    // AppHttpClient가 모든 API 요청에서 자동으로 426 체크

    // 글로벌 Socket.io 연결
    SocketService().initialize();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('event_popup_active', false);

    // 패널 광고 이미지 프리패치
    if (mounted) {
      await AdsRepository.I.prefetchOnAppStart(context);
    }

    // 서버 모니터링 시작
    ServerMonitor().startMonitoring();

    // 최초 실행 시 권한/로그인 안내 팝업 (스플래시 위에 표시)
    await _checkFirstRunAndShowPermissionPopups();

    // ✅ 사전에 네비게이션 목적지 결정 (API 호출 포함)
    await _prepareNavigation();
  }

  // ✅ 네비게이션 목적지 사전 준비
  Future<void> _prepareNavigation() async {
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (!loggedIn) {
      // 비로그인 상태는 팝업 후 LoginScreen으로 이동 (실시간 처리)
      return;
    }

    // 로그인 상태: 사전에 타겟 페이지 결정
    _targetPage = await _determineTargetPage();
  }

  /// 로그인 상태에서 이동할 타겟 페이지를 사전에 결정 (API 호출 포함)
  Future<Widget> _determineTargetPage() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    if (userId != null && userId != "-1") {
      // ✅ 개인 사용자 경력/학력 체크
      try {
        final response = await AppHttpClient.get(
          Uri.parse('${AppConfig.apiBaseUrl}/user-data?userId=$userId'),
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseBody = response.body;
          if (responseBody.isEmpty) {
            // 개인 사용자 데이터 응답이 비어있음 - 홈 화면으로 이동
          } else {
            final responseData =
                jsonDecode(responseBody) as Map<String, dynamic>?;

            if (responseData != null) {
              // 안전하게 boolean 값 추출 (null이면 false로 처리)
              final hasCareer = responseData['hasCareer'] == true;
              final hasEducation = responseData['hasEducation'] == true;
              final isProfileComplete = responseData['isProfileComplete'] == true;
              final isOptionalProfileComplete = responseData['isOptionalProfileComplete'] == true;

              // 진행 상태 체크
              final careerProgress =
                  prefs.getString('career_input_progress_$userId');

              // ✅ 추가 정보 입력 진행 상태 체크 (7번 페이지) - 선택 사항이므로 스킵
              final additionalProgress =
                  prefs.getString('additional_input_progress_$userId');
              if (additionalProgress != null) {
                // 진행 상태 삭제
                await prefs.remove('additional_input_progress_$userId');
                await prefs.remove('selfintro_input_progress_$userId');
              }

              // ✅ 필수 프로필이 완료된 경우
              if (isProfileComplete || (hasCareer || hasEducation)) {
                // 프로필 완료 시 이전 진행 상태 삭제
                if (careerProgress != null) {
                  await prefs.remove('career_input_progress_$userId');
                }
                // ✅ 선택 프로필 미완료 시 팝업 표시 플래그 설정
                if (!isOptionalProfileComplete) {
                  _needsOptionalProfilePopup = true;
                  _currentUserType = 'user';
                }
                // 홈 화면으로 이동 (아래 return MatchCardAllList 실행)
              } else if (careerProgress != null) {
                // 필수 프로필 미완료 + 진행 중인 경우 → 이어서 진행
                _needsInfoPopup = true;
                return _getCareerPageWidget(userId, careerProgress);
              } else {
                // 필수 프로필 미완료 + 진행 상태 없음 → 처음부터 시작
                _needsInfoPopup = true;
                return UserCareerImage(userId: userId);
              }
            }
          }
        }
      } catch (e) {
        // 개인 사용자 데이터 조회 오류
      }

      // 제안 알림 서비스 시작
      if (mounted) {
        ProposalNotificationService.startListening(context);
      }

      return MatchCardAllList(
        title: "데일리",
        userId: userId,
        currentUserType: 'user',
      );
    } else if (corpId != null && corpId != "-1") {
      // ✅ 기업 사용자 정보 체크
      try {
        final response = await AppHttpClient.get(
          Uri.parse('${AppConfig.apiBaseUrl}/corp-data?corpId=$corpId'),
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final responseBody = response.body;
          if (responseBody.isEmpty) {
            // 기업 사용자 데이터 응답이 비어있음 - 홈 화면으로 이동
          } else {
            final responseData =
                jsonDecode(responseBody) as Map<String, dynamic>?;

            if (responseData != null) {
              // 안전하게 boolean 값 추출 (null이면 false로 처리)
              final hasCorpInfo = responseData['hasCorpinformation'] == true;
              final isProfileComplete = responseData['isProfileComplete'] == true;
              final isOptionalProfileComplete = responseData['isOptionalProfileComplete'] == true;
              // ✅ proof_ok 값을 안전하게 int로 변환 (문자열/int 모두 처리)
              final proofOkRaw = responseData['proof_ok'];
              final proofOk = proofOkRaw is int
                  ? proofOkRaw
                  : int.tryParse(proofOkRaw?.toString() ?? '') ?? 0;

              // ✅ proof_ok = 2인 경우 팝업 표시 플래그 설정 (매번 앱 실행 시 표시)
              if (proofOk == 2) {
                _needsProofOkPopup = true;
              }

              // 진행 상태 체크
              final corpCareerProgress =
                  prefs.getString('corp_career_input_progress_$corpId');

              // ✅ 필수 프로필이 완료된 경우
              if (isProfileComplete || hasCorpInfo) {
                // 프로필 완료 시 이전 진행 상태 삭제
                if (corpCareerProgress != null) {
                  await prefs.remove('corp_career_input_progress_$corpId');
                }
                // ✅ 선택 프로필 미완료 시 팝업 표시 플래그 설정
                if (!isOptionalProfileComplete) {
                  _needsOptionalProfilePopup = true;
                  _currentUserType = 'corp';
                }
                // 홈 화면으로 이동 (아래 return MatchCardAllListCorp 실행)
              } else {
                // ✅ 필수 프로필 미완료 - 유저와 동일하게 프로필 등록 팝업 표시 후 홈 화면으로 이동
                // 진행 상태가 있으면 삭제 (강제 이동하지 않음)
                if (corpCareerProgress != null) {
                  await prefs.remove('corp_career_input_progress_$corpId');
                }
                // ✅ 유저와 동일하게 프로필 등록 팝업 표시 플래그 설정
                _needsInfoPopup = true;
                _currentUserType = 'corp';
                // 홈 화면으로 이동 (아래 return MatchCardAllListCorp 실행)
              }
            }
          }
        }
      } catch (e) {
        // 기업 사용자 데이터 조회 오류
      }

      // 제안 알림 서비스 시작
      if (mounted) {
        ProposalNotificationService.startListening(context);
      }

      return MatchCardAllListCorp(
        title: "데일리",
        corpId: corpId,
      );
    } else {
      // userId와 corpId가 모두 없음 - LoginScreen으로
      return const LoginScreen();
    }
  }

  /// 경력 입력 진행 상태에 따라 해당 페이지 Widget 반환 (개인 사용자)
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

  /// 기업 경력 입력 진행 상태에 따라 해당 페이지 Widget 반환 (기업 사용자)
  /// ✅ corp_4 이후 (7번, 8번 페이지)는 선택 사항이므로 진행 상태가 있어도 홈으로 이동
  Widget? _getCorpCareerPageWidget(String corpId, String progress) {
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
      // ✅ corp_4 이후는 선택 사항 - null 반환하여 홈으로 이동하도록 처리
      case 'corp_4':
      case 'corp_4_2':
      case 'corp_4_3':
      case 'corp_5':
        return null; // null 반환 시 홈 화면으로 이동
      default:
        return CorpCareerImage(corpId: corpId);
    }
  }

  // ✅ 로그인 화면으로 즉시 이동했는지 여부
  bool _navigatedToLogin = false;

  // ✅ 광고 표시 중 팝업 표시 (타이머 중지용)
  Future<void> _showInfoPopupIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    // ✅ 팝업 활성화 플래그 설정 (광고 타이머 중지)
    await prefs.setBool('event_popup_active', true);

    try {
      if (!loggedIn) {
        // 비로그인 상태: 로그인 팝업 제거됨 (LoginPopup 사용 안 함)
        // await _showConstrainedDialog(
        //   context: context,
        //   child: LoginPopup(onConfirm: () => Navigator.of(context).pop()),
        //   useRootNavigator: true,
        // );
      } else if (_needsProofOkPopup && mounted) {
        // ✅ proof_ok=2: 사업자등록증 추가 확인 필요 팝업
        await showDialog(
          context: context,
          barrierDismissible: false,
          useRootNavigator: true,
          builder: (context) => AlertDialog(
            title: const Text('사업자등록증 확인 필요'),
            content: const Text(
              '추가적인 사업자 확인이 필요합니다.\n\n아래 이메일을 통하여 사업자등록증을 첨부해 주세요.\n\nitlab@itlab.io.kr',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('확인'),
              ),
            ],
          ),
        );
        _needsProofOkPopup = false; // 한 번 표시 후 플래그 리셋
      }

      // ✅ 프로필 등록 팝업 (사업자등록증 팝업 이후에도 표시)
      if (_needsInfoPopup && mounted) {
        // 로그인 상태 + 추가 정보 필요: 프로필 등록 팝업 표시
        final result = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          useRootNavigator: true, // 광고 위에 표시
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

        // 로그인하러 가기 선택 시 즉시 로그인 화면으로 이동
        if (result == 'login' && mounted) {
          await prefs.setBool('event_popup_active', false);
          // ✅ 로그아웃 처리
          await prefs.setBool('isLoggedIn', false);
          await prefs.remove('userId');
          await prefs.remove('corpId');
          _navigatedToLogin = true; // 플래그 설정
          _needsInfoPopup = false; // 플래그 리셋
          // ✅ 로그인 화면으로 이동 (현재 화면 교체)
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
          return; // 즉시 이동 후 종료
        }

        // ✅ 프로필 등록 선택 시 프로필 입력 페이지로 이동
        if (result == 'profile' && mounted) {
          await prefs.setBool('event_popup_active', false);
          _needsInfoPopup = false;
          _navigatedToProfile = true;

          final userId = prefs.getString('userId');
          final corpId = prefs.getString('corpId');

          Widget profilePage;
          // ✅ corpId가 유효하면 기업 프로필로, 아니면 유저 프로필로 이동
          if (corpId != null && corpId != "-1" && corpId.isNotEmpty) {
            profilePage = CorpCareerImage(corpId: corpId);
          } else if (userId != null && userId != "-1" && userId.isNotEmpty) {
            profilePage = UserCareerImage(userId: userId);
          } else {
            // ✅ userId/corpId가 없으면 로그아웃 후 로그인 화면으로 이동
            await prefs.setBool('isLoggedIn', false);
            await prefs.remove('userId');
            await prefs.remove('corpId');
            _navigatedToLogin = true;
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            }
            return;
          }

          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => profilePage),
            );
          }
          return;
        }

        // 플래그 리셋
        _needsInfoPopup = false;
      }
    } finally {
      // ✅ 팝업이 닫히면 플래그 해제 (광고 타이머 재개)
      await prefs.setBool('event_popup_active', false);
    }
  }

  // ✅ 선택 프로필 미완료 시 팝업 표시
  Future<void> _showOptionalProfilePopup() async {
    if (!_needsOptionalProfilePopup || !mounted) return;

    final prefs = await SharedPreferences.getInstance();

    // ✅ 팝업 활성화 플래그 설정 (광고 타이머 중지)
    await prefs.setBool('event_popup_active', true);

    // 팝업 메시지 (유저/기업에 따라 다름)
    final message = _currentUserType == 'corp'
        ? '프로필을 완성하면\n우리업체에 알맞은 인재를\n추천 받을 수 있어요!'
        : '프로필을 완성하면\n나에게 알맞은 업체를\n추천 받을 수 있어요!';

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '프로필 완성 안내',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 15, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop('confirm');
            },
            child: const Text(
              '확인',
              style: TextStyle(
                color: Color(0xFF5B7FFF), // 파란색
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop('profile');
            },
            child: const Text(
              '프로필 작성하기',
              style: TextStyle(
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

    // 프로필 작성하기 선택 시 프로필 페이지로 이동
    if (result == 'profile') {
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      Widget? profilePage;

      // ✅ corpId가 유효하면 기업 프로필로 이동
      if (corpId != null && corpId != "-1" && corpId.isNotEmpty) {
        profilePage = CorpProfile(
          corpId: corpId,
          currentUserType: 'corp',
          fromPopup: true, // ✅ 팝업에서 왔음을 표시
        );
      }
      // ✅ userId가 유효하면 유저 프로필로 이동
      else if (userId != null && userId != "-1" && userId.isNotEmpty) {
        profilePage = UserProfile(
          userId: userId,
          currentUserType: 'user',
          fromPopup: true, // ✅ 팝업에서 왔음을 표시
        );
      }

      // ✅ 유효한 프로필 페이지가 있으면 이동
      // 프로필 페이지에서 뒤로가기 시 홈 화면으로 이동 (fromPopup=true로 처리)
      if (profilePage != null) {
        _needsOptionalProfilePopup = false;
        _navigatedToProfile = true;
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => profilePage!),
          );
        }
        return;
      }

      // ✅ userId/corpId가 없으면 로그아웃 후 로그인 화면으로 이동
      _needsOptionalProfilePopup = false;
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('userId');
      await prefs.remove('corpId');
      _navigatedToLogin = true;
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
      return;
    }

    // 확인 버튼 클릭 시 플래그만 리셋 (홈 화면으로 이동은 _navigateToFinalPage에서 처리)
    _needsOptionalProfilePopup = false;
  }

  // ✅ 광고 종료 후 최종 페이지로 이동
  Future<void> _navigateToFinalPage() async {
    if (!mounted) return;

    // ✅ 이미 로그인 화면으로 이동했으면 더 이상 진행하지 않음
    if (_navigatedToLogin) return;

    // ✅ 이미 프로필 페이지로 이동했으면 더 이상 진행하지 않음
    if (_navigatedToProfile) return;

    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (!loggedIn) {
      // 팝업은 광고 중에 이미 표시되었으므로 바로 LoginScreen으로 이동
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } else {
      // 사전에 준비된 타겟 페이지로 즉시 이동 (팝업은 광고 중에 이미 표시됨)
      if (mounted) {
        if (_targetPage != null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => _targetPage!),
          );
        } else {
          // ✅ _targetPage가 null인 경우 (API 실패 등) - 기본 화면으로 이동
          final userId = prefs.getString('userId');
          final corpId = prefs.getString('corpId');

          Widget fallbackPage;
          if (userId != null && userId != "-1") {
            fallbackPage = MatchCardAllList(
              title: "데일리",
              userId: userId,
              currentUserType: 'user',
            );
          } else if (corpId != null && corpId != "-1") {
            fallbackPage = MatchCardAllListCorp(
              title: "데일리",
              corpId: corpId,
            );
          } else {
            fallbackPage = const LoginScreen();
          }

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => fallbackPage),
          );
        }
      }
    }
  }

  /// ✅ 앱 버전 업데이트 필요 다이얼로그 표시 (앱 종료)
  /// 서버 Middleware에서 426 응답 시 호출됨
  Future<void> _showUpdateRequiredDialog() async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text(
            '업데이트 필요',
            style: TextStyle(
              fontFamily: 'NotoSansKR',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '새로운 앱 업데이트가 필요합니다.\n최신 버전으로 업데이트해 주세요.',
            style: TextStyle(fontFamily: 'NotoSansKR'),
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
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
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
  }

  Future<void> _checkFirstRunAndShowPermissionPopups() async {
    final prefs = await SharedPreferences.getInstance();
    final firstRun = prefs.getBool('first_run') ?? true;
    if (!firstRun) return;

    // ✅ 최초 실행 플래그만 설정 (로그인 팝업은 광고 표시 후 _showInfoPopupIfNeeded()에서 표시)
    await prefs.setBool('first_run', false);
  }

  Future<T?> _showConstrainedDialog<T>({
    required BuildContext context,
    required Widget child,
    double maxWidth = 360,
    bool useRootNavigator = false, // 추가: 광고 위에 표시할지 여부
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: useRootNavigator,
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
  void initState() {
    super.initState();

    // 앱 버전 정보 가져오기
    _loadAppVersion();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward();

    // 애니메이션 진행에 따라 30-70% 진행률 업데이트
    _controller.addListener(() {
      final animValue = _controller.value; // 0.0 ~ 1.0
      // 애니메이션이 진행되는 동안 30% ~ 70% 범위로 매핑
      final percent = 30.0 + (animValue * 40.0);
      if (mounted && percent > _loadingPercent) {
        setState(() => _loadingPercent = percent);
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _showOverlayThenGo(); // ← 스플래시 위에서 광고 먼저
      }
    });

    // 첫 프레임 이후 광고 이미지 미리 받기(표시 가속)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefetchOverlayImage();
    });

    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    // ✅ 동영상 초기화
    _initializeVideo();
  }

  @override
  void dispose() {
    _controller.dispose();
    _videoController?.dispose(); // ✅ 동영상 컨트롤러 해제
    super.dispose();
  }

  // ✅ 동영상 초기화 및 재생
  Future<void> _initializeVideo() async {
    try {
      // assets에서 동영상 로드
      _videoController = VideoPlayerController.asset('assets/videos/splash_video.mp4')
        ..setLooping(true) // 루프 재생
        ..setVolume(0.0); // 음소거

      await _videoController!.initialize();

      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
        });
        // 동영상 재생 시작
        _videoController!.play();
      }
    } catch (e) {
      // 동영상 로드 실패 시 무시 (이미지만 표시)
      if (mounted) {
        setState(() {
          _isVideoInitialized = false;
        });
      }
    }
  }

  final Color mainColor = Colors.black;
  final Color textColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: mainColor,
      body: FadeTransition(
        opacity: _progress, // 0→1 페이드인 유지
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ① 전체 화면을 이미지로 채움
            Positioned.fill(
              child: Image.asset(
                'assets/app_splash2.png',
                fit: BoxFit.cover, // 화면 가득 채우기 (잘림 허용)
              ),
            ),

            // ② Lottie 로딩 애니메이션 (화면 중앙)
            Center(
              child: SizedBox(
                width: 100,
                height: 100,
                child: Lottie.asset(
                  'assets/lottie/loading_ui.json',
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // ③ 동영상 (화면 하단)
            if (_isVideoInitialized && _videoController != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  width: double.infinity,
                  height: MediaQuery.of(context).size.height * 0.3, // 화면 높이의 30%
                  child: FittedBox(
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: _videoController!.value.size.width,
                      height: _videoController!.value.size.height,
                      child: VideoPlayer(_videoController!),
                    ),
                  ),
                ),
              ),

            // ④ 동영상 상단 경계에서 위로 올라가는 검은색 그라데이션
            if (_isVideoInitialized && _videoController != null)
              Positioned(
                bottom: MediaQuery.of(context).size.height * 0.3, // 동영상 상단 경계
                left: 0,
                right: 0,
                child: Container(
                  height: 30.h, // 그라데이션 높이
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, // 위쪽 (이미지 쪽)
                      end: Alignment.bottomCenter, // 아래쪽 (동영상 상단 경계)
                      colors: [
                        Colors.black.withOpacity(0.0), // 상단: 완전 투명 (이미지 보임)
                        Colors.black.withOpacity(0.15), // 중간: 약간 어둡게 (더 연하게)
                        Colors.black.withOpacity(0.3), // 하단: 더 어둡게 (더 연하게)
                      ],
                      stops: const [0.0, 0.5, 1.0], // 그라데이션 위치
                    ),
                  ),
                ),
              ),

            // ④ 앱 버전 정보 (좌측 상단)
            if (_appVersion.isNotEmpty)
              Positioned(
                top: 50.h,
                left: 20.w,
                child: Text(
                  'v$_appVersion',
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.7),
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
