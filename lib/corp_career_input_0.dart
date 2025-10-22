import 'dart:async';
import 'dart:io'; // Add this at the top of your file
import 'package:flutter/material.dart';
import 'components/text_combo_box.dart';
import 'components/career_textedit.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img_corp.dart';
import 'components/add_frame.dart';
import 'corp_career_input_1.dart'; // 유저 2페이지
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; // ✅ Uint8List 사용 가능해짐
import 'components/top_navigation_bar_nomal_form.dart';

class CorpCareerImage extends StatefulWidget {
  final String corpId; // ✅ 이 줄 추가

  const CorpCareerImage({Key? key, required this.corpId}) : super(key: key);

  @override
  CorpCareerInputImageState createState() => CorpCareerInputImageState();
}

// State 클래스 이름을 public으로 변경
class CorpCareerInputImageState extends State<CorpCareerImage> {
  // 이미지 경로 저장
  List<String> overViewPaths = [];
  List<String> overViewPaths2 = [];
  List<String> overViewPaths3 = [];
  List<String> inViewPaths = [];
  List<String> inViewPaths2 = [];

  final int groupLimit = 2;

  // 서버 URL
  final String serverUrl = "http://15.165.253.125:3000/corp_career_input0";

  bool _isSaving = false;

  Future<String?> _getCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('corpId'); // ← null 이면 그대로 null
    debugPrint("[DART] _getCorpId() → $uid"); // ★ 로그 추가
    return uid;
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    final String corpId = widget.corpId;

    try {
      // ✅ 3. 이미지 업로드 (증명사진, 전신사진, 얼굴사진)
      await _uploadImages(overViewPaths, corpId, 'overview');
      await _uploadImages(overViewPaths2, corpId, 'overview');
      await _uploadImages(overViewPaths3, corpId, 'overview');
      await _uploadImages(inViewPaths, corpId, 'inview');
      await _uploadImages(inViewPaths2, corpId, 'inview');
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

  Future<void> _uploadImages(
      List<String> imagePaths, String corpId, String fileType) async {
    for (final path in imagePaths) {
      try {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$serverUrl/uploadFiles'),
        );

        request.fields['corpId'] = corpId;
        request.fields['fileType'] = fileType;

        request.files.add(
          await http.MultipartFile.fromPath('file', path),
        );

        debugPrint('📤 [업로드 시작] $fileType: $path');

        // ✅ 타임아웃 설정 (5분)
        final response = await request.send().timeout(
          const Duration(minutes: 5),
          onTimeout: () {
            debugPrint('⏱️ [타임아웃] $fileType 업로드 시간 초과');
            throw Exception('업로드 시간이 초과되었습니다. 네트워크 연결을 확인해주세요.');
          },
        );

        if (response.statusCode != 200) {
          final responseBody = await response.stream.bytesToString();
          debugPrint('❌ [업로드 실패] $fileType: ${response.statusCode} - $responseBody');
          throw Exception('$fileType 이미지 업로드 실패: ${response.statusCode}');
        }

        debugPrint('✅ [업로드 성공] $fileType: $path');
      } catch (e) {
        debugPrint('🔴 [업로드 오류] $fileType: $e');
        rethrow;
      }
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
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId') ?? widget.corpId;
    if (corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page0';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          overViewPaths = List<String>.from(data['overViewPaths'] ?? []);
          overViewPaths2 = List<String>.from(data['overViewPaths2'] ?? []);
          overViewPaths3 = List<String>.from(data['overViewPaths3'] ?? []);
          inViewPaths = List<String>.from(data['inViewPaths'] ?? []);
          inViewPaths2 = List<String>.from(data['inViewPaths2'] ?? []);
        });
        debugPrint('📥 캐시 복원 완료 (corp_page0): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId') ?? widget.corpId;
    if (corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page0';
    final data = {
      'overViewPaths': overViewPaths,
      'overViewPaths2': overViewPaths2,
      'overViewPaths3': overViewPaths3,
      'inViewPaths': inViewPaths,
      'inViewPaths2': inViewPaths2,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page0): $cacheKey');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '기업 정보 등록',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "우리 회사 사진 등록!",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 🔲 첫 번째 줄 - 3개 이미지
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "회사 로고",
                      numbers: 1,
                      initialPaths: overViewPaths,
                      onImagesSelected: (paths) {
                        setState(() {
                          overViewPaths = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "회사 전경",
                      numbers: 1,
                      initialPaths: overViewPaths2,
                      onImagesSelected: (paths) {
                        setState(() {
                          overViewPaths2 = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "회사 전경",
                      numbers: 1,
                      initialPaths: overViewPaths3,
                      onImagesSelected: (paths) {
                        setState(() {
                          overViewPaths3 = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // 🔲 두 번째 줄 - 2개 이미지
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "회사 내부",
                      numbers: 1,
                      initialPaths: inViewPaths,
                      onImagesSelected: (paths) {
                        setState(() {
                          inViewPaths = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "회사 내부",
                      numbers: 1,
                      initialPaths: inViewPaths2,
                      onImagesSelected: (paths) {
                        setState(() {
                          inViewPaths2 = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 🔲 버튼
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장
                        if (mounted) {
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                      ),
                      child: const Text("뒤로"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_isSaving) return; // 중복 클릭 방지
                        await saveDataToServer(); // 1️⃣ 실제 업로드 실행

                        // ✅ 경력 입력 진행 상태 저장
                        final prefs = await SharedPreferences.getInstance();
                        final corpId =
                            prefs.getString('corpId') ?? widget.corpId;
                        if (corpId.isNotEmpty) {
                          await prefs.setString(
                              'corp_career_input_progress_$corpId', 'corp_1');
                          debugPrint('📍 진행 상태 저장: corp_1');
                        }

                        if (mounted) {
                          // 2️⃣ 완료 후 페이지 이동
                          Navigator.of(context).push(_createCardRoute());
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text("저장"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 카드 회전 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) => CorpCareerInput(
        corpId: widget.corpId,
      ), // 이동할 다음 페이지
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
}
