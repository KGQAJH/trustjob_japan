import 'dart:async';
import 'dart:io'; // Add this at the top of your file
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'components/add_frame.dart';
import 'popup/popup_add_career.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_2.dart'; // 유저 2페이지
import 'user_career_input_1.dart'; // ✅ 추가: 학력 입력 페이지 (뒤로가기용)
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; // ✅ Uint8List 사용 가능해짐
import 'components/top_navigation_bar_nomal_form.dart';
import 'user_career_input_4_1.dart';
import 'user_career_input_3.dart';

class UserCareerInput extends StatefulWidget {
  final String userId; // ✅ 이 줄 추가

  const UserCareerInput({Key? key, required this.userId}) : super(key: key);

  @override
  UserCareerInputState createState() => UserCareerInputState();
}

// State 클래스 이름을 public으로 변경
class UserCareerInputState extends State<UserCareerInput> {
  final _fileKey = GlobalKey<UserCareerUploadFileJobState>();

  List<int> widgetGroupKeys = [];
  int currentKey = 0;
  int groupCount = 0;

  final int groupLimit = 2;

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  bool _isDialogOpen = false;
  List<Map<String, dynamic>> uploadedFiles = []; // 👈 State 클래스에 선언

  void _handleUpload(Map<String, dynamic> info) {
    setState(() {
      uploadedFiles.removeWhere((f) => f['fileType'] == info['fileType']);
      uploadedFiles.add(info); // education 정보 저장
    });
    _saveCachedData(); // ✅ 자동 저장
  }

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input1";

