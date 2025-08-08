//유저 로그인 상태 (회사 리스트 노출)

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/match_card_user.dart';
import 'package:trustjob/components/top_navigation_bar_nomal_form_main.dart';
import 'package:trustjob/components/bottom_nv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'string_list_parser.dart';
import 'components/big_ads.dart'; // AdSlider import
import 'components/community_posts.dart'; // ⭐ 새로 추가
import 'components/ads_card.dart'; // ⭐ 새로 추가
import 'components/search_nearby_button.dart';
import 'dart:async'; // ← Timer 사용
import 'components/ads_company.dart';

// 갱신시간 변경//
const Duration kCacheDuration = Duration(minutes: 1);

/// ✔ "데일리" 페이지
class MatchCardAllList extends StatefulWidget {
  // 기존: final List<Map<String, dynamic>> data; 제거
  final String title;
  final String userId;
  final String currentUserType; // ✅ 추가

  const MatchCardAllList({
    Key? key,
    required this.title,
    required this.userId,
    required this.currentUserType, // ✅ 추가
  }) : super(key: key);

  @override
  _MatchCardAllListState createState() => _MatchCardAllListState();
}

class _MatchCardAllListState extends State<MatchCardAllList>
    with SingleTickerProviderStateMixin {
  // ─── 상단에 추가된 캐시 관련 변수 ───
  DateTime? _cacheTime;
  List<Map<String, dynamic>> _cachedRecommendedList = [];

  // 블라인드 해제된 카드 ID 저장
  Set<String> _unblindedIds = {};

  late SharedPreferences _prefs; // 🔹 추가

  late TabController _tabController;

  /// 🔹 서버에서 가져온 매칭 데이터를 저장할 리스트
  List<Map<String, dynamic>> _allData = [];

  /// 🔹 로딩 중 여부
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    // 탭 인덱스 비교: '지원한 기업'(index 1)일 때만 새로고침
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        // 캐시가 없거나, 캐시가 만료됐을 때만 서버 호출
        if (_cacheTime == null ||
            DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
          _fetchDataFromServer();
        }
      }
    });

    _initAsync(); // 🔹 SharedPreferences  서버 동시 로드

    _fetchDataFromServer();
  }

