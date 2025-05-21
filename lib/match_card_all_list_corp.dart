import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:trustjob/match_card_corp.dart'; // 상세 페이지
import 'package:trustjob/components/top_navigation_bar_nomal_form.dart';
import 'package:trustjob/components/bottom_navigation_bar_corp.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 상단 import

const Duration kCacheDuration = Duration(minutes: 10);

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

  // 🔹 서버에서 불러온 전체 매칭 데이터를 저장할 리스트
  List<Map<String, dynamic>> _allData = [];

  // 🔹 로딩 상태 관리
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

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
    // 필요시 블라인드 기록도 초기화
    // _unblindedIds.clear();
    // _prefs.remove('unblind_${widget.xxx}');

    final shuffled = List<Map<String, dynamic>>.from(recommendedList)
      ..shuffle();
    _cachedRecommendedList = shuffled.take(10).toList();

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
          "http://43.203.226.194:3000/matching_corp_user/company?corpId=${widget.corpId}");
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
        selectedMenu: '카드 리스트',
      ),
      body: Column(
        children: [
          // 상단 고정 바
          const FixedBar(),
          // 상단 제목
          TopNavigationBarNomalForm(title: widget.title),

          // 탭바 (3개)
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.purple,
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
                _buildGridView(displayRecommended, blind: true), // 추천 ‼
                _buildGridView(appliedList, blind: false), // 지원
                _buildGridView(likedList, blind: false), // 찜
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// (B) 그리드 뷰 (기존과 동일)
  Widget _buildGridView(List<Map<String, dynamic>> dataList,
      {required bool blind}) {
    return Container(
      color: const Color(0xFFF5F5F5),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        // 2열 그리드
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 2열
          crossAxisSpacing: 10, // 카드 사이 좌우 간격
          mainAxisSpacing: 10, // 카드 사이 상하 간격
          childAspectRatio: 0.5,
        ),
        itemCount: dataList.length,
        itemBuilder: (context, index) {
          final item = dataList[index];
          final id = item['userId']?.toString() ?? index.toString();
          final isBlind = blind && // 🔹 blind 모드일 때만
              index >= 5 && // 6번째 카드부터
              !_unblindedIds.contains(id);

          // [추가] birthdate → age 계산
          final birthdate = item['birthdate'];
          if (birthdate != null &&
              birthdate is String &&
              birthdate.isNotEmpty) {
            final parsed = DateTime.tryParse(birthdate);
            if (parsed != null) {
              int age = DateTime.now().year - parsed.year;
              // 생일 미도래 시 -1
              if (DateTime.now().month < parsed.month ||
                  (DateTime.now().month == parsed.month &&
                      DateTime.now().day < parsed.day)) {
                age--;
              }
              item['age'] = age.toString();
            }
          }

          // 첫 번째 아이템만 BEST 표기
          return _buildCard(context, item, index, id, isBlind);
        },
      ),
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
          setState(() => _unblindedIds.add(id));
          _prefs.setStringList(
            // 🔹 영구 저장
            'unblind_${widget.corpId}',
            _unblindedIds.toList(),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[400],
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Center(
        child: Icon(Icons.lock, size: 48, color: Colors.white),
      ),
    );
  }

  Widget _buildActualCard(Map<String, dynamic> item) {
    // matchScore 추출
    final int totalScore = _extractTotalScore(item['matchScore']);

    // 지원자 이름 / 나이 / 지원업무
    final String userName = item['userName'] ?? "이름 없음";
    final String age = item['age'] ?? "연령 모름";
    final bool isLiked = item['isLiked'] ?? false;
    final bool hasApplied = item['hasApplied'] ?? false;
    final String? userImage = item['userImage'];
    final dynamic userExp = item['userExp'];
    // userExp 표시용 문자열
    String userExpString = "";
    if (userExp is List) {
      userExpString = userExp.join(", ");
    } else if (userExp is String) {
      userExpString = userExp;
    } else {
      userExpString = "없음";
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 3),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 지원자 이름
                Text(
                  '지원자 이름: $userName',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // 나이
                Text(
                  '연령: $age',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),

                // 지원 업무 (보라색 버튼들)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '지원 업무: ',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(child: _buildUserExpButtons(userExp)),
                  ],
                ),

                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 보라색 둥근 모서리 버튼들 (userExp)
  Widget _buildUserExpButtons(dynamic userExp) {
    if (userExp is List) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: userExp.map((expItem) {
          return _buildPurpleButton(expItem.toString());
        }).toList(),
      );
    } else if (userExp is String) {
      // 문자열 하나만 있는 경우
      return _buildPurpleButton(userExp);
    } else {
      return const Text("지원 업무 없음");
    }
  }

  Widget _buildPurpleButton(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.orange, // 예: 오렌지(기존 코드상)
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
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
