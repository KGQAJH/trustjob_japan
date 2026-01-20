import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import '../components/top_navigation_bar_nomal_form_main.dart';
import '../components/bottom_nv.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'my_job_posts_page.dart';
import 'package:cached_network_image/cached_network_image.dart'; // ✅ 이미지 캐싱
import 'package:socket_io_client/socket_io_client.dart' as IO; // ✅ WebSocket
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'job_review_form.dart'; // ✅ 리뷰 작성 페이지
import '../widgets/report_dialog.dart'; // ✅ 신고 다이얼로그
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobPostListPage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final bool showBottomNav; // ✅ 바텀 네비게이션바 표시 여부
  final int initialTabIndex; // ✅ 초기 탭 인덱스 (0: 도와드림, 1: 함께해요, 2: 히스토리)
  const JobPostListPage({
    super.key,
    required this.currentUserType,
    this.showBottomNav = true, // ✅ 기본값은 true (기존 동작 유지)
    this.initialTabIndex = 0, // ✅ 기본값은 0 (도와드림)
  });

  @override
  State<JobPostListPage> createState() => _JobPostListPageState();
}

class _JobPostListPageState extends State<JobPostListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // 데이터/상태
  bool isLoading = true;
  bool _isScrolled = false;
  bool _isTabChanging = false; // 탭 전환 중 플래그
  List<Map<String, dynamic>> posts = [];
  Set<String> _appliedPostIds = {}; // 지원한 게시물 ID들

  // ✅ 현재 로그인 사용자 ID
  String? _currentUserId;
  String? _currentCorpId;

  // 필터 상태
  String selectedFilter = '전체'; // '전체', '단기 알바', '프로젝트', '심부름'
  String historyFilter = '모두'; // '모두', '진행 중', '완료', '취소'
  String sortBy = '최신순'; // ✅ 정렬: '최신순', '급여 높은순', '마감 임박순'

  // 플로팅 버튼 팝업 상태
  bool _showPostModePopup = false; // 게시글 모드 선택 팝업 표시 여부

  // ✅ WebSocket 연결
  IO.Socket? _socket;

  // 바텀 네비게이션 위에 스낵바 표시
  void _showSnackBarAboveBottomNav(String message) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: widget.showBottomNav ? 80.0 : 20.0, // 바텀 네비게이션 높이만큼 여백
          left: 20.0,
          right: 20.0,
        ),
      ),
    );
  }

  // ✅ 에러 메시지 스낵바 (빨간색)
  void _showErrorSnackBar(String message) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 14.sp,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: widget.showBottomNav ? 80.0 : 20.0,
          left: 20.0,
          right: 20.0,
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  // ✅ 성공 메시지 스낵바 (초록색)
  void _showSuccessSnackBar(String message) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 14.sp,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: widget.showBottomNav ? 80.0 : 20.0,
          left: 20.0,
          right: 20.0,
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // ✅ 거래 완료된 게시물 클릭 시 리뷰 페이지 이동 또는 완료 팝업 표시
  Future<void> _navigateToReviewOrShowCompleted(
    BuildContext context,
    Map<String, dynamic> post,
    bool isAuthorPost,
    dynamic applyId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = widget.currentUserType == 'user'
          ? prefs.getString('userId')
          : prefs.getString('corpId');

      // applyId가 없으면 API에서 조회
      int? matchId =
          applyId is int ? applyId : int.tryParse(applyId?.toString() ?? '');

      if (matchId == null) {
        // applyId가 없으면 상세 페이지에서 조회해야 함
        final postId = post['id']?.toString();
        final resp = await http.get(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/job_posts/$postId?user_id=$userId&user_type=${widget.currentUserType}'),
        );
        if (resp.statusCode == 200) {
          final data = jsonDecode(utf8.decode(resp.bodyBytes));
          matchId = data['applyInfo']?['id'];
        }
      }

      if (matchId == null) {
        _showErrorSnackBar('거래 정보를 찾을 수 없습니다.');
        return;
      }

      // 리뷰 작성 여부 확인
      final checkResp = await http.get(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/job_review/check/$matchId/${widget.currentUserType}'),
      );

      if (checkResp.statusCode == 200) {
        final checkData = jsonDecode(checkResp.body);

        if (checkData['hasReview'] == true) {
          // ✅ 이미 리뷰 작성 완료 → 팝업 표시
          if (context.mounted) {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(
                  '거래 완료',
                  style: TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Text(
                  '이미 거래가 완료되었습니다.',
                  style: TextStyle(fontFamily: 'NotoSansKR'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      '확인',
                      style: TextStyle(
                        fontFamily: 'NotoSansKR',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
        } else {
          // ✅ 리뷰 작성 가능 → 리뷰 페이지로 이동
          if (context.mounted) {
            // 상대방 이름 가져오기 (작성자 or 지원자)
            final targetName = isAuthorPost
                ? (post['applicant_name'] ?? '지원자') // 작성자가 보는 경우 → 지원자 이름
                : (post['author_name'] ??
                    post['title'] ??
                    '작성자'); // 지원자가 보는 경우 → 작성자 이름

            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JobReviewFormPage(
                  matchId: matchId!,
                  currentUserType: widget.currentUserType,
                  targetUsername: targetName.toString(),
                ),
              ),
            );

            if (result == true) {
              // 리뷰 작성 완료 후 리스트 새로고침
              await _refreshAppliedPosts();
            }
          }
        }
      } else {
        _showErrorSnackBar('리뷰 상태를 확인할 수 없습니다.');
      }
    } catch (e) {
      _showErrorSnackBar('오류가 발생했습니다.');
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        length: 3, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging && mounted) {
        setState(() {
          _isScrolled = false; // 탭 전환 시 스크롤 상태 리셋
          _isTabChanging = true; // 탭 전환 중 플래그 설정
        });
      } else if (mounted) {
        // 탭 전환 완료 후 플래그 해제
        if (_isTabChanging) {
          setState(() {
            _isTabChanging = false;
            _isScrolled = false; // 탭 전환 완료 후에도 스크롤 상태 리셋
          });
          // 탭 전환 완료 후 데이터 갱신
          _loadInitial();
          // 탭 변경 완료 후 다음 프레임에서 스크롤 상태 확인하여 그라데이션 초기화 보장
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_tabController.indexIsChanging) {
              setState(() {
                _isScrolled = false; // 탭 변경 완료 시 그라데이션 초기화
              });
            }
          });
        } else {
          setState(() {});
        }
      }
    });
    _loadInitial();
    _connectWebSocket(); // ✅ WebSocket 연결
  }

  // ✅ WebSocket 연결 설정
  void _connectWebSocket() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      String? currentUserId;
      String? currentUserType;

      if (widget.currentUserType == 'user' &&
          userId != null &&
          userId != '-1') {
        currentUserId = userId;
        currentUserType = 'user';
      } else if (widget.currentUserType == 'corp' &&
          corpId != null &&
          corpId != '-1') {
        currentUserId = corpId;
        currentUserType = 'corp';
      }

      if (currentUserId == null || currentUserType == null) return;

      _socket = IO.io('${AppConfig.apiBaseUrl}', <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': true,
      });

      _socket?.on('connect', (_) {
        // 사용자 온라인 상태 전송
        _socket?.emit('user_online', {
          'userId': currentUserType == 'user' ? currentUserId : null,
          'corpId': currentUserType == 'corp' ? currentUserId : null,
          'type': currentUserType,
        });
      });

      // ✅ 지원 상태 실시간 업데이트 수신
      _socket?.on('job_application_updated', (data) {
        if (mounted) {
          _refreshAppliedPosts();
        }
      });

      _socket?.on('disconnect', (_) {
      });

      _socket?.on('connect_error', (error) {
      });
    } catch (e) {
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 페이지가 다시 로드될 때마다 지원한 게시물 조회
    _refreshAppliedPosts();
  }

  Future<void> _loadInitial() async {
    try {
      // 사용자 정보 가져오기
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      // ✅ 현재 사용자 ID 저장
      _currentUserId = userId;
      _currentCorpId = corpId;

      String? currentUserId;
      String? currentUserType;

      if (widget.currentUserType == 'user' &&
          userId != null &&
          userId != '-1') {
        currentUserId = userId;
        currentUserType = 'user';
      } else if (widget.currentUserType == 'corp' &&
          corpId != null &&
          corpId != '-1') {
        currentUserId = corpId;
        currentUserType = 'corp';
      }

      // API URL 구성
      String apiUrl = '${AppConfig.apiBaseUrl}/job_posts?page=1&size=20';
      if (currentUserId != null && currentUserType != null) {
        apiUrl += '&user_id=$currentUserId&user_type=$currentUserType';
      }
      // 히스토리 탭(index 2)일 때 최신 변경순 정렬
      if (_tabController.index == 2) {
        apiUrl += '&history_mode=true';
      }

      final uri = Uri.parse(apiUrl);
      final resp =
          await http.get(uri).timeout(Duration(seconds: 10)); // ✅ 타임아웃 추가
      if (resp.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data.isNotEmpty) {
        }

        if (mounted)
          setState(() {
            posts = data.cast<Map<String, dynamic>>();
            isLoading = false;
          });

        // 지원한 게시물 확인 (게시물 로드 후)
        if (currentUserId != null) {
          await _loadAppliedPosts(currentUserId);
        }
      } else {
        if (mounted) {
          setState(() => isLoading = false);
          _showErrorSnackBar('게시물을 불러오는데 실패했습니다. (상태 코드: ${resp.statusCode})');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        // ✅ 구체적인 에러 메시지 표시
        if (e.toString().contains('TimeoutException')) {
          _showErrorSnackBar('요청 시간이 초과되었습니다. 인터넷 연결을 확인해주세요.');
        } else if (e.toString().contains('SocketException')) {
          _showErrorSnackBar('인터넷 연결이 불안정합니다. 연결 상태를 확인해주세요.');
        } else {
          _showErrorSnackBar('게시물을 불러오는 중 오류가 발생했습니다.');
        }
      }
    }
  }

  // 지원한 게시물 새로고침
  Future<void> _refreshAppliedPosts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');
      final currentUserType = prefs.getString('currentUserType') ?? 'user';

      if (userId == null && corpId == null) return;

      final currentUserId = currentUserType == 'user' ? userId : corpId;
      if (currentUserId != null) {
        await _loadAppliedPosts(currentUserId);
      }
    } catch (e) {
    }
  }

  // ✅ 개선: 지원 상태 동기화 (서버 우선, 로컬 백업)
  Future<void> _loadAppliedPosts(String userId) async {
    try {
      // 1. 로컬 저장소에서 지원한 게시물 확인 (즉시 UI 업데이트)
      final prefs = await SharedPreferences.getInstance();
      final localAppliedPosts =
          prefs.getStringList('applied_posts_$userId') ?? [];
      setState(() {
        _appliedPostIds = localAppliedPosts.toSet();
      });
      // 2. ✅ 서버에서 전체 지원 내역 동기화 (백그라운드)
      // GET /job_posts API는 이미 application_status와 author_accepted_apply_id를 포함하여 반환
      // - application_status: 내가 지원한 게시물
      // - author_accepted_apply_id: 내가 작성한 게시물 중 수락된 지원이 있는 게시물
      if (posts.isNotEmpty) {
        // 1. 내가 지원한 게시물
        final serverAppliedPosts = posts
            .where((p) => p['application_status'] != null)
            .map((p) => p['id'].toString())
            .toSet();

        // 2. 내가 작성한 게시물 중 수락된 지원이 있는 게시물 (히스토리에 포함)
        final authorAcceptedPosts = posts
            .where((p) => p['author_accepted_apply_id'] != null)
            .map((p) => p['id'].toString())
            .toSet();

        final allHistoryPosts = {...serverAppliedPosts, ...authorAcceptedPosts};

        if (allHistoryPosts.isNotEmpty) {
          // 서버 데이터와 로컬 데이터 병합
          final mergedAppliedPosts = {..._appliedPostIds, ...allHistoryPosts};

          if (mergedAppliedPosts.length != _appliedPostIds.length) {
            setState(() {
              _appliedPostIds = mergedAppliedPosts;
            });

            // 로컬 저장소 업데이트
            await prefs.setStringList(
                'applied_posts_$userId', _appliedPostIds.toList());
          }
        }
      }
    } catch (e) {
      // ✅ 에러 발생 시 사용자에게 알림
      if (mounted) {
        _showErrorSnackBar('지원 내역을 불러오는 중 오류가 발생했습니다.');
      }
    }
  }

  // 게시물 숨기기 함수
  Future<void> _hidePost(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      String? currentUserId;
      String? currentUserType;

      if (widget.currentUserType == 'user' &&
          userId != null &&
          userId != '-1') {
        currentUserId = userId;
        currentUserType = 'user';
      } else if (widget.currentUserType == 'corp' &&
          corpId != null &&
          corpId != '-1') {
        currentUserId = corpId;
        currentUserType = 'corp';
      }

      if (currentUserId == null || currentUserType == null) {
        _showSnackBarAboveBottomNav('로그인이 필요합니다.');
        return;
      }

      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/$postId/hide'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': currentUserId,
          'user_type': currentUserType,
        }),
      );

      if (response.statusCode == 200) {
        // 숨김 처리 성공 - 리스트에서 해당 게시물의 is_hidden 상태 업데이트
        setState(() {
          final index =
              posts.indexWhere((post) => post['id'].toString() == postId);
          if (index != -1) {
            posts[index]['is_hidden'] = 1;
          }
        });

        _showSnackBarAboveBottomNav('게시물을 숨겼습니다.');
      } else {
        final responseData = jsonDecode(response.body);
        String errorMessage = '게시물 숨기기에 실패했습니다.';

        if (responseData['error'] == 'already_hidden') {
          errorMessage = '이미 숨겨진 게시물입니다.';
        } else if (responseData['error'] == 'post_not_found') {
          errorMessage = '게시물을 찾을 수 없습니다.';
        } else if (responseData['error'] == 'not_author') {
          errorMessage = '작성자만 게시글을 숨길 수 있습니다.';
        }

        _showSnackBarAboveBottomNav(errorMessage);
      }
    } catch (e) {
      // ✅ 구체적인 에러 메시지 표시
      if (e.toString().contains('TimeoutException')) {
        _showErrorSnackBar('요청 시간이 초과되었습니다. 인터넷 연결을 확인해주세요.');
      } else if (e.toString().contains('SocketException')) {
        _showErrorSnackBar('인터넷 연결이 불안정합니다. 연결 상태를 확인해주세요.');
      } else {
        _showErrorSnackBar('게시물을 숨기는 중 오류가 발생했습니다.');
      }
    }
  }

  // 게시물 숨기기 해제 함수
  Future<void> _unhidePost(String postId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      String? currentUserId;
      String? currentUserType;

      if (widget.currentUserType == 'user' &&
          userId != null &&
          userId != '-1') {
        currentUserId = userId;
        currentUserType = 'user';
      } else if (widget.currentUserType == 'corp' &&
          corpId != null &&
          corpId != '-1') {
        currentUserId = corpId;
        currentUserType = 'corp';
      }

      if (currentUserId == null || currentUserType == null) {
        _showSnackBarAboveBottomNav('로그인이 필요합니다.');
        return;
      }

      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/$postId/hide'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': currentUserId,
          'user_type': currentUserType,
        }),
      );

      if (response.statusCode == 200) {
        // 숨김 해제 성공 - 리스트에서 해당 게시물의 is_hidden 상태 업데이트
        setState(() {
          final index =
              posts.indexWhere((post) => post['id'].toString() == postId);
          if (index != -1) {
            posts[index]['is_hidden'] = 0;
          }
        });

        _showSnackBarAboveBottomNav('게시물 숨김을 해제했습니다.');
      } else {
        final responseData = jsonDecode(response.body);
        String errorMessage = '게시물 숨김 해제에 실패했습니다.';

        if (responseData['error'] == 'not_hidden') {
          errorMessage = '숨김 처리되지 않은 게시물입니다.';
        } else if (responseData['error'] == 'not_author') {
          errorMessage = '작성자만 숨김을 해제할 수 있습니다.';
        } else if (responseData['error'] == 'post_not_found') {
          errorMessage = '게시물을 찾을 수 없습니다.';
        }

        _showSnackBarAboveBottomNav(errorMessage);
      }
    } catch (e) {
      if (e.toString().contains('TimeoutException')) {
        _showErrorSnackBar('요청 시간이 초과되었습니다. 인터넷 연결을 확인해주세요.');
      } else if (e.toString().contains('SocketException')) {
        _showErrorSnackBar('인터넷 연결이 불안정합니다. 연결 상태를 확인해주세요.');
      } else {
        _showErrorSnackBar('게시물 숨김 해제 중 오류가 발생했습니다.');
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _socket?.disconnect(); // ✅ WebSocket 연결 해제
    _socket?.dispose();
    super.dispose();
  }

  // 필터 → 내부 type 매핑
  String? _filterToType(String filter) {
    switch (filter) {
      case '단기 알바':
        return 'short_term';
      case '프로젝트':
      case '프리랜서':
        return 'freelancer';
      case '심부름':
        return 'errand';
    }
    return null; // 전체
  }

  // 필터링된 게시글 가져오기 (지원한 게시물 제외)
  List<Map<String, dynamic>> get filteredPosts {
    // 지원한 게시물 제외
    List<Map<String, dynamic>> availablePosts = posts.where((p) {
      final postId = p['id']?.toString();
      final isApplied = _appliedPostIds.contains(postId);
      return postId != null && !isApplied;
    }).toList();
    if (selectedFilter == '전체') return availablePosts;
    final fType = _filterToType(selectedFilter);
    if (fType == null) return availablePosts;
    return availablePosts
        .where((p) => (p['type'] ?? '').toString() == fType)
        .toList();
  }

  // ✅ 정렬이 적용된 게시글 가져오기
  List<Map<String, dynamic>> getFilteredAndSortedPosts(
      List<Map<String, dynamic>> basePosts) {
    List<Map<String, dynamic>> result = List.from(basePosts);

    // 정렬
    switch (sortBy) {
      case '최신순':
        result.sort((a, b) {
          final aTime = DateTime.tryParse(a['created_at']?.toString() ?? '') ??
              DateTime(2000);
          final bTime = DateTime.tryParse(b['created_at']?.toString() ?? '') ??
              DateTime(2000);
          return bTime.compareTo(aTime); // 최신순 (내림차순)
        });
        break;
      case '급여 높은순':
        result.sort((a, b) {
          final aPay = int.tryParse(a['pay_amount']?.toString() ?? '0') ?? 0;
          final bPay = int.tryParse(b['pay_amount']?.toString() ?? '0') ?? 0;
          return bPay.compareTo(aPay); // 높은 급여순
        });
        break;
      case '마감 임박순':
        result.sort((a, b) {
          final aDeadline =
              DateTime.tryParse(a['deadline']?.toString() ?? '') ??
                  DateTime(2100);
          final bDeadline =
              DateTime.tryParse(b['deadline']?.toString() ?? '') ??
                  DateTime(2100);
          return aDeadline.compareTo(bDeadline); // 가까운 마감일순
        });
        break;
    }

    return result;
  }

  // 주소를 시/군/구까지만 추출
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

  // 시간 포맷팅 (예: "1시간 전", "2일 전")
  String _formatTimeAgo(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return '';

    try {
      final created = DateTime.parse(createdAt);
      final now = DateTime.now();
      final diff = now.difference(created);

      if (diff.inMinutes < 1) return '방금 전';
      if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
      if (diff.inHours < 24) return '${diff.inHours}시간 전';
      if (diff.inDays < 30) return '${diff.inDays}일 전';
      if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}개월 전';
      return '${(diff.inDays / 365).floor()}년 전';
    } catch (_) {
      return '';
    }
  }

  // 작업 유형 라벨 정보 반환 (라벨명, 배경색)
  Map<String, dynamic>? _getTypeLabel(String? type) {
    switch (type) {
      case 'short_term':
        return {
          'text': '알바',
          'color': const Color(0xFFFF6B35).withOpacity(0.6), // 주황색 60% 투명도
        };
      case 'freelancer':
        return {
          'text': '프로젝트',
          'color': const Color(0xFF6DD075).withOpacity(0.6), // 초록색 60% 투명도
        };
      case 'errand':
        return {
          'text': '심부름',
          'color': const Color(0xFF4A90E2).withOpacity(0.6), // 파란색 60% 투명도
        };
      default:
        return null;
    }
  }

  // 페이 정보 포맷팅
  String _formatPayInfo(Map<String, dynamic> post) {
    final payUnit = post['pay_unit']?.toString();
    final payAmount = post['pay_amount'];

    if (payAmount == null || payUnit == null) return '';

    String formattedPay = '';
    try {
      final payValue = int.parse(payAmount.toString());
      formattedPay = payValue.toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
    } catch (_) {
      formattedPay = payAmount.toString();
    }

    switch (payUnit) {
      case 'hour':
        return '시급 $formattedPay원';
      case 'day':
        return '일급 $formattedPay원';
      case 'task':
        return '건당 $formattedPay원';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding +
        40.h +
        30.h; // dynamicTopPadding + title area + tab area
    final double filterHeight = 44.h; // 필터 탭의 높이 (category_user_page와 동일)

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBarWidget(
              selectedMenu: '직잡',
              currentUserType: widget.currentUserType,
            )
          : null, // ✅ MainContainer에서 사용 시 바텀바 숨김
      body: Stack(
        children: [
          // 본문
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification n) {
                      if (_isTabChanging) return false; // 탭 전환 중에는 스크롤 이벤트 무시
                      if (n is ScrollUpdateNotification) {
                        // 수직 스크롤만 감지 (axis가 vertical인 경우만)
                        if (n.metrics.axis == Axis.vertical) {
                          final scrolled = n.metrics.pixels > 10;
                          if (scrolled != _isScrolled) {
                            setState(() => _isScrolled = scrolled);
                          }
                        }
                      }
                      return false;
                    },
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildListTab('도와드림'),
                        _buildListTab('함께해요'),
                        _buildHistoryTab(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 그라데이션 오버레이 (필터칩 프레임 하단에만 표시, search_main_page와 동일한 형태)
          if (_isScrolled &&
              (_tabController.index == 0 ||
                  _tabController.index == 1 ||
                  _tabController.index == 2))
            Positioned(
              top: navHeight + filterHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.3, 1.0], // 부드러운 전환을 위한 stops 추가
                      colors: [
                        const Color(0xFFEAB349).withOpacity(0.3), // 노란색 그라데이션
                        const Color(0xFFEAB349).withOpacity(0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 상단 네비게이션
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalFormMain(
              title: '직잡',
              currentUserType: widget.currentUserType,
              tabs: const [
                Tab(text: '도와드림'),
                Tab(text: '함께해요'),
                Tab(text: '히스토리'),
              ],
              tabController: _tabController,
              isScrolled: _isScrolled,
            ),
          ),

          // 고정 플로팅 버튼 (도와드림/함께해요 탭에서만 표시, 우측 하단)
          if (_tabController.index == 0 || _tabController.index == 1)
            Positioned(
              right: 5.w,
              bottom: 5.h,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _showPostModePopup = !_showPostModePopup;
                  });
                },
                child: Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.blue,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      'assets/icon_img/gicjob/write.webp',
                      width: 24.w,
                      height: 24.w,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.edit,
                          size: 24.sp,
                          color: Colors.blue,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

          // 게시글 모드 선택 말풍선 (애니메이션 적용)
          if (_tabController.index == 0 || _tabController.index == 1)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              right: 5.w,
              bottom: _showPostModePopup
                  ? (5.h + 48.w + 5.h)
                  : -200.h, // 아이콘에서 나오거나 숨어듦
              child: AnimatedOpacity(
                opacity: _showPostModePopup ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: AnimatedScale(
                  scale: _showPostModePopup ? 1.0 : 0.8,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  alignment: Alignment.bottomRight,
                  child: _buildPostModePopupContent(media),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 게시글 모드 선택 말풍선 내용
  Widget _buildPostModePopupContent(MediaQueryData media) {
    // 말풍선 크기 (화면 크기에 비례)
    final screenWidth = media.size.width;
    final popupWidth =
        (screenWidth * 0.5).clamp(220.w, 240.w); // 화면 너비의 50%, 최소 180, 최대 220

    return Container(
      width: popupWidth,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4.r), // 사각형 모양
        border: Border.all(
          color: Colors.grey.shade300,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 할래요
            GestureDetector(
              behavior: HitTestBehavior.opaque, // 전체 영역 클릭 가능
              onTap: () {
                setState(() {
                  _showPostModePopup = false;
                });
                Navigator.pushNamed(
                  context,
                  '/job_post_create',
                  arguments: {
                    'currentUserType': widget.currentUserType,
                    'postMode': '도와드림',
                  },
                ).then((_) {
                  // 글 작성 완료 후 리스트 새로고침
                  _loadInitial();
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 6.r),
                child: Row(
                  children: [
                    // 할래요 아이콘
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.blue,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/icon_img/gicjob/me.webp',
                          width: 24.w,
                          height: 24.w,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.person,
                              size: 24.sp,
                              color: Colors.blue,
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    // 텍스트 영역
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '도와드림',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'NotoSansKR',
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            '하고싶은 일을 제안해봐요!',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w400,
                              fontFamily: 'NotoSansKR',
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 구분선
            Divider(height: 1, color: Colors.grey.shade300),
            // 구해요
            GestureDetector(
              behavior: HitTestBehavior.opaque, // 전체 영역 클릭 가능
              onTap: () {
                setState(() {
                  _showPostModePopup = false;
                });
                Navigator.pushNamed(
                  context,
                  '/job_post_create',
                  arguments: {
                    'currentUserType': widget.currentUserType,
                    'postMode': '함께해요',
                  },
                ).then((_) {
                  // 글 작성 완료 후 리스트 새로고침
                  _loadInitial();
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 6.r),
                child: Row(
                  children: [
                    // 구해요 아이콘
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.blue,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/icon_img/gicjob/with.webp',
                          width: 24.w,
                          height: 24.w,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.group,
                              size: 24.sp,
                              color: Colors.blue,
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    // 텍스트 영역
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '함께해요',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'NotoSansKR',
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            '지금 당장 도움이 필요할 때!',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w400,
                              fontFamily: 'NotoSansKR',
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 구분선
            Divider(height: 1, color: Colors.grey.shade300),
            // 내 작성글
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  _showPostModePopup = false;
                });
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyJobPostsPage(
                      currentUserType: widget.currentUserType,
                    ),
                  ),
                ).then((_) {
                  _loadInitial();
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 6.r),
                child: Row(
                  children: [
                    // 내 작성글 아이콘
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.grey.shade600,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.history,
                          size: 24.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    // 텍스트 영역
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '내 작성글',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'NotoSansKR',
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            '작성한 게시글을 확인해봐요!',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w400,
                              fontFamily: 'NotoSansKR',
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 필터 탭 위젯
  Widget _buildFilterTabs() {
    final filters = ['전체', '단기 알바', '프로젝트', '심부름'];

    return Container(
      color: Color(0xFFF5F5F5), // category_user_page와 동일한 배경색
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Color(0xFFE8E8E8), // category_user_page와 동일한 색상
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    // 3D 뉴모피즘 스타일 그림자 (category_user_page와 동일)
                    BoxShadow(
                      color: Colors.grey.shade400,
                      offset: Offset(2.w, 2.h),
                      blurRadius: 5.r,
                      spreadRadius: 1.w,
                    ),
                    BoxShadow(
                      color: Colors.white,
                      offset: Offset(-2.w, -2.h),
                      blurRadius: 2.r,
                      spreadRadius: 1.w,
                    ),
                  ],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: isSelected ? Color(0xFFEAB349) : Colors.grey[700],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 리스트 탭: 로딩 시 스켈레톤, 이후 placeholder
  Widget _buildListTab(String tabMode) {
    if (isLoading) {
      return _buildSkeletonList();
    }

    // 탭 모드에 따라 게시물 필터링
    List<Map<String, dynamic>> tabFilteredPosts = filteredPosts.where((p) {
      final postMode = (p['post_mode'] ?? '').toString();
      return postMode == tabMode;
    }).toList();

    // ✅ 검색 및 정렬 적용
    tabFilteredPosts = getFilteredAndSortedPosts(tabFilteredPosts);

    return Column(
      children: [
        // 필터 탭
        _buildFilterTabs(),

        // 게시글 리스트
        Expanded(
          child: tabFilteredPosts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                            ),
                            child: Image.asset(
                              'assets/icon_img/gicjob/no_list.webp',
                              width: 200.w,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (context, error, stackTrace) {
                                return SizedBox(
                                  width: 200.w,
                                  height: 200.w,
                                );
                              },
                            ),
                          ),
                          Positioned(
                            top: 75.h,
                            child: Text(
                              '텅..',
                              style: TextStyle(
                                fontSize: 36.sp,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'NotoSansKR',
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        '도움이 필요한 분이 없습니다',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontFamily: 'NotoSansKR',
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  itemCount: tabFilteredPosts.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final p = tabFilteredPosts[index];
                    return _buildPostCard(p);
                  },
                ),
        ),
      ],
    );
  }

  // 게시글 카드 위젯
  Widget _buildPostCard(Map<String, dynamic> post, {bool isHistory = false}) {
    final originalImageUrl = (post['image_url'] ?? '').toString();
    final imageKey = (post['image_key'] ?? '').toString();

    // S3 URL을 백엔드 프록시 URL로 변환
    String imageUrl = '';
    if (originalImageUrl.isNotEmpty && imageKey.isNotEmpty) {
      // S3 키에 슬래시가 포함되어 있으므로 URL 인코딩
      final encodedKey = Uri.encodeComponent(imageKey);
      imageUrl = '${AppConfig.apiBaseUrl}/job_posts/image/$encodedKey';
    }
    final title = (post['title'] ?? '제목 없음').toString();
    final fullAddress = (post['location_text'] ?? '').toString();
    final localAddress = _extractLocalAddress(fullAddress);
    final createdAt = post['created_at']?.toString();
    final timeAgo = _formatTimeAgo(createdAt);
    final views = (post['views'] ?? 0).toString();
    final typeLabel = _getTypeLabel(post['type']?.toString());
    final payInfo = _formatPayInfo(post);

    // ✅ 작성자 게시물 여부 판단 (카드 전체에서 일관되게 사용)
    final isAuthorPost = isHistory && post['author_accepted_apply_id'] != null;

    // ✅ 내가 작성한 글인지 확인
    final authorType = post['author_type']?.toString();
    final authorUserId = post['author_user_id']?.toString();
    final authorCorpId = post['author_corp_id']?.toString();
    final isMyPost = (authorType == 'user' &&
            authorUserId == _currentUserId &&
            widget.currentUserType == 'user') ||
        (authorType == 'corp' &&
            authorCorpId == _currentCorpId &&
            widget.currentUserType == 'corp');

    return GestureDetector(
      onTap: () async {
        if (isHistory) {
          // ✅ 작성자 입장: author_accepted_status 사용 / 지원자 입장: application_status 사용
          final status = isAuthorPost
              ? (post['author_accepted_status'] ?? 'accepted').toString()
              : (post['application_status'] ?? 'applied').toString();
          final transactionStatus = isAuthorPost
              ? (post['author_transaction_status'] ?? '').toString()
              : (post['transaction_status'] ?? '').toString();

          // ✅ 거래 완료된 경우 → 리뷰 페이지로 이동 (이미 리뷰 작성했으면 팝업)
          if (transactionStatus == 'completed') {
            final applyId = isAuthorPost
                ? post['author_accepted_apply_id']
                : post['apply_id']; // apply_id가 없을 수 있으므로 아래에서 조회

            // applyId가 없으면 상세 페이지로 이동하여 리뷰 작성
            await _navigateToReviewOrShowCompleted(
              context,
              post,
              isAuthorPost,
              applyId,
            );
            return;
          }

          // 히스토리 모드에서 진행 중(accepted)일 때는 게시물 접근 가능
          // 작성자의 경우 수락된 지원이 있으면 항상 접근 가능
          if (status == 'accepted' || isAuthorPost) {
            // 진행 중인 경우 게시물 상세 페이지로 이동
            await Navigator.pushNamed(
              context,
              '/job_post_detail',
              arguments: {
                'postId': (post['id'] ?? '').toString(),
                'currentUserType': widget.currentUserType,
              },
            );

            // 상세 페이지에서 돌아올 때 항상 갱신
            await _loadInitial();
          } else {
            // 진행 중이 아닌 경우 스낵바 표시
            _showSnackBarAboveBottomNav('이미 지원한 게시물입니다.');
          }
        } else {
          await Navigator.pushNamed(
            context,
            '/job_post_detail',
            arguments: {
              'postId': (post['id'] ?? '').toString(),
              'currentUserType': widget.currentUserType,
            },
          );

          // 상세 페이지에서 돌아올 때 항상 갱신
          await _loadInitial();
        }
      },
      child: Builder(
        builder: (context) {
          // ✅ 작성자/지원자에 따라 올바른 transaction_status 사용
          final transactionStatus = isHistory
              ? (isAuthorPost
                  ? (post['author_transaction_status'] ?? '').toString()
                  : (post['transaction_status'] ?? '').toString())
              : '';
          final isCompleted = isHistory && transactionStatus == 'completed';

          List<Widget> stackChildren = [
            Container(
              decoration: BoxDecoration(
                color: isHistory ? Colors.grey.shade50 : Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color:
                      isHistory ? Colors.grey.shade300 : Colors.grey.shade200,
                  width: isHistory ? 2 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 왼쪽 사진 (여백 없이 풀로 채움, 우측 상단만 라운드)
                  Stack(
                    children: [
                      Container(
                        width: 100.w,
                        height: 120.h, // 고정 높이 설정
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12.r),
                            bottomLeft: Radius.circular(12.r),
                            topRight: Radius.circular(20.r),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.fill,
                                width: 100.w,
                                height: 120.h,
                                httpHeaders: {
                                  'User-Agent':
                                      'Mozilla/5.0 (compatible; Flutter)',
                                },
                                placeholder: (context, url) => Center(
                                  child: SizedBox(
                                    width: 50,
                                    height: 50,
                                    child: Lottie.asset(
                                      'assets/lottie/loading_ui.json',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) {
                                  return Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.image_not_supported,
                                          color: Colors.grey.shade400,
                                          size: 24.sp,
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          '이미지\n로딩 실패',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 8.sp,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              )
                            : Center(
                                child: Icon(
                                  Icons.image,
                                  color: Colors.grey.shade400,
                                  size: 32.sp,
                                ),
                              ),
                      ),
                      // 작업 유형 라벨 (좌측 상단)
                      if (typeLabel != null)
                        Positioned(
                          top: 6.h,
                          left: 6.w,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: typeLabel['color'],
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                            child: Text(
                              typeLabel['text'],
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'NotoSansKR',
                                color: Colors.white.withOpacity(0.6),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),

                  // 우측 정보 영역
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(12.r),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 첫 번째 줄: 제목 + 톱니바퀴
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansKR',
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              // 숨김 상태가 아닐 때만 뱃지/아이콘 표시 (숨김 상태는 오버레이로 표시)
                              if (!(post['is_hidden'] == 1 ||
                                  post['is_hidden'] == true)) ...[
                                if (isHistory)
                                  Builder(
                                    builder: (context) {
                                      // ✅ 작성자 입장 vs 지원자 입장 구분
                                      final isAuthorPost =
                                          post['author_accepted_apply_id'] !=
                                              null;
                                      final status = isAuthorPost
                                          ? (post['author_accepted_status'] ??
                                                  'accepted')
                                              .toString()
                                          : (post['application_status'] ??
                                                  'applied')
                                              .toString();
                                      final transactionStatus = isAuthorPost
                                          ? (post['author_transaction_status'] ??
                                                  '')
                                              .toString()
                                          : (post['transaction_status'] ?? '')
                                              .toString();

                                      // ✅ 거래 상태에 따른 뱃지 색상/텍스트 결정
                                      final isCompleted =
                                          transactionStatus == 'completed';
                                      final isAccepted =
                                          isAuthorPost || status == 'accepted';

                                      String statusText;
                                      Color bgColor;
                                      Color borderColor;
                                      Color textColor;

                                      if (isCompleted) {
                                        statusText = '거래 완료';
                                        bgColor = Colors.blue.shade100;
                                        borderColor = Colors.blue.shade300;
                                        textColor = Colors.blue.shade900;
                                      } else if (isAccepted) {
                                        statusText = '거래 중';
                                        bgColor = Colors.amber.shade100;
                                        borderColor = Colors.amber.shade300;
                                        textColor = Colors.amber.shade900;
                                      } else {
                                        statusText = '지원 완료';
                                        bgColor = Colors.green.shade100;
                                        borderColor = Colors.green.shade300;
                                        textColor = Colors.green.shade700;
                                      }

                                      return Container(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 8.w, vertical: 4.h),
                                        decoration: BoxDecoration(
                                          color: bgColor,
                                          borderRadius:
                                              BorderRadius.circular(12.r),
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: Text(
                                          statusText,
                                          style: TextStyle(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w600,
                                            fontFamily: 'NotoSansKR',
                                            color: textColor,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                else
                                  GestureDetector(
                                    onTap: () =>
                                        _showPostOptions(context, post),
                                    child: Icon(
                                      Icons.more_vert,
                                      size: 20.sp,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ],
                          ),

                          SizedBox(height: 8.h),

                          // 두 번째 줄: 가격과 장소 (같은 열)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // 가격 (왼쪽)
                              if (payInfo.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    payInfo,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFFF6B35),
                                      fontFamily: 'NotoSansKR',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                              else
                                const SizedBox.shrink(),

                              // 장소 (오른쪽)
                              if (localAddress.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    localAddress,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey[500],
                                      fontFamily: 'NotoSansKR',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                              else
                                const SizedBox.shrink(),
                            ],
                          ),

                          SizedBox(height: 6.h),

                          // 세 번째 줄: 등록시간과 조회수 (같은 열)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // 등록시간 (왼쪽)
                              if (timeAgo.isNotEmpty)
                                Text(
                                  timeAgo,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: Colors.grey[500],
                                    fontFamily: 'NotoSansKR',
                                  ),
                                )
                              else
                                const SizedBox.shrink(),

                              // 조회수 (오른쪽)
                              Row(
                                children: [
                                  Icon(
                                    Icons.visibility_outlined,
                                    size: 14.sp,
                                    color: Colors.grey.shade500,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    views,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey[500],
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ];

          // ✅ 내 글 라벨 (카드 우측 하단)
          if (isMyPost) {
            stackChildren.add(
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAB349),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(8.r),
                      bottomRight: Radius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    '내 글',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            );
          }

          // 거래 완료 상태인 경우 회색 오버레이 추가
          if (isCompleted) {
            stackChildren.add(
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Center(
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade800,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        '거래 완료',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          // 숨김 상태인 경우 회색 오버레이 추가 (작성자 본인에게만 표시)
          final isHidden = post['is_hidden'] == 1 || post['is_hidden'] == true;
          if (isHidden && !isCompleted) {
            stackChildren.add(
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => _showPostOptions(context, post),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 16.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          '숨김',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return Stack(
            children: stackChildren,
          );
        },
      ),
    );
  }

  // 톱니바퀴 클릭 시 바텀시트 표시
  void _showPostOptions(BuildContext context, Map<String, dynamic> post) async {
    // 작성자 여부 확인
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    final corpId = prefs.getString('corpId');

    final authorType = post['author_type']?.toString();
    final authorUserId = post['author_user_id']?.toString();
    final authorCorpId = post['author_corp_id']?.toString();

    final bool isAuthor = (authorType == 'user' &&
            authorUserId == userId &&
            widget.currentUserType == 'user') ||
        (authorType == 'corp' &&
            authorCorpId == corpId &&
            widget.currentUserType == 'corp');

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16.r),
              topRight: Radius.circular(16.r),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 헤더 (닫기 버튼)
              Padding(
                padding: EdgeInsets.only(right: 12.r, top: 8.r),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Icon(
                        Icons.close,
                        size: 22.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),

              // 포스트 숨기기/해제 (작성자만 표시)
              if (isAuthor)
                Builder(
                  builder: (context) {
                    final isHidden =
                        post['is_hidden'] == 1 || post['is_hidden'] == true;
                    return ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      leading: Icon(
                        isHidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.grey.shade700,
                        size: 22.sp,
                      ),
                      title: Text(
                        isHidden ? '숨기기 해제' : '포스트 숨기기',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: 'NotoSansKR',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        if (isHidden) {
                          _unhidePost(post['id'].toString());
                        } else {
                          _hidePost(post['id'].toString());
                        }
                      },
                    );
                  },
                ),

              // 신고하기 (작성자가 아닌 경우에만 표시)
              if (!isAuthor)
                ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    Icons.flag_outlined,
                    color: Colors.red.shade400,
                    size: 22.sp,
                  ),
                  title: Text(
                    '신고하기',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: 'NotoSansKR',
                      fontWeight: FontWeight.w500,
                      color: Colors.red.shade400,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    // 신고 다이얼로그 표시
                    final reporterId = widget.currentUserType == 'user'
                        ? (_currentUserId ?? '')
                        : (_currentCorpId ?? '');
                    final postTitle = post['title']?.toString() ?? '제목 없음';

                    ReportDialog.showPostReport(
                      context: context,
                      reporterId: reporterId,
                      reporterType: widget.currentUserType,
                      postId: post['id'].toString(),
                      postTitle: postTitle,
                    );
                  },
                ),

              // SafeArea 하단 여백
              SafeArea(
                top: false,
                child: SizedBox(height: 4.h),
              ),
            ],
          ),
        );
      },
    );
  }

  // 히스토리 필터 탭 위젯
  Widget _buildHistoryFilterTabs() {
    final filters = ['모두', '진행 중', '완료', '취소'];

    return Container(
      color: Color(0xFFF5F5F5), // category_user_page와 동일한 배경색
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
      child: Row(
        children: filters.map((filter) {
          final isSelected = historyFilter == filter;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  historyFilter = filter;
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Color(0xFFE8E8E8), // category_user_page와 동일한 색상
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    // 3D 뉴모피즘 스타일 그림자 (category_user_page와 동일)
                    BoxShadow(
                      color: Colors.grey.shade400,
                      offset: Offset(2.w, 2.h),
                      blurRadius: 5.r,
                      spreadRadius: 1.w,
                    ),
                    BoxShadow(
                      color: Colors.white,
                      offset: Offset(-2.w, -2.h),
                      blurRadius: 2.r,
                      spreadRadius: 1.w,
                    ),
                  ],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: isSelected ? Color(0xFFEAB349) : Colors.grey[700],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 히스토리 탭: 지원한 게시물 + 작성자가 수락한 게시물
  Widget _buildHistoryTab() {
    // 지원한 게시물 또는 작성자가 수락한 지원이 있는 게시물 필터링
    List<Map<String, dynamic>> appliedPosts = posts.where((p) {
      final postId = p['id']?.toString();
      if (postId == null || !_appliedPostIds.contains(postId)) return false;

      // 히스토리 필터 적용
      if (historyFilter == '모두') return true;

      // ✅ 지원자 입장: application_status 사용
      // ✅ 작성자 입장: author_accepted_status 사용 (지원을 수락한 경우)
      final isAuthorPost = p['author_accepted_apply_id'] != null;

      final status = isAuthorPost
          ? (p['author_accepted_status'] ?? 'accepted').toString()
          : (p['application_status'] ?? 'applied').toString();
      final transactionStatus = isAuthorPost
          ? (p['author_transaction_status'] ?? '').toString()
          : (p['transaction_status'] ?? '').toString();

      switch (historyFilter) {
        case '진행 중':
          // 진행 중: applied, accepted 상태이면서 transaction_status가 completed가 아닌 경우
          return (status == 'applied' || status == 'accepted') &&
              transactionStatus != 'completed' &&
              transactionStatus != 'cancelled';
        case '완료':
          // 완료: transaction_status가 completed이거나 application_status가 completed인 경우
          return transactionStatus == 'completed' || status == 'completed';
        case '취소':
          return status == 'cancelled' ||
              status == 'rejected' ||
              transactionStatus == 'cancelled';
        default:
          return true;
      }
    }).toList();

    // ✅ 검색 및 정렬 적용
    appliedPosts = getFilteredAndSortedPosts(appliedPosts);

    return Column(
      children: [
        // 히스토리 필터 탭
        _buildHistoryFilterTabs(),

        // 히스토리 리스트
        Expanded(
          child: appliedPosts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history, size: 80.sp, color: Colors.grey),
                      SizedBox(height: 16.h),
                      Text(
                        '지원/매칭 히스토리',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        '아직 히스토리가 없습니다.',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.grey[600],
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  itemCount: appliedPosts.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final p = appliedPosts[index];
                    return _buildPostCard(p, isHistory: true);
                  },
                ),
        ),
      ],
    );
  }

  // 스켈레톤 리스트 UI
  Widget _buildSkeletonList() {
    return Column(
      children: [
        // 필터 탭 스켈레톤
        Container(
          color: Color(0xFFF5F5F5), // category_user_page와 동일한 배경색
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
          child: Row(
            children: List.generate(
              4,
              (index) => Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    width: 70.w,
                    height: 32.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 리스트 스켈레톤
        Expanded(
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              itemCount: 8,
              separatorBuilder: (_, __) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 100.w,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12.r),
                                  bottomLeft: Radius.circular(12.r),
                                  topRight: Radius.circular(20.r),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(12.r),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                    height: 16.h,
                                    width: 150.w,
                                    color: Colors.white),
                                SizedBox(height: 8.h),
                                Container(
                                    height: 12.h,
                                    width: 180.w,
                                    color: Colors.white),
                                SizedBox(height: 8.h),
                                Container(
                                    height: 10.h,
                                    width: 50.w,
                                    color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