// _initAsync 내부 수정
  Future<void> _initAsync() async {
    _prefs = await SharedPreferences.getInstance();

    final idKey = 'unblind_${widget.userId}';
    final list = _prefs.getStringList(idKey);
    print("[DEBUG] 불러온 unblindedIds: $list"); // ✅ 확인용 로그
    _unblindedIds = list?.toSet() ?? {};

    final ts = _prefs.getInt('cache_time_${widget.userId}');
    if (ts != null) {
      _cacheTime = DateTime.fromMillisecondsSinceEpoch(ts);
      final jsonList = _prefs.getString('cache_list_${widget.userId}');
      if (jsonList != null) {
        _cachedRecommendedList =
            (jsonDecode(jsonList) as List).cast<Map<String, dynamic>>();
      }
    }

    // 캐시 만료 시만 서버 데이터 불러오기
    if (_cacheTime == null ||
        DateTime.now().difference(_cacheTime!) >= kCacheDuration) {
      await _fetchDataFromServer();
    }

    setState(() {
      _isLoading = false;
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

    // 2-4) 최종 리스트 = opened(최소 5장)  나머지 closed
    _cachedRecommendedList = [...opened, ...closed];

    // 3) 갱신된 캐시와 타임스탬프를 SharedPreferences에 저장
    _prefs.setInt(
        'cache_time_${widget.userId}', _cacheTime!.millisecondsSinceEpoch);
    _prefs.setString(
      'cache_list_${widget.userId}',
      jsonEncode(_cachedRecommendedList),
    );

    return _cachedRecommendedList;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onApplyChanged(String corpId, bool applied) {
    setState(() {
      // (1) _allData 갱신
      _allData = _allData.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();

      // (2) _cachedRecommendedList도 같이 갱신
      _cachedRecommendedList = _cachedRecommendedList.map((item) {
        if (item['corpId'].toString() == corpId) {
          return {...item, 'applied': applied};
        }
        return item;
      }).toList();
    });
  }

  /// (A) 서버에서 매칭 데이터 불러오는 함수
  Future<void> _fetchDataFromServer() async {
    try {
      // 예시 API → 매칭 데이터: matching_user_corp?userId=xxx
      final url = Uri.parse(
          'http://15.165.253.125:3000/matching_user_corp?userId=${widget.userId}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final rawList = jsonDecode(response.body) as List<dynamic>;

        setState(() {
          // List<dynamic> → List<Map<String,dynamic>> 변환
          _allData = rawList.map((e) => e as Map<String, dynamic>).toList();
          _isLoading = false;
        });
      } else {
        print("서버 응답 에러: ${response.statusCode}");
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("데이터 불러오는 중 오류 발생: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// matchScore.total 안전 추출 함수
  int _extractTotalScore(dynamic matchScore) {
    if (matchScore is int) {
      return matchScore;
    } else if (matchScore is Map<String, dynamic>) {
      return matchScore['total'] ?? 0;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    // (1) 로딩 중이면 로딩 화면 표시
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 수정 (모든 추천 기업 대상)
    List<Map<String, dynamic>> recommendedList =
        _allData.where((item) => (item['applied'] ?? false) == false).toList();
    List<Map<String, dynamic>> appliedList =
        _allData.where((item) => (item['applied'] ?? false) == true).toList();

    // 캐시 또는 새 랜덤 10개 리스트
    List<Map<String, dynamic>> displayRecommended =
        _getDisplayRecommended(recommendedList);

    // (3) 실제 페이지 렌더링
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: '데일리',
        currentUserType: widget.currentUserType, // 'corp' 또는 'user'
      ),
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 제목(Info 버전 유지)
          TopNavigationBarNomalFormMain(
            title: widget.title,
            currentUserType: widget.currentUserType,
          ),
          // 탭바
          Container(
            color: Colors.white, // 탭바 뒤 배경
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.black, // 탭 선택 시 밑줄 색상
              tabs: const [
                Tab(text: "추천받은 기업"),
                Tab(text: "지원한 기업"),
              ],
            ),
          ),

          // 탭바 뷰
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 첫 번째 탭: 추천받은 기업
                _buildGridView(displayRecommended,
                    blind:
                        true), // 추천(블라인드 모드)                // 두 번째 탭: 지원한 기업
                _gridOrEmpty(appliedList, blind: false), // 지원
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 카드 리스트가 비어 있을 때 "없음" 표시
  Widget _gridOrEmpty(List<Map<String, dynamic>> list, {required bool blind}) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          '아직 지원한 기업이 없어요 기업을 찾아보세요!',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }
    return _buildGridView(list, blind: blind);
  }

  /// dataList를 그리드로 보여주는 부분 (원본과 동일)
  Widget _buildGridView(List<Map<String, dynamic>> dataList,
      {required bool blind}) {
    return CustomScrollView(
      slivers: [
        /// ── 카드 그리드 ──
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = dataList[index];
                final id = item['corpId']?.toString() ?? index.toString();
                final isBlind =
                    blind && index >= 5 && !_unblindedIds.contains(id);

                return _buildCard(
                  context,
                  item,
                  index,
                  isBest: false,
                  id: id,
                  isBlind: isBlind,
                );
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
            child: AdComponent(
              corpId: '',
              userId: '',
            ), // ← 새 위젯
          ),
        ),

        /// ── 커뮤니티 게시판 (광고 바로 아래) ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: CommunityPosts(), // ← 새 위젯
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
            child: SearchNearbyButton(), // ← 새 위젯
          ),
        ),
      ],
    );
  }

  /// 각 아이템을 카드로 렌더링 (원본 동일)
  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index, {
    required bool isBest,
    required String id,
    required bool isBlind,
  }) {
    return GestureDetector(
      onTap: () async {
        if (isBlind && !_unblindedIds.contains(id)) {
          setState(() => _unblindedIds.add(id));
          await _prefs.setStringList(
            'unblind_${widget.userId}',
            _unblindedIds.toList(),
          );
          return; // 블라인드 해제만 하고 상세 페이지 진입 안함
        }

        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MatchUserCardUnified(
              item: item,
              userId: widget.userId,
              allCorps: _allData,
              currentIndex: index,
              onApplyChanged: _onApplyChanged,
              adType: '',
            ),
          ),
        );

        if (result == true) {
          _fetchDataFromServer();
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
              '터치하여 나의 기업을 찾아보세요!',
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
    final String corpName = item['corpName'] ?? "이름 없음";
    final String corpAdrees = item['corpAdrees'] ?? "주소 없음";
    final String category = item['category'] ?? "";

    final String employee = item['employee'] ?? "";
    final String sales = item['sales'] ?? "";

    final bool isApplied = item['applied'] ?? false;
    final String? corpImage = item['corpImage1'];
    final dynamic corpJobs = item['corpJobs'];

    //string_list_parser.dart에서 가지고 올 시 아래 코드 사용//
    final jobs = parseStringList(item['corpJobs']);
    //string_list_parser.dart에서 가지고 올 시 위 코드 사용//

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
          // (A) 이미지  지원완료 뱃지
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
                  child: (corpImage != null && corpImage.isNotEmpty)
                      ? Image.network(
                          corpImage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.business,
                                  size: 80, color: Colors.grey),
                        )
                      : const Icon(Icons.business,
                          size: 80, color: Colors.grey),
                ),
                if (isApplied)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        '지원 완료',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // (B) 텍스트 정보
          Padding(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$corpName',
                      style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold,
                        color: Colors.black, // ✅ 검정색으로 지정
                      )),
                  SizedBox(height: 4),
                  Text(
                    '주소: $corpAdrees',
                    style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold,
                      color: Colors.black, // ✅ 검정색으로 지정
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Text('회사업종: $category',
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold,
                        color: Colors.black, // ✅ 검정색으로 지정
                      )),
                  SizedBox(height: 4),
                  Text('회사 직원 수: $employee',
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold,
                        color: Colors.black, // ✅ 검정색으로 지정
                      )),
                  SizedBox(height: 4),
                  Text('연매출: $sales',
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold,
                        color: Colors.black, // ✅ 검정색으로 지정
                      )),
                  SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.start, // ← 버튼들도 왼쪽 정렬
                    spacing: 8, // 항목 간 좌우 간격
                    runSpacing: 8, // 줄바꿈 시 위아래 간격
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        '구인 직무:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.black,
                        ),
                      ),
                      ..._buildUserExpButtons(jobs), // 🔶 주황색 버튼 리스트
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
          .map<Widget>((exp) => _buildblackButton(exp.toString()))
          .toList();
    } else if (userExp is String) {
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
