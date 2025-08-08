//회사 로그인 상태 (유저 리스트 노출)

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/match_card_corp.dart'; // 상세 페이지
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 상단 import
import 'string_list_parser.dart';
import 'components/big_ads.dart'; // AdSlider import
import 'components/community_posts_corp.dart'; // ⭐ 새로 추가
import 'components/ads_card.dart'; // ⭐ 새로 추가
import 'components/search_nearby_button_corp.dart';
import 'popup/popup_coin_confirm.dart';
import 'components/ads_user.dart';

// 갱신시간 변경//
const Duration kCacheDuration = Duration(minutes: 1);

class MatchCardAllListCorp extends StatefulWidget {
  final String title;
  final String corpId; // 'data' 대신 corpId만 받음

  const MatchCardAllListCorp({
    Key? key,
    required this.title,
    required this.corpId,
  }) : super(key: key);

  @override
  _MatchCardAllListCorpState createState() => _MatchCardAllListCorpState();
}

class _MatchCardAllListCorpState extends State<MatchCardAllListCorp>
    with SingleTickerProviderStateMixin {
  // ─── 상단에 추가된 캐시 관련 변수 ───
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];
  // 블라인드 해제된 카드 ID 저장
  Set<String> _unblindedIds = {};
  late SharedPreferences _prefs; // 🔹 추가

  late TabController _tabController;
  static const _coinCost = 200; // 카드 1장 오픈 시 소모 코인
  static const _productId = 'coin_2000'; // 코인 종류
  late final String _corpId; // 타입 변경
  bool _busy = false; // 연타 방지 플래그 추가

  // 🔹 서버에서 불러온 전체 매칭 데이터를 저장할 리스트
  List<Map<String, dynamic>> _allData = [];

  // 🔹 로딩 상태 관리
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _corpId = widget.corpId;

    _tabController = TabController(length: 3, vsync: this);

    // 🔄 탭 이동 시 "찜한 지원자" 탭이면 데이터를 새로고침
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        // 캐시가 없거나, 캐시가 만료됐을 때만 서버 호출
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });
    _initialize(); // 🔹 prefs + 데이터 동시 초기화

    _fetchDataFromServer();
  }

  Future<void> _initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _unblindedIds =
        _prefs.getStringList('unblind_${widget.corpId}')?.toSet() ?? {};

    // 이전에 저장된 캐시 정보 불러오기
    final ts = _prefs.getInt('cache_time_${widget.corpId}');
    if (ts != null) {
      _cacheTime = DateTime.fromMillisecondsSinceEpoch(ts);
      final jsonList = _prefs.getString('cache_list_${widget.corpId}');
      if (jsonList != null) {
        _cachedRecommendedList =
            (jsonDecode(jsonList) as List).cast<Map<String, dynamic>>();
      }
    }

    // 이 시점에 _fetchDataFromServer()는 캐시 만료 여부에 따라 호출됩니다
    await _fetchDataFromServer();
  }

  void _onLikeChanged(String userId, bool isLiked) {
    setState(() {
      // _allData 전체에서 갱신
      final index =
          _allData.indexWhere((item) => item['userId'].toString() == userId);
      if (index != -1) {
        _allData[index]['isLiked'] = isLiked;
      }

      // 추천 캐시(_cachedRecommendedList)에도 반영
      final cacheIndex = _cachedRecommendedList
          .indexWhere((item) => item['userId'].toString() == userId);
      if (cacheIndex != -1) {
        _cachedRecommendedList[cacheIndex]['isLiked'] = isLiked;
      }
    });
  }

  // ─── 새롭게 추가된 캐시 반환 메서드 ───
  List<Map<String, dynamic>> _getDisplayRecommended(
      List<Map<String, dynamic>> recommendedList) {
    // 1) 캐시 유효 기간 안이면 기존 캐시 그대로
    if (_cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < kCacheDuration) {
      return _cachedRecommendedList;
    }

    // 2) 캐시 만료 시에만 새로 갱신
    _cacheTime = DateTime.now();

    // 2-1) 10개 랜덤 추출
    final shuffled = List<Map<String, dynamic>>.from(recommendedList)
      ..shuffle();
    final list10 = shuffled.take(10).toList();

    // 2-2) ▸ 언블라인드·블라인드 분리
    final opened = <Map<String, dynamic>>[];
    final closed = <Map<String, dynamic>>[];

    for (final item in list10) {
      final id = item['corpId']?.toString() ?? '';
      if (_unblindedIds.contains(id)) {
        opened.add(item);
      } else {
        closed.add(item);
      }
    }

    // 2-3) 앞 5장 오픈 카드 보장
    while (opened.length < 5 && closed.isNotEmpty) {
      opened.add(closed.removeAt(0));
    }

    // 2-4) 최종 리스트 = opened(최소 5장) + 나머지 closed
    _cachedRecommendedList = [...opened, ...closed];

    // 3) 갱신된 캐시와 타임스탬프를 SharedPreferences에 저장
    _prefs.setInt(
        'cache_time_${widget.corpId}', _cacheTime!.millisecondsSinceEpoch);
    _prefs.setString(
      'cache_list_${widget.corpId}',
      jsonEncode(_cachedRecommendedList),
    );

    return _cachedRecommendedList;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// (A) 서버에서 매칭 데이터를 가져오는 함수
  Future<void> _fetchDataFromServer() async {
    try {
      // 예시: corpId를 사용한 API 경로 (프로젝트 API에 맞게 수정하세요)
      final url = Uri.parse(
          "http://15.165.253.125:3000/matching_corp_user/company?corpId=${widget.corpId}");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
          // List<dynamic> → List<Map<String,dynamic>> 변환
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        print("❌ 데이터 불러오기 실패: ${response.statusCode}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print("❌ 예외 발생: $e");
      setState(() => _isLoading = false);
    }
  }

  /// matchScore.total 추출 (안전)
  int _extractTotalScore(dynamic matchScore) {
    if (matchScore is int) {
      return matchScore;
    } else if (matchScore is Map<String, dynamic>) {
      return matchScore['total'] ?? 0;
    }
    return 0;
  }

  Future<bool> _consumeCoinAndUnblind() async {
    try {
      // 1) 현재 잔액 확인
      final balRes = await http.get(Uri.parse(
          'http://15.165.253.125:3000/purchase/corp/total_balance?corp_id=$_corpId'));
      final balJson = json.decode(balRes.body);
      final balance =
          int.tryParse(balJson['balance'].toString()) ?? 0; // ✅ 안전 변환

      if (balance < _coinCost) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('보유 코인이 부족합니다.')),
          );
        }
        return false;
      }

      // 2) 코인 차감 요청
      final res = await http.post(
        Uri.parse('http://15.165.253.125:3000/purchase/corp/use'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corp_id': int.tryParse(_corpId) ?? _corpId, // 문자열이면 int 로 변환
          'product_id': _productId,
          'use_quantity': _coinCost,
          'usage_type': 'blind_open'
        }),
      );

      final jsonBody = json.decode(res.body);
      if (jsonBody['success'] == true) return true;
    } catch (e) {
      debugPrint('❌ coin consume error $e');
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('코인 처리에 실패했습니다.')),
      );
    }
    return false;
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('알림'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('확인'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // (1) 로딩 중이면 로딩 화면
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 정렬 로직 제거: _allData 원본에서 바로 분리
    List<Map<String, dynamic>> recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    List<Map<String, dynamic>> appliedList = _allData
        .where((item) => (item['hasApplied'] ?? false) == true)
        .toList();
    List<Map<String, dynamic>> likedList =
        _allData.where((item) => (item['isLiked'] ?? false) == true).toList();

    // 캐시 또는 새 랜덤 10개 리스트
    List<Map<String, dynamic>> displayRecommended =
        _getDisplayRecommended(recommendedList);

    // (3) 실제 페이지 UI 구성
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '데일리',
        currentUserType: 'corp',
      ),
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 제목
          TopNavigationBarNomalFormMain(
            title: widget.title,
            currentUserType: widget.corpId,
          ),

          // 탭바 (3개)
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.black,
              tabs: const [
                Tab(text: "추천받은 지원자"),
                Tab(text: "지원한 지원자"),
                Tab(text: "찜한 지원자"),
              ],
            ),
          ),

          // 탭바 뷰 (3개)
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGridView(displayRecommended, blind: true), // 추천
                _gridOrEmpty(appliedList, blind: false), // 지원
                _gridOrEmpty2(likedList, blind: false), // 찜
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 카드 리스트가 비어 있을 때 "없음" 표시 - 지원한 지원자 탭
  Widget _gridOrEmpty(List<Map<String, dynamic>> list, {required bool blind}) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          '아직 지원자가 없어요!',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }
    return _buildGridView(list, blind: blind);
  }

  /// 카드 리스트가 비어 있을 때 "없음" 표시 - 찜한 지원자 탭
  Widget _gridOrEmpty2(List<Map<String, dynamic>> list, {required bool blind}) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          '지원자 찾기를 통하여 지원자를 찾아보세요!',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }
    return _buildGridView(list, blind: blind);
  }

  /// (B) 그리드 뷰 + 광고
  Widget _buildGridView(List<Map<String, dynamic>> dataList,
      {required bool blind}) {
    return CustomScrollView(
      slivers: [
        /* ────────────────── 카드 2열 그리드 ────────────────── */
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = dataList[index];
                final id = item['userId']?.toString() ?? index.toString();

                final isBlind =
                    blind && index >= 5 && !_unblindedIds.contains(id);

                /* birthdate → age 계산 */
                final birthdate = item['birthdate'] as String?;
                if (birthdate != null && birthdate.isNotEmpty) {
                  final parsed = DateTime.tryParse(birthdate);
                  if (parsed != null) {
                    int age = DateTime.now().year - parsed.year;
                    if (DateTime.now().month < parsed.month ||
                        (DateTime.now().month == parsed.month &&
                            DateTime.now().day < parsed.day)) {
                      age--;
                    }
                    item['age'] = age.toString();
                  }
                }

                return _buildCard(context, item, index, id, isBlind);
              },
              childCount: dataList.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.46,
            ),
          ),
        ),

        /* ─────────────────── 광고 배너 (AdSlider) ─────────────────── */
        /// ── 광고 영역(원본 사이즈 유지) ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: AdSlider(), // ← 광고 위젯
          ),
        ),

        /// 회사 광고 ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: AdComponentUser(
              userId: '',
              corpId: '',
            ), // ← 새 위젯
          ),
        ),

        /// ── 커뮤니티 게시판 (광고 바로 아래) ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: CommunityPostsCorp(), // ← 새 위젯
          ),
        ),

        /// ── 카드 광고 (게시판 하단) ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: CardAds(), // ← 새 위젯
          ),
        ),

        /// ── 니어 바로 가기 (카드 광고 하단) ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SearchNearbyButtonCorp(), // ← 새 위젯
          ),
        ),
      ],
    );
  }

  /// (C) 카드 UI (기존 로직 유지하되, allUsers는 _allData 사용)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    String id,
    bool isBlind,
  ) {
    final isUnblinded = _unblindedIds.contains(id);

    return GestureDetector(
      onTap: () async {
        if (isBlind && !_unblindedIds.contains(id)) {
          // ① 팝업 먼저 띄우기
          if (!mounted) return;
          showDialog(
            context: context,
            builder: (_) => CoinConfirmDialog(
              cost: _coinCost, // 200
              onConfirm: () async {
                // ② 확인 눌렀을 때만 코인 차감 & 오픈
                final ok = await _consumeCoinAndUnblind();
                if (!ok || !mounted) return;
                setState(() => _unblindedIds.add(id));
                _prefs.setStringList(
                    'unblind_${widget.corpId}', _unblindedIds.toList());
              },
            ),
          );
        } else {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MatchUserCardFromCorp(
                userId: item['userId'].toString(),
                corpId: widget.corpId,
                userData: item,
                matchScore: item['matchScore'],
                isLiked: item['isLiked'] ?? false,
                summaryText: item['summary'] ?? 'AI 요약 없음',
                allUsers: _allData,
                currentIndex: index,
                item: {},
                corpShortformUrl: item['corpShortformUrl'], // ★ 이 줄만 추가

                onLike: (bool liked) {
                  _onLikeChanged(item['userId'].toString(), liked);
                },
                adType: '', viewerId: '',
              ),
            ),
          );
        }
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: isBlind ? 0 : pi, end: isBlind ? 0 : pi),
        duration: const Duration(milliseconds: 500),
        builder: (context, angle, _) {
          final transform = Matrix4.rotationY(angle)..setEntry(3, 2, 0.001);
          final display = angle < pi / 2
              ? _buildBlindCard()
              : Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(pi),
                  child: _buildActualCard(item),
                );
          return Transform(
              alignment: Alignment.center,
              transform: transform,
              child: display);
        },
      ),
    );
  }

  Widget _buildBlindCard() {
    const gold = Color(0xFFFFD700); // 황금색

    return Container(
      decoration: BoxDecoration(
        color: Colors.black, // 검은색 배경
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: gold, width: 3), // 금색 테두리
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            /* 귀여운 물음표 (텍스트로 표현) */
            Text(
              '?',
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w900,
                color: gold,
                shadows: const [
                  Shadow(
                      offset: Offset(0, 2),
                      blurRadius: 4,
                      color: Colors.black54)
                ],
              ),
            ),
            const SizedBox(height: 16),
            /* 안내 문구 */
            const Text(
              '터치하여 나의 직원을 찾아보세요!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: gold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActualCard(Map<String, dynamic> item) {
    // matchScore 추출
    final int totalScore = _extractTotalScore(item['matchScore']);

    // 지원자 이름 / 나이 / 지원업무
    final String userName = item['userName'] ?? "이름 없음";
    final String age = item['age'] ?? "연령 모름";
    final int gender = item['gender'] ?? "연령 모름";
    final String address = item['address'] ?? "연령 모름";
    final String userWorkTypes = item['userWorkTypes'] ?? "";
    final bool isLiked = item['isLiked'] ?? false;
    final bool hasApplied = item['hasApplied'] ?? false;
    final String? userImage = item['userImage'];
    final userJobs = parseStringList(item['userJobs']);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        // ✨ 2-단(레이어) 그림자 → 입체감 ↑
        boxShadow: [
          // 부드러운 베이스 그림자
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
          // 짧고 진한 코어 그림자
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // 이미지 영역
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(10),
              topRight: Radius.circular(10),
            ),
            child: Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 240,
                  child: (userImage != null && userImage.isNotEmpty)
                      ? Image.network(
                          userImage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.person,
                            size: 80,
                            color: Colors.grey,
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          size: 80,
                          color: Colors.grey,
                        ),
                ),

                // ❤️ 하트 (찜한 유저일 때만 우측 상단)
                if (isLiked)
                  const Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(
                      Icons.favorite,
                      color: Colors.red,
                      size: 28,
                    ),
                  ),
              ],
            ),
          ),
          // 이미지 아래쪽 정보
          Padding(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 지원자 이름
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '지원자 주소: $address',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  Text(
                    '지원자 나이: $age',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  Text(
                    '성별: ${gender == 0 ? '남성' : '여성'}', // ✅ 올바른 문자열 보간
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),

                  Text(
                    '고용형태: $userWorkTypes',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // 지원 업무 (보라색 버튼들)
                  Wrap(
                    spacing: 8, // 항목 간 좌우 간격
                    runSpacing: 8, // 줄바꿈 시 위아래 간격
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        '지원 업무:',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ..._buildUserExpButtons(userJobs), // 🔶 버튼 리스트 spread
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 보라색 둥근 모서리 버튼들 (userExp)
  List<Widget> _buildUserExpButtons(dynamic userExp) {
    if (userExp is List) {
      return userExp
          .map<Widget>((expItem) => _buildblackButton(expItem.toString()))
          .toList();
    } else if (userExp is String) {
      // 문자열 하나만 있는 경우
      return [_buildblackButton(userExp)];
    } else {
      return [const Text("지원 업무 없음")];
    }
  }

  Widget _buildblackButton(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white, // 배경: 흰색
        border: Border.all(
          // ✅ 주황색 둥근 테두리
          color: Colors.orange,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(20), // 곡률 살짝 더 크게
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.orange,
          fontWeight: FontWeight.bold,
          fontSize: 8,
        ),
      ),
    );
  }
}

/// 상단 고정 바
class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
