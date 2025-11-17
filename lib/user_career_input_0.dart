import 'dart:async';
import 'dart:io'; // Add this at the top of your file
import 'package:flutter/material.dart';
import 'components/text_combo_box.dart';
import 'components/career_textedit.dart';
import 'components/calendar.dart';
import 'package:intl/intl.dart';
import 'components/upload_img_user.dart';
import 'components/add_frame.dart';
import 'user_career_input_1.dart'; // 유저 2페이지
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; // ✅ Uint8List 사용 가능해짐
import 'components/upload_shortform.dart';
import 'components/top_navigation_bar_nomal_form.dart';

class UserCareerImage extends StatefulWidget {
  final String userId; // ✅ 이 줄 추가

  const UserCareerImage({Key? key, required this.userId}) : super(key: key);

  @override
  UserCareerInputImageState createState() => UserCareerInputImageState();
}

// State 클래스 이름을 public으로 변경
class UserCareerInputImageState extends State<UserCareerImage> {
  String? shortFormPath;
  String? shortformVideoUrl; // 서버 업로드 후 S3 URL (응답으로 받음)
  String? shortformVideoPath; // 실제 파일 경로
  // 이미지 경로 저장
  List<String> idPhotoPaths = [];
  List<String> fullPhotoPaths = [];
  List<String> facePhotoPaths = [];
  List<String> facePhotoPaths2 = [];
  List<String> facePhotoPaths3 = [];

  final int groupLimit = 2;

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input0";

