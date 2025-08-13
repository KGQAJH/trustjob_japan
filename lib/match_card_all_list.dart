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
              childCount: min(6, dataList.length),
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              // ✅ 행 높이를 직접 지정. 기존 높이가 220이었다면 1.5배 = 330
              mainAxisExtent: 380,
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
    // ── MZ 톤 유틸 ─────────────────────────────────────────────
    String _ageFrom(String iso) {
      try {
        final d = DateTime.parse(iso);
        final now = DateTime.now();
        var age = now.year - d.year;
        if (now.month < d.month || (now.month == d.month && now.day < d.day))
          age--;
        return '$age세';
      } catch (_) {
        return '';
      }
    }

    String _shortRegion(String full) {
      final p = full.split(RegExp(r'\s+'));
      return p.length >= 2 ? '${p[0]} ${p[1]}' : full;
    }

    List<String> _mbtiLetters(String s) {
      final m = s.replaceAll(RegExp('[^A-Za-z]'), '').toUpperCase();
      if (m.length < 4) return [];
      return [m[0], m[1], m[2], m[3]];
    }

    Widget _pill(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F7F9),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.black26, width: 1),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // ✅ 텍스트 높이 안정화 (칩 높이 최소화)
            strutStyle: const StrutStyle(fontSize: 12, height: 1.2, leading: 0),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        );
    // 칩을 2줄까지만 배치하고 남으면 '…' 칩으로 줄임표 표시
    List<Widget> _limitedChips({
      required List<String> tokens, // 칩 텍스트 목록(이미 # 포함 또는 미포함 모두 OK)
      required double maxWidth, // 가용 폭
      int maxLines = 2,
      double spacing = 4, // Wrap spacing과 동일하게 맞춰야 정확
      double horizontalPadding = 6, // _pill의 좌우 패딩
      double borderWidth = 1, // _pill의 보더 두께
      TextStyle style =
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    }) {
      final children = <Widget>[];
      if (maxLines <= 0 || maxWidth <= 0) {
        return tokens.map((t) => _pill(t)).toList();
      }
      final painter = TextPainter(textDirection: TextDirection.ltr);
      double lineWidth = 0;
      int line = 1;

      for (final raw in tokens) {
        final text = raw; // '#문자' 등 이미 포맷된 값 사용
        painter.text = TextSpan(text: text, style: style);
        painter.layout(maxWidth: maxWidth);
        final chipW = painter.width + horizontalPadding * 2 + borderWidth * 2;

        final needSpacing = lineWidth > 0 ? spacing : 0;
        if (lineWidth + needSpacing + chipW > maxWidth) {
          // 다음 줄로
          line += 1;
          if (line > maxLines) {
            children.add(_pill('…')); // 줄임표 칩
            break;
          }
          lineWidth = 0;
        }
        if (lineWidth > 0) lineWidth += spacing;
        lineWidth = chipW;
        children.add(_pill(text));
      }
      return children;
    }

    // 특기 문자열 파서: 공백은 보존, 구분자는 콤마/세미콜론/슬래시/가운뎃점 등만
    List<String> _splitSpecialties(String raw) {
      final s = raw.trim();
      if (s.contains('#')) {
        // "#데이터 분석 #문제 해결" → ["데이터 분석","문제 해결"]
        return s
            .split(RegExp(r'\s*#\s*'))
            .map((t) =>
                t.replaceAll(RegExp(r'^[,，、;|/·•]+|[,，、;|/·•]+$'), '').trim())
            .where((t) => t.isNotEmpty)
            .toList();
      }
      // "데이터 분석, 문제 해결 / 커뮤니케이션" → 공백 보존
      return s
          .split(RegExp(r'\s*[,，、;|/·•/]\s*'))
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();
    }

    Widget _statusPill(String text, Color color) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.10), // 연한 배경
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color, width: 1),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            strutStyle: const StrutStyle(fontSize: 12, height: 1.2, leading: 0),
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        );

    Widget _hash(String text) => _pill('#$text');

    // ── 카드 고정 높이
    const double kCardH = 700;

    // 한 줄 라벨/값 (본문 12pt, 한 줄  …)
    Widget _line(String label, String value) {
      return Text.rich(
        TextSpan(children: [
          const TextSpan(
            text: '',
            style: TextStyle(fontSize: 12), // 라벨은 직접 넣지 않고 아래에서 구성
          ),
        ]),
      );
    }

    // 라벨/값을 한 줄로(라벨 굵게, 값 보통체)
    Widget _kv(String label, String value) {
      return Text.rich(
        TextSpan(children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        textHeightBehavior:
            const TextHeightBehavior(applyHeightToFirstAscent: false),
      );
    }

    // ── DB 값
    final String corpName = item['corpName'] ?? "이름 없음";
    final String corpAdrees = item['corpAdrees'] ?? "주소 없음";
    final String category = item['category'] ?? "";
    final String benefits = (item['workbenefits'] ?? '').toString();

    final String employee = item['employee'] ?? "";
    final String sales = item['sales'] ?? "";

    final String WorkTypes = (item['corpWorkTypes'] ?? '').toString();
    final String Pay = (item['workPay'] ?? '').toString();

    final bool isApplied = item['applied'] ?? false;
    final String? corpImage = item['corpImage1'];
    final dynamic corpJobs = item['corpJobs'];

    String career = (item['career'] ?? '').toString();
    if (career.isEmpty) {
      final cc = item['careerCount'];
      if (cc is num) career = cc > 0 ? '있음' : '없음';
    }

    final String userWorkTypes = (item['userWorkTypes'] ?? '').toString();
    final String userPay = (item['userPay'] ?? '').toString();

    final String Intro = (item['corpSelfIntro'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(minHeight: kCardH, maxHeight: kCardH),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ───────── 상단: 좌 사진 / 우 기본정보 ─────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 사진 (이미지처럼 살짝 작은 정사각)
              Container(
                width: 140,
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.black12),
                ),
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                child: (corpImage != null && corpImage.isNotEmpty)
                    ? Image.network(
                        corpImage,
                        width: 140,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Text(
                          '이미지 로드 실패',
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : const Text('사진 1번',
                        style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 24),
              // 우: 이름 헤더  기본 정보 라인
              Expanded(
                child: ConstrainedBox(
                  // 사진 높이와 비슷한 최소 높이만 보장, 내용이 많으면 자동 확장
                  constraints: const BoxConstraints(minHeight: 180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        corpName.isEmpty ? '이름' : corpName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16, // 제목
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _kv('기업 직종:', category),
                      const SizedBox(height: 10),
                      _kv('지역:', corpAdrees),
                      const SizedBox(height: 10),
                      _kv('직원수:', employee),
                      const SizedBox(height: 10),
                      _kv('연매출:', sales),
                      const SizedBox(height: 10),
                      if (benefits.isNotEmpty)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '회사복지:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  // ✅ 공백은 그대로 유지, 구분자는 콤마/기호만
                                  final tags = _splitSpecialties(benefits)
                                      .map((s) => '#$s') // 칩 라벨은 해시태그 스타일
                                      .toList();
                                  final chips = _limitedChips(
                                    tokens: tags,
                                    maxWidth: c.maxWidth,
                                    maxLines: 2,
                                    spacing: 4,
                                    horizontalPadding: 6,
                                    borderWidth: 1,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600),
                                  );
                                  return Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: chips,
                                  );
                                },
                              ),
                            ),
                          ],
                        )
                      else
                        _kv('특기:', '—'),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ───────── 구직정보 ─────────
          const Text(
            '💼 구인정보',
            style: TextStyle(
              fontSize: 16, // 제목
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
            ),
            child: Row(
              children: [
                // 3개 세그먼트를 한 줄에 배치, 각각 1줄  …
                Expanded(child: _kv('구직:', corpJobs)),
                const SizedBox(width: 12),
                Expanded(child: _kv('근로타입:', WorkTypes)),
                const SizedBox(width: 12),
                Expanded(child: _kv('연봉:', Pay)),
              ],
            ),
          ),

          const SizedBox(height: 5),

          // ───────── 자기소개서 ─────────
          const Text(
            '📝 회사소개서',
            style: TextStyle(
              fontSize: 16, // 제목
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
            ),
            child: Text(
              Intro,
              style: const TextStyle(fontSize: 12, color: Colors.black),
              maxLines: 1, // 자기소개서 줄 수
              overflow: TextOverflow.ellipsis,
              softWrap: true,
            ),
          ),
        ],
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
