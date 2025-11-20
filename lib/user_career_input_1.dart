import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/text_combo_box.dart';
import '../../components/career_textedit.dart';
import '../../components/calendar.dart';
import 'package:intl/intl.dart';
import 'input_data/user/0_upload_shape.dart'; // 유저 0페이지 (사진등록)
import 'input_data/user/2_input_career.dart'; // UserCareerInput
import '../input_data/user/user_career_input_4.dart'; // UserCareerUploadFile
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'dart:math' as math; // ⬅️ 파일 맨 위 import 구역에 삽입
import 'package:flutter_screenutil/flutter_screenutil.dart';

class UserEducationInput extends StatefulWidget {
  final String userId; // ✅ 이 줄 추가

  const UserEducationInput({Key? key, required this.userId, required})
      : super(key: key);

  @override
  UserEducationInputState createState() => UserEducationInputState();
}

// State 클래스 이름을 public으로 변경
class UserEducationInputState extends State<UserEducationInput> {
  final _fileKey = GlobalKey<UserCareerUploadFileState>();

  String selectedLevel = "중학교";
  String? selectedSubItem;
  String selectedDuration = "기간을 선택하세요";

  List<String> items = ["졸업", "졸업 예정", "자퇴", "검정고시"];
  List<int> widgetGroupKeys = [];
  List<Map<String, dynamic>> taxFiles = [];
  List<Map<String, dynamic>> uploadedFiles = []; // 👈 State 클래스에 선언

  void _handleUpload(Map<String, dynamic> info) {
    setState(() {
      uploadedFiles.removeWhere((f) => f['fileType'] == info['fileType']);
      uploadedFiles.add(info); // education 정보 저장
    });
    _saveCachedData(); // ✅ 자동 저장
  }

  int currentKey = 0;
  int groupCount = 0;