  bool _isSaving = false;

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userId'); // ← null 이면 그대로 null
    debugPrint("[DART] _getUserId() → $uid"); // ★ 로그 추가
    return uid;
  }

  Future<void> _uploadShortform(File file) async {
    debugPrint('[INFO] 숏폼 업로드 시작: ${file.path}');

    // ✅ 파일 존재 여부 확인
    if (!await file.exists()) {
      debugPrint('[ERROR] 숏폼 파일이 존재하지 않음: ${file.path}');
      throw Exception('숏폼 파일을 찾을 수 없습니다');
    }

    final fileSize = await file.length();
    debugPrint('[INFO] 숏폼 파일 크기: $fileSize bytes');

    // ✅ 파일이 비어있는지 확인
    if (fileSize == 0) {
      debugPrint('[ERROR] 숏폼 파일이 비어있음');
      throw Exception('숏폼 파일이 비어있습니다');
    }

    // ✅ 파일 크기 제한 (200MB)
    if (fileSize > 200 * 1024 * 1024) {
      debugPrint('[ERROR] 숏폼 파일이 너무 큼: $fileSize bytes');
      throw Exception('파일 크기는 200MB 이하여야 합니다');
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null || userId.isEmpty) {
      debugPrint('[ERROR] userId가 없음');
      throw Exception('사용자 정보를 찾을 수 없습니다');
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/uploadShortform'),
      );
      request.fields['userId'] = userId;
      request.fields['fileType'] = 'shortform';

      // ✅ fromPath 사용 (스트리밍 - 대용량 파일에 안정적)
      final filename = file.path.split('/').last;
      final ext = filename.toLowerCase();

      // 파일 확장자에 따른 MIME 타입 결정
      String contentType;
      if (ext.endsWith('.mp4') || ext.endsWith('.mov')) {
        contentType = 'video/mp4';
      } else if (ext.endsWith('.avi')) {
        contentType = 'video/x-msvideo';
      } else {
        contentType = 'video/mp4'; // 기본값
      }

      debugPrint('[INFO] contentType: $contentType, filename: $filename');

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: filename,
          contentType: http_parser.MediaType.parse(contentType),
        ),
      );

      debugPrint('[INFO] 숏폼 업로드 요청 전송 중...');
      final response = await request.send();
      debugPrint('[INFO] 숏폼 업로드 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final resp = await http.Response.fromStream(response);
        final json = jsonDecode(resp.body);
        if (mounted) {
          setState(() {
            shortformVideoUrl = json['url'];
          });
        }
        debugPrint('[INFO] 숏폼 업로드 성공: ${json['url']}');
      } else {
        final responseBody = await response.stream.bytesToString();
        debugPrint('[ERROR] 숏폼 업로드 실패: ${response.statusCode} $responseBody');
        throw Exception('숏폼 업로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[ERROR] 숏폼 업로드 중 오류: $e');
      rethrow;
    }
  }

  Future<bool> checkIfIDPhoto(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);

    final response = await http.post(
      Uri.parse(
          'https://vision.googleapis.com/v1/images:annotate?key=267667576161-gugcudet50nuff4d1g3vi934nte15kgj.apps.googleusercontent.com'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "requests": [
          {
            "image": {"content": base64Image},
            "features": [
              {"type": "FACE_DETECTION", "maxResults": 1},
              {"type": "LABEL_DETECTION", "maxResults": 5}
            ]
          }
        ]
      }),
    );

    final data = jsonDecode(response.body);
    final labels = data['responses'][0]['labelAnnotations'];
    final faces = data['responses'][0]['faceAnnotations'];

    if (faces == null || faces.isEmpty) return false;

    final labelDesc =
        labels.map((l) => l['description'].toString().toLowerCase()).toList();
    if (labelDesc.contains('passport photo') ||
        labelDesc.contains('portrait')) {
      return true;
    }

    return false;
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    final String userId = widget.userId;

    try {
      // ✅ 3. 이미지 업로드 (증명사진, 전신사진, 얼굴사진)
      await _uploadImages(idPhotoPaths, userId, 'id');
      await _uploadImages(fullPhotoPaths, userId, 'full');
      await _uploadImages(facePhotoPaths, userId, 'face');
      await _uploadImages(facePhotoPaths2, userId, 'face');
      await _uploadImages(facePhotoPaths3, userId, 'face');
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
    // ✅ 4. 숏폼 업로드 (영상이 선택되어 있으면 업로드)
    // 서버에서 user_id로 기존 것 확인하고 있으면 삭제 후 새로 등록
    if (shortformVideoPath != null) {
      debugPrint('[INFO] 숏폼 업로드 시작: $shortformVideoPath');
      await _uploadShortform(File(shortformVideoPath!));
    } else {
      debugPrint('[INFO] 선택된 숏폼 없음 - 업로드 건너뜀');
    }
  }

  Future<void> _uploadImages(
      List<String> imagePaths, String userId, String fileType) async {
    // ✅ 빈 리스트는 건너뛰기
    if (imagePaths.isEmpty) {
      debugPrint('[INFO] $fileType 이미지가 없어서 업로드 건너뜀');
      return;
    }

    for (final path in imagePaths) {
      debugPrint('[INFO] $fileType 이미지 업로드 시작: $path');

      // ✅ 파일 존재 여부 확인
      final file = File(path);
      if (!await file.exists()) {
        debugPrint('[WARN] 파일이 존재하지 않음: $path');
        continue; // 존재하지 않는 파일은 건너뜀
      }

      final fileSize = await file.length();
      debugPrint('[INFO] 파일 크기: ${fileSize} bytes');

      // ✅ 파일이 비어있는지 확인
      if (fileSize == 0) {
        debugPrint('[WARN] 파일이 비어있음: $path');
        continue;
      }

      try {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$serverUrl/uploadFiles'),
        );

        request.fields['userId'] = userId;
        request.fields['fileType'] = fileType;

        // ✅ fromPath 사용 (스트리밍 방식)
        final filename = path.split('/').last;
        final ext = filename.toLowerCase();

        // 이미지 파일의 MIME 타입 결정
        String contentType;
        if (ext.endsWith('.jpg') || ext.endsWith('.jpeg')) {
          contentType = 'image/jpeg';
        } else if (ext.endsWith('.png')) {
          contentType = 'image/png';
        } else if (ext.endsWith('.heic')) {
          contentType = 'image/heic';
        } else {
          contentType = 'image/jpeg'; // 기본값
        }

        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            path,
            filename: filename,
            contentType: http_parser.MediaType.parse(contentType),
          ),
        );

        debugPrint('[INFO] 업로드 요청 전송 중...');
        final response = await request.send();
        debugPrint('[INFO] 업로드 응답 코드: ${response.statusCode}');

        if (response.statusCode != 200) {
          final responseBody = await response.stream.bytesToString();
          debugPrint('[ERROR] 업로드 실패: ${response.statusCode} $responseBody');
          throw Exception('$fileType 이미지 업로드 실패');
        }

        debugPrint('[INFO] $fileType 이미지 업로드 성공: $path');
      } catch (e) {
        debugPrint('[ERROR] $fileType 이미지 업로드 중 오류: $e');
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
    _checkExistingShortform(); // ✅ 서버에서 기존 숏폼 체크
  }

  /// 서버에서 기존 숏폼 체크
  Future<void> _checkExistingShortform() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    try {
      debugPrint('[INFO] 서버에서 기존 숏폼 체크 시작 - userId: $userId');
      final response = await http.get(
        Uri.parse('$serverUrl/checkShortform/$userId'),
      ).timeout(const Duration(seconds: 10));

      debugPrint('[INFO] 숏폼 체크 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('[INFO] 숏폼 체크 결과: $data');

        if (data['exists'] == true) {
          setState(() {
            shortformVideoUrl = data['videoUrl'];
          });
          await _saveCachedData();
          debugPrint('[INFO] 서버에 이미 숏폼이 등록되어 있음: ${data['videoUrl']}');
        } else {
          debugPrint('[INFO] 서버에 등록된 숏폼 없음');
        }
      }
    } catch (e) {
      debugPrint('[ERROR] 기존 숏폼 체크 실패: $e');
    }
  }

  /// 숏폼 삭제
  Future<void> _deleteShortform() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    try {
      debugPrint('[INFO] 숏폼 삭제 시작 - userId: $userId');

      final response = await http.delete(
        Uri.parse('$serverUrl/deleteShortform/$userId'),
      ).timeout(const Duration(seconds: 10));

      debugPrint('[INFO] 숏폼 삭제 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        // 로컬 파일도 삭제
        if (shortformVideoPath != null && shortformVideoPath!.isNotEmpty) {
          try {
            final file = File(shortformVideoPath!);
            if (await file.exists()) {
              await file.delete();
              debugPrint('[INFO] 로컬 숏폼 파일 삭제 완료');
            }
          } catch (e) {
            debugPrint('[WARN] 로컬 숏폼 파일 삭제 실패: $e');
          }
        }

        setState(() {
          shortformVideoPath = null;
          shortformVideoUrl = null;
        });
        await _saveCachedData();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('숏폼이 삭제되었습니다.')),
          );
        }
        debugPrint('[INFO] 숏폼 삭제 완료');
      } else {
        throw Exception('숏폼 삭제 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[ERROR] 숏폼 삭제 실패: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('숏폼 삭제 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page0';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          idPhotoPaths = List<String>.from(data['idPhotoPaths'] ?? []);
          fullPhotoPaths = List<String>.from(data['fullPhotoPaths'] ?? []);
          facePhotoPaths = List<String>.from(data['facePhotoPaths'] ?? []);
          facePhotoPaths2 = List<String>.from(data['facePhotoPaths2'] ?? []);
          facePhotoPaths3 = List<String>.from(data['facePhotoPaths3'] ?? []);
          shortformVideoPath = data['shortformVideoPath'];
          shortformVideoUrl = data['shortformVideoUrl'];
        });
        debugPrint('📥 캐시 복원 완료 (page0): $cacheKey');
        debugPrint('📹 복원된 숏폼 경로: $shortformVideoPath');
        debugPrint('🔗 복원된 숏폼 URL: $shortformVideoUrl');

        // ✅ 파일 존재 여부 확인
        if (shortformVideoPath != null && shortformVideoPath!.isNotEmpty) {
          final file = File(shortformVideoPath!);
          final exists = await file.exists();
          debugPrint('📁 숏폼 파일 존재 여부: $exists (경로: $shortformVideoPath)');
        }
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    } else {
      debugPrint('📭 캐시 없음: $cacheKey');
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page0';
    final data = {
      'idPhotoPaths': idPhotoPaths,
      'fullPhotoPaths': fullPhotoPaths,
      'facePhotoPaths': facePhotoPaths,
      'facePhotoPaths2': facePhotoPaths2,
      'facePhotoPaths3': facePhotoPaths3,
      'shortformVideoPath': shortformVideoPath,
      'shortformVideoUrl': shortformVideoUrl,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page0): $cacheKey');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '구직자 상세정보',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 사진등록 헤더
              const Align(
                alignment: Alignment.topLeft, // ✅ 가운데 정렬로 변경
                child: Padding(
                  padding: EdgeInsets.only(left: 0, bottom: 0),
                  child: Text(
                    "1.사진등록",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              // 🔲 첫 번째 줄 - 3개 이미지
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "정면 얼굴",
                      numbers: 1,
                      imageType: 'id',
                      initialPaths: idPhotoPaths,
                      onImagesSelected: (paths) {
                        setState(() {
                          idPhotoPaths = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "전체 몸이 보이게",
                      numbers: 1,
                      imageType: 'full',
                      initialPaths: fullPhotoPaths,
                      onImagesSelected: (paths) {
                        setState(() {
                          fullPhotoPaths = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "셀카 또는 얼굴 중심",
                      numbers: 1,
                      imageType: 'face',
                      initialPaths: facePhotoPaths,
                      onImagesSelected: (paths) {
                        setState(() {
                          facePhotoPaths = paths;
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
                      sub: "추가 사진1(셀카)",
                      numbers: 1,
                      imageType: 'face',
                      initialPaths: facePhotoPaths2,
                      onImagesSelected: (paths) {
                        setState(() {
                          facePhotoPaths2 = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UploadImg(
                      main: '',
                      sub: "추가 사진2(셀카)",
                      numbers: 1,
                      imageType: 'face',
                      initialPaths: facePhotoPaths3,
                      onImagesSelected: (paths) {
                        setState(() {
                          facePhotoPaths3 = paths;
                        });
                        _saveCachedData(); // ✅ 자동 저장
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 🔲 숏폼
              UploadShortForm(
                initialVideoPath: shortformVideoPath, // ✅ 캐시된 경로 전달
                onShortformUploaded: (file) async {
                  // ✅ 비디오 선택 시 경로 저장 (서버 업로드는 "다음" 버튼 클릭 시)
                  debugPrint('[INFO] 숏폼 선택됨: ${file.path}');
                  shortformVideoPath = file.path;
                  shortformVideoUrl = null; // URL 초기화 (재업로드를 위해)
                  _saveCachedData(); // ✅ 자동 저장
                },
                onShortformDeleted: () async {
                  // ✅ 숏폼 삭제 처리
                  await _deleteShortform();
                },
              ),

              const SizedBox(height: 24),

              // 🔲 버튼
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: null, // ✅ 이전 버튼 비활성화
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        disabledBackgroundColor:
                            Colors.grey.shade400, // 비활성화 색상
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
                        final userId =
                            prefs.getString('userId') ?? widget.userId;
                        if (userId.isNotEmpty) {
                          await prefs.setString(
                              'career_input_progress_$userId', 'career_1');
                          debugPrint('📍 진행 상태 저장: career_1');
                        }

                        if (mounted) {
                          // 2️⃣ 완료 후 페이지 이동
                          Navigator.of(context).push(_createCardRoute());
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFEAB349)),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text("저장"),
                    ),
                  ),
                  // Bottom safe area padding for Android navigation bar
                  SizedBox(
                    height: MediaQuery.of(context).viewPadding.bottom + 20,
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
      pageBuilder: (context, animation, secondaryAnimation) =>
          const UserEducationInput(
        userId: '',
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