  bool _isSaving = false;

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userId'); // ← null 이면 그대로 null
    debugPrint("[DART] _getUserId() → $uid"); // ★ 로그 추가
    return uid;
  }

  // 경력 데이터를 저장하는 메서드
  Future<void> _saveCareerToDatabase(Map<String, String?> careerData) async {
    try {
      final userId = await _getUserId();
      if (userId == null) return;

      final requestData = {
        "userId": userId,
        "careerList": [
          careerData.map((k, v) => MapEntry(k, v ?? "")),
        ],
      };

      final url = Uri.parse("$serverUrl/career");

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestData),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception("경력 데이터 저장 실패");
      }
    } catch (e) {
      throw e;
    }
    print("[_saveCareerToDatabase] 경력 데이터 저장 완료");
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    String userId = widget.userId.trim();
    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? ''; // 로그인 시 저장된 값
    }
    if (userId.isEmpty) {
      throw Exception("로그인 정보가 없습니다.");
    }
    final careerList = careers
        .where((c) =>
            c['company']?.toString().isNotEmpty == true &&
            c['task']?.toString().isNotEmpty == true &&
            c['duration']?.toString().isNotEmpty == true)
        .map((c) => {
              'company': c['company'],
              'task': c['task'],
              'duration': c['duration'],
            })
        .toList();

    try {
      // ✅ 2. 경력 저장
      if (careers.isNotEmpty) {
        final careerResponse = await http.post(
          Uri.parse('$serverUrl/career'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'careerList': careerList, // ✅ 이 부분이 핵심입니다
          }),
        );

        if (careerResponse.statusCode != 200) {
          throw Exception('경력 저장 실패');
        }
      }
    } catch (e) {
      debugPrint('저장 실패: $e');
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("저장 오류"),
          content: Text("데이터 저장 중 오류가 발생했습니다.\n${e.toString()}"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("확인")),
          ],
        ),
      );
    }
  }

  // 외부에서 호출할 수 있는 public 메서드
  Future<void> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    groupCount++; // 그룹 카운트 동기화
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          // 경력 데이터 복원
          careers.clear();
          List<dynamic> careerList = data['careers'] ?? [];
          for (var career in careerList) {
            careers.add({
              'company': career['company'] ?? "",
              'task': career['task'] ?? "",
              'duration': career['duration'] ?? "",
            });
          }
          careerCount = careers.length;

          // 업로드된 파일 정보 복원
          uploadedFiles =
              List<Map<String, dynamic>>.from(data['uploadedFiles'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (page1_2): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    final data = {
      'careers': careers,
      'uploadedFiles': uploadedFiles,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page1_2): $cacheKey');
  }

  /// 여기에 추가 → [ 외부에서 학력/경력 데이터를 초기값으로 세팅하기 위한 메서드 ]
  void setData(Map<String, dynamic> userData) {
    setState(() {
      // 경력 초기화
      careers.clear();
      List<dynamic> careerList = userData['user_career'] ?? [];
      for (var career in careerList) {
        careers.add({
          'company': career['company'] ?? "",
          'task': career['task'] ?? "",
          'duration': career['duration'] ?? "",
        });
      }
    });
  }

  List<Map<String, String>> getCareerList() {
    print("[getCareerList] 현재 careers 리스트: $careers");

    return careers;
  }

  List<String> _getItems(String level) {
    switch (level) {
      case "중학교":
      case "고등학교":
        return ["졸업", "졸업 예정", "자퇴", "검정고시"];
      case "대학교":
      case "대학원":
        return ["졸업", "졸업 예정", "자퇴", "휴학"];
      default:
        return [];
    }
  }

  void _onMainComboBoxChanged(String? value) {
    if (value != null) {
      setState(() {});
    }
  }

  void _showPopupAddCareer(
      {Map<String, String>? existingCareer, int? index}) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => PopupAddCareer(
        existingCareer: existingCareer,
      ),
    );
    _isDialogOpen = false;
    if (result != null && mounted) {
      setState(() {
        if (index != null) {
          careers[index] = result;
        } else {
          careers.add(result);
          careerCount++;
        }
      });
      _saveCachedData(); // ✅ 자동 저장
    }
  }

  Widget _buildCareerItem(Map<String, String> career, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFC2C2C2), width: 0.5),
          color: Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Text(
                        "회사명",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: 70),
                      Expanded(
                        child: Text(
                          career['company']!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Colors.black,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showPopupAddCareer(
                            existingCareer: career, index: index);
                      },
                      child: const Icon(
                        Icons.edit,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "근무 기간",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 52),
                Row(
                  children: [
                    Text(
                      career['duration']!.split('~')[0].trim(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.normal,
                        color: Colors.black,
                      ),
                    ),
                    const Text(" ~ ",
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.black)),
                    career['duration']!.contains("재직 중")
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: Color.fromARGB(255, 0, 0, 0),
                              border: Border.all(
                                  color: const Color.fromARGB(255, 82, 17, 162),
                                  width: 0.3),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Text(
                              '재직 중',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color.fromARGB(255, 255, 255, 255),
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          )
                        : Text(
                            career['duration']!.split('~')[1].trim(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.normal,
                              color: Colors.black,
                            ),
                          ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "담당 업무",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(width: 50),
                Text(
                  career['task']!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '구직자 상세정보',
        ), // ← 이 부분이 top_navigation_bar입니다.
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            padding: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 255, 253, 253),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min, // 중요: 내용만큼만 높이 차지
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  color: const Color.fromARGB(255, 255, 253, 253),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 경력입력 헤더
                      const Padding(
                        padding: EdgeInsets.only(left: 0, bottom: 0),
                        child: Text(
                          "3.경력/자격증/포트폴리오",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      ...careers
                          .asMap()
                          .entries
                          .map((entry) =>
                              _buildCareerItem(entry.value, entry.key))
                          .toList(),
                      const SizedBox(height: 20),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 25),
                        child: AddFrame(
                          text: "+ 경력 추가하기",
                          limit: careerLimit,
                          currentCount: careers.length,
                          onAddFrame: () {
                            if (careers.length < careerLimit) {
                              _showPopupAddCareer();
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      UserCareerUploadFileJob(
                        key: _fileKey,
                        onUploadSuccess: _handleUpload,
                      ), // ▼ 새로 추가되는 부분
                      const SizedBox(width: 10),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                            // ✅ 진행 상태를 학력 입력으로 되돌리기
                            final prefs = await SharedPreferences.getInstance();
                            final userId =
                                prefs.getString('userId') ?? widget.userId;
                            if (userId.isNotEmpty) {
                              await prefs.setString(
                                  'career_input_progress_$userId', 'career_1');
                              debugPrint('📍 진행 상태 되돌림: career_1 (학력 입력)');
                            }

                            if (mounted) {
                              // ✅ 학력 입력 페이지로 이동
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      UserEducationInput(userId: userId),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey),
                          child: const Text("뒤로"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (_isSaving) return; // 중복 클릭 방지
                            await _fileKey.currentState?.uploadFilesToServer();

                            await saveDataToServer(); // 1️⃣ 실제 서버 저장

                            // ✅ 경력 입력 진행 상태 저장
                            final prefs = await SharedPreferences.getInstance();
                            final userId =
                                prefs.getString('userId') ?? widget.userId;
                            if (userId.isNotEmpty) {
                              await prefs.setString(
                                  'career_input_progress_$userId',
                                  'career_2_2');
                              debugPrint('📍 진행 상태 저장: career_2_2');
                            }

                            if (mounted) {
                              Navigator.of(context)
                                  .push(_createCardRoute()); // 2️⃣ 성공 시 이동
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFFEAB349)),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text("저장"),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom safe area padding for Android navigation bar
                SizedBox(
                  height: MediaQuery.of(context).viewPadding.bottom + 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 카드 회전 애니메이션이 포함된 라우트
Route _createCardRoute() {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 700),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const UserCareerInputJob(), // 이동할 다음 페이지
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final rotate = Tween(begin: -1.0, end: 0.0).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeInOut),
      );
      return AnimatedBuilder(
        animation: rotate,
        child: child,
        builder: (context, child) {
          final angle = rotate.value * 3.1416 / 2;
          return Transform(
            transform: Matrix4.rotationY(angle),
            alignment: Alignment.center,
            child: child,
          );
        },
      );
    },
  );
}