  final int groupLimit = 2;

  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];
  bool _isDialogOpen = false;

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input1";

  bool _isSaving = false;
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false; // 스크롤 상태

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userId'); // ← null 이면 그대로 null
    debugPrint("[DART] _getUserId() → $uid"); // ★ 로그 추가
    return uid;
  }

  //=== ⬇️ 이 위치에 붙여 넣기 =========================================
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (_, animation, __) =>
          const UserCareerInput(userId: ''), // 이동할 페이지
      transitionsBuilder: (_, animation, __, child) {
        final rotate = Tween(begin: -1.0, end: 0.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        );
        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (_, child) {
            final angle = rotate.value * math.pi / 2; // math.pi 사용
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

  // 학력 데이터를 저장하는 메서드
  Future<void> _saveEducationToDatabase(Map<String, String?> edu) async {
    // (1) prefs 에서 꺼낸 직후
    final prefs = await SharedPreferences.getInstance();
    final rawUid = prefs.getString('userId');
    debugPrint("▶ rawUid from prefs  = $rawUid"); // ← 74 여야 정상

    // (2) 빈 문자열/NULL 차단
    if (rawUid == null || rawUid.trim().isEmpty) {
      throw Exception("userId가 없습니다. 로그인 확인");
    }
    final userId = rawUid.trim(); // "74"

    // (3) payload 작성
    final payload = {
      "userId": userId,
      "educationList": [
        edu.map((k, v) => MapEntry(k, v ?? "")),
      ],
    };
    debugPrint("▶ payload to POST    = ${jsonEncode(payload)}");

    // (4) 전송
    final resp = await http.post(
      Uri.parse("$serverUrl/saveEducation"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    debugPrint("◀ status  = ${resp.statusCode}");
    debugPrint("◀ body    = ${resp.body}");
    if (resp.statusCode != 200) throw Exception("학력 저장 실패");
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    // 1. userId 확보 (위젯 → SharedPreferences fallback)
    String userId = widget.userId.trim();

    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? ''; // 로그인 시 저장해 둔 값
    }

    if (userId.isEmpty) {
      throw Exception('로그인 정보가 없어 학력을 저장할 수 없습니다.');
    }

    // 2. 네 필드가 모두 채워진 항목만 필터
    final validEduList = getEducationList();

    try {
      if (validEduList.isNotEmpty) {
        final eduResponse = await http.post(
          Uri.parse('$serverUrl/saveEducation'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'educationList': validEduList,
          }),
        );

        if (eduResponse.statusCode != 200) {
          throw Exception('학력 저장 실패');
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

  void _handleScrollChange() {
    final bool scrolled =
        _verticalScrollController.hasClients &&
            _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    // 학력 입력란이 하나도 없으면 기본 그룹 1개 자동 추가
    if (widgetGroupKeys.isEmpty) {
      widgetGroupKeys.add(currentKey++);
      educationData.add({
        'level': null,
        'state': null,
        'schoolName': null,
        'duration': null,
      });
      groupCount++; // 그룹 카운트 동기화
    }

    print(
        "Initialized widgetGroupKeys: $widgetGroupKeys, educationData: $educationData");

    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }

  @override
  void dispose() {
    _verticalScrollController.removeListener(_handleScrollChange);
    _verticalScrollController.dispose();
    super.dispose();
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          // educationData 복원
          if (data['educationData'] != null) {
            educationData = List<Map<String, String?>>.from(
                (data['educationData'] as List)
                    .map((item) => Map<String, String?>.from(item)));
            // widgetGroupKeys 재생성
            widgetGroupKeys.clear();
            for (int i = 0; i < educationData.length; i++) {
              widgetGroupKeys.add(currentKey++);
            }
            groupCount = educationData.length;
          }

          // uploadedFiles 복원
          if (data['uploadedFiles'] != null) {
            uploadedFiles =
                List<Map<String, dynamic>>.from(data['uploadedFiles']);
          }
        });
        debugPrint('📥 캐시 복원 완료 (page1): $cacheKey');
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

    final cacheKey = 'career_input_cache_${userId}_page1';
    final data = {
      'educationData': educationData,
      'uploadedFiles': uploadedFiles,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page1): $cacheKey');
  }

  /// 여기에 추가 → [ 외부에서 학력/경력 데이터를 초기값으로 세팅하기 위한 메서드 ]
  void setData(Map<String, dynamic> userData) {
    // 학력 초기화
    setState(() {
      educationData.clear();
      widgetGroupKeys.clear();
      currentKey = 0;

      List<dynamic> educationList = userData['user_education'] ?? [];
      for (var edu in educationList) {
        educationData.add({
          'level': edu['level'],
          'state': edu['state'],
          'schoolName': edu['school_name'],
          'duration': edu['duration'],
        });
        widgetGroupKeys.add(currentKey++);
      }
    });
  }

  List<Map<String, String?>> getEducationList() {
    return educationData
        .where((edu) =>
            edu['level']?.isNotEmpty == true &&
            edu['state']?.isNotEmpty == true &&
            edu['schoolName']?.isNotEmpty == true &&
            edu['duration']?.isNotEmpty == true)
        .toList();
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
      setState(() {
        selectedLevel = value;
        items = _getItems(value);
        selectedSubItem = null;
      });
    }
  }

  // 수정된 부분: CareerTextEdit 위젯을 Material로 감싸서 Material 위젯 계층을 보장
  Widget _buildWidgetGroup({required bool hasRemoveButton, required int key}) {
    int index = widgetGroupKeys.indexOf(key);
    if (index == -1 || index >= educationData.length) {
      print("Invalid key: $key is not allowed.");
      return Container();
    }
    Map<String, String?> currentData = educationData[index];
    final TextEditingController schoolNameController = TextEditingController(
      text: currentData['schoolName'],
    );
    return Column(
      key: ValueKey(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ComboBox(
          key: ValueKey("level-$index"),
          mainText: "최종학력",
          subText: currentData['level'] ?? " 선택하세요",
          items: ["중학교", "고등학교", "대학교", "대학원"],
          icon: Icons.school, // ✅ 아이콘 추가

          onItemSelected: (value) {
            setState(() {
              currentData['level'] = value;
              educationData[index]['level'] = value;
              print("Updated level: $value");
              print("Updated educationData: $educationData");
            });
            _saveCachedData(); // ✅ 자동 저장
          },
        ),
        ComboBox(
          key: ValueKey("state-$index-${currentData['level']}"),
          mainText: "상태",
          subText: currentData['state'] ?? "선택하세요",
          items: _getItems(currentData['level'] ?? ""),
          icon: Icons.info, // ✅ 아이콘 추가

          onItemSelected: (value) {
            setState(() {
              currentData['state'] = value;
              educationData[index]['state'] = value;
              print("Updated state: ${currentData['state']}");
            });
            _saveCachedData(); // ✅ 자동 저장
          },
        ),
        // TextField가 포함된 CareerTextEdit을 Material로 감쌈
        Material(
          color: Colors.transparent,
          child: CareerTextEdit(
            mainText: "학교명",
            subText: currentData['schoolName'] ?? "최종학력 학교명 입력",
            controller: schoolNameController,
            icon: Icons.abc, // ✅ 아이콘 추가

            onChanged: (value) {
              setState(() {
                currentData['schoolName'] = value;
                educationData[index]['schoolName'] = value;
                print("Updated educationData: $educationData");
              });
              _saveCachedData(); // ✅ 자동 저장
            },
          ),
        ),
        CareerDurationPicker(
          icon: Icons.date_range, // ✅ 아이콘 추가

          onDateRangeSelected: (range) {
            if (range != null) {
              final formattedDuration =
                  "${DateFormat('yyyy-MM-dd').format(range.start)} ~ ${DateFormat('yyyy-MM-dd').format(range.end)}";
              setState(() {
                currentData['duration'] = formattedDuration;
                educationData[index]['duration'] = formattedDuration;
                print("Updated duration: $formattedDuration");
                print("Updated educationData: $educationData");
              });
              _saveCachedData(); // ✅ 자동 저장
            }
          },
        ),
        SizedBox(width: 20.w),
        SizedBox(height: 20.h), // ▼ 새로 추가되는 부분
        UserCareerUploadFile(
          key: _fileKey,
          onUploadSuccess: _handleUpload,
        ),
        SizedBox(width: 20.w),
      ],
    );
  }

  void _addGroup() {
    setState(() {
      if (groupCount < groupLimit) {
        widgetGroupKeys.add(currentKey++);
        educationData.add({
          'level': null,
          'state': null,
          'schoolName': null,
          'duration': null,
        });
        groupCount++;
        print("Added group. Keys: $widgetGroupKeys, Data: $educationData");
      } else {
        print("Group limit reached.");
      }
    });
  }

  Widget _buildBottomButton() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                          // ✅ 진행 상태를 사진등록으로 되돌리기
                          final prefs = await SharedPreferences.getInstance();
                          final userId =
                              prefs.getString('userId') ?? widget.userId;
                          if (userId.isNotEmpty) {
                            await prefs.setString(
                                'career_input_progress_$userId', 'career_0');
                            debugPrint('📍 진행 상태 되돌림: career_0 (사진등록)');
                          }

                          if (mounted) {
                            // ✅ 사진등록 페이지로 이동
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => UserCareerImage(
                                  userId: userId,
                                ),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    "뒤로",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          await _fileKey.currentState?.uploadFilesToServer();

                          // 2) 학력·경력 정보 저장
                          await saveDataToServer();

                          // ✅ 경력 입력 진행 상태 저장
                          final prefs = await SharedPreferences.getInstance();
                          final userId =
                              prefs.getString('userId') ?? widget.userId;
                          if (userId.isNotEmpty) {
                            await prefs.setString(
                                'career_input_progress_$userId', 'career_2');
                            debugPrint('📍 진행 상태 저장: career_2');
                          }

                          if (mounted) {
                            Navigator.of(context).push(_createCardRoute());
                          }
                        },
                  style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    shape: MaterialStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    backgroundColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey.shade700;
                      }
                      return const Color(0xFFEAB349);
                    }),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          "저장",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '구직자 상세정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
        ),
      ),
      body: Column(
        children: [
          // 1. 스크롤 가능한 컨텐츠
          Expanded(
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              padding: EdgeInsets.only(
                left: 16.w,
                right: 16.w,
                top: 16.h,
                bottom: 20.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 최종학력 헤더
                  Text(
                    "2.최종학력",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 12.h),

                        // 📌 동적 위젯 리스트 렌더링
                        ...(widgetGroupKeys.isNotEmpty
                            ? widgetGroupKeys
                                .map((key) => _buildWidgetGroup(
                                      hasRemoveButton: true,
                                      key: key,
                                    ))
                                .toList()
                            : [
                                _buildWidgetGroup(
                                  hasRemoveButton: false,
                                  key: widgetGroupKeys.isEmpty
                                      ? currentKey++
                                      : widgetGroupKeys.first,
                                )
                              ]),

                        SizedBox(height: 10.h),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 2. 하단 고정 버튼
          _buildBottomButton(),
        ],
      ),
    );
  }

  void _onSave() {
    final educationFile = uploadedFiles.firstWhere(
      (file) => file['fileType'] == 'education',
      orElse: () => {},
    );

    if (educationFile.isNotEmpty) {
      print("✅ 졸업 증명서 저장 정보: ${educationFile['s3Url']}");
      // 필요한 경우 서버 저장 처리 가능
    } else {
      print("⚠️ 졸업 증명서가 업로드되지 않았습니다.");
    }
  }
}
