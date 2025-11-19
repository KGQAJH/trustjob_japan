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
import 'components/photo_upload_card.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

enum CareerInputStep { images, shortform }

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
  String? idPhotoPath; // 필수: 증명사진
  String? optionalPhoto1Path; // 선택1: 전신샷 또는 측면 사진
  String? optionalPhoto2Path; // 선택2: 전신샷 또는 측면 사진
  String? optionalPhoto1Type; // 'full' or 'side'
  String? optionalPhoto2Type; // 'full' or 'side'
  
  // 기존 변수들 (하위 호환성을 위해 유지)
  List<String> idPhotoPaths = [];
  List<String> fullPhotoPaths = [];
  List<String> facePhotoPaths = [];
  List<String> facePhotoPaths2 = [];
  List<String> facePhotoPaths3 = [];
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false; // 스크롤 상태

  final int groupLimit = 2;

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input0";

  bool _isSaving = false;
  CareerInputStep _currentStep = CareerInputStep.images;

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

  Future<void> _uploadImageData() async {
    final String userId = widget.userId;

    try {
      if (idPhotoPath != null && idPhotoPath!.isNotEmpty) {
        await _uploadImageWithType(idPhotoPath!, userId, 'id', 'id');
      }
      if (optionalPhoto1Path != null && optionalPhoto1Path!.isNotEmpty) {
        await _uploadImageWithType(
            optionalPhoto1Path!, userId, optionalPhoto1Type ?? 'side', optionalPhoto1Type ?? 'side');
      }
      if (optionalPhoto2Path != null && optionalPhoto2Path!.isNotEmpty) {
        await _uploadImageWithType(
            optionalPhoto2Path!, userId, optionalPhoto2Type ?? 'side', optionalPhoto2Type ?? 'side');
      }
      
      await _uploadImages(idPhotoPaths, userId, 'id');
      await _uploadImages(fullPhotoPaths, userId, 'full');
      await _uploadImages(facePhotoPaths, userId, 'face');
      await _uploadImages(facePhotoPaths2, userId, 'face');
      await _uploadImages(facePhotoPaths3, userId, 'face');
    } catch (e) {
      debugPrint('이미지 업로드 중 오류: $e');
      rethrow;
    }
  }

  Future<void> _completeShortformStep() async {
    try {
      if (shortformVideoPath != null) {
        debugPrint('[INFO] 숏폼 업로드 시작: $shortformVideoPath');
        await _uploadShortform(File(shortformVideoPath!));
      } else {
        debugPrint('[INFO] 선택된 숏폼 없음 - 업로드 건너뜀');
      }

      await _saveCachedData();

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_1');
        debugPrint('📍 진행 상태 저장: career_1');
      }

      if (mounted) {
        Navigator.of(context).push(_createCardRoute());
      }
    } catch (e) {
      debugPrint('숏폼 단계 처리 중 오류: $e');
      rethrow;
    }
  }

  void _showSaveError(Object error) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("저장 오류"),
        content: Text("데이터 저장 중 오류가 발생했습니다.\n${error.toString()}"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("확인"),
          ),
        ],
      ),
    );
  }

  /// 단일 이미지 업로드 (photo_type 포함)
  Future<void> _uploadImageWithType(
      String imagePath, String userId, String fileType, String photoType) async {
    try {
      debugPrint('[INFO] $fileType 이미지 업로드 시작: $imagePath (photoType: $photoType)');

      final file = File(imagePath);
      if (!await file.exists()) {
        debugPrint('[WARN] 파일이 존재하지 않음: $imagePath');
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/uploadFiles'),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = fileType;
      request.fields['photoType'] = photoType; // ✅ photo_type 추가

      final filename = imagePath.split('/').last;
      final ext = filename.toLowerCase();

      String contentType;
      if (ext.endsWith('.jpg') || ext.endsWith('.jpeg')) {
        contentType = 'image/jpeg';
      } else if (ext.endsWith('.png')) {
        contentType = 'image/png';
      } else if (ext.endsWith('.heic')) {
        contentType = 'image/heic';
      } else {
        contentType = 'image/jpeg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          imagePath,
          filename: filename,
          contentType: http_parser.MediaType.parse(contentType),
        ),
      );

      final response = await request.send();
      debugPrint('[INFO] 업로드 응답 코드: ${response.statusCode}');

      if (response.statusCode != 200) {
        final responseBody = await response.stream.bytesToString();
        debugPrint('[ERROR] 업로드 실패: ${response.statusCode} $responseBody');
        throw Exception('$fileType 이미지 업로드 실패');
      }

      debugPrint('[INFO] $fileType 이미지 업로드 성공: $imagePath');
    } catch (e) {
      debugPrint('[ERROR] $fileType 이미지 업로드 중 오류: $e');
      rethrow;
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
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
    });
    try {
      if (_currentStep == CareerInputStep.images) {
        await _uploadImageData();
        await _saveCachedData();
        if (!mounted) return;
        setState(() {
          _currentStep = CareerInputStep.shortform;
        });
        if (_verticalScrollController.hasClients) {
          await _verticalScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      } else {
        await _completeShortformStep();
      }
    } catch (e) {
      _showSaveError(e);
    } finally {
      if (mounted) {
      setState(() {
        _isSaving = false;
      });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
    _checkExistingShortform(); // ✅ 서버에서 기존 숏폼 체크
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    super.dispose();
  }

  // 업로드 프레임 빌드 (90x90 정사각형)
  Widget _buildUploadFrame({
    required bool isRequired,
    required String? imagePath,
    required VoidCallback onTap,
    required VoidCallback onRemove,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 95.w,
        height: 90.w,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: Colors.grey[400]!,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Stack(
          children: [
            if (imagePath != null && imagePath.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: Image.file(
                  File(imagePath),
                  width: 95.w,
                  height: 90.w,
                  fit: BoxFit.cover,
                ),
              )
            else
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icon_img/input/camera.svg',
                      width: 80.w,
                      height: 80.w,
                      fit: BoxFit.contain,
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        '추가',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (imagePath != null && imagePath.isNotEmpty)
              Positioned(
                top: 4.h,
                right: 4.w,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    padding: EdgeInsets.all(2.r),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 14.sp,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 4.h),
                decoration: BoxDecoration(
                  color: isRequired
                      ? const Color.fromARGB(255, 234, 179, 73)
                      : Colors.blue.withOpacity(0.9),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(8.r),
                    bottomRight: Radius.circular(8.r),
                  ),
                ),
                child: Text(
                  isRequired ? '필수' : '선택',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 이미지 선택 (프레임 인덱스별)
  Future<void> _pickImageForFrame(int frameIndex) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        if (frameIndex == 0) {
          idPhotoPath = pickedFile.path;
        } else if (frameIndex == 1) {
          optionalPhoto1Path = pickedFile.path;
        } else if (frameIndex == 2) {
          optionalPhoto2Path = pickedFile.path;
        }
      });
      _saveCachedData();
    }
  }

  // 이미지 제거 (프레임 인덱스별)
  void _removeImageForFrame(int frameIndex) {
    setState(() {
      if (frameIndex == 0) {
        idPhotoPath = null;
      } else if (frameIndex == 1) {
        optionalPhoto1Path = null;
        optionalPhoto1Type = null;
      } else if (frameIndex == 2) {
        optionalPhoto2Path = null;
        optionalPhoto2Type = null;
      }
    });
    _saveCachedData();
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
          // 새로운 변수들 복원
          idPhotoPath = data['idPhotoPath'];
          optionalPhoto1Path = data['optionalPhoto1Path'];
          optionalPhoto2Path = data['optionalPhoto2Path'];
          optionalPhoto1Type = data['optionalPhoto1Type'];
          optionalPhoto2Type = data['optionalPhoto2Type'];
          // 기존 변수들 복원 (하위 호환성)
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
      // 새로운 변수들
      'idPhotoPath': idPhotoPath,
      'optionalPhoto1Path': optionalPhoto1Path,
      'optionalPhoto2Path': optionalPhoto2Path,
      'optionalPhoto1Type': optionalPhoto1Type,
      'optionalPhoto2Type': optionalPhoto2Type,
      // 기존 변수들 (하위 호환성)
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

  void _handleBackAction() {
    if (_currentStep == CareerInputStep.shortform) {
      setState(() {
        _currentStep = CareerInputStep.images;
      });
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Widget _buildStepIndicator() {
    final bool isImageStep = _currentStep == CareerInputStep.images;
    final String stepLabel = isImageStep ? 'STEP 1 / 2' : 'STEP 2 / 2';
    final String stepTitle = isImageStep ? '사진 등록' : '숏폼 등록';

    return Row(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: const Color(0xFFEAB349).withOpacity(0.12),
            borderRadius: BorderRadius.circular(20.r),  
          ),
          child: Text(
            stepLabel,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFEAB349),
            ),
            ),
            ),
        SizedBox(width: 8.w),
        Text(
          stepTitle,
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black,
        ),
        ),
      ],
    );
  }

  List<Widget> _buildImageStepWidgets() {
    return [
      Text(
        "나를 표현할 수 있는 사진을 공유해봐요!",
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
      SizedBox(height: 24.h),
      Align(
        alignment: Alignment.center,
        child: Column(
          children: [
            Text(
              '예시 이미지',
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey[600],
                fontFamily: 'NotoSansKR',
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    Container(
                      width: 150.w,
                      height: 200.h,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: Image.asset(
                          'assets/icon_img/input/id_pic_user.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        width: 150.w,
                        padding: EdgeInsets.symmetric(vertical: 6.h),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(8.r),
                            bottomRight: Radius.circular(8.r),
                          ),
                        ),
                        child: Text(
                          '필수',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 16.w),
                Stack(
                  children: [
                    Container(
                      width: 150.w,
                      height: 200.h,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: Image.asset(
                          'assets/icon_img/input/id_pic_user_2.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        width: 150.w,
                        padding: EdgeInsets.symmetric(vertical: 6.h),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.9),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(8.r),
                            bottomRight: Radius.circular(8.r),
                          ),
                        ),
                        child: Text(
                          '선택',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 32.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildUploadFrame(
                  isRequired: true,
                  imagePath: idPhotoPath,
                  onTap: () => _pickImageForFrame(0),
                  onRemove: () => _removeImageForFrame(0),
                ),
                SizedBox(width: 16.w),
                _buildUploadFrame(
                  isRequired: false,
                  imagePath: optionalPhoto1Path,
                  onTap: () => _pickImageForFrame(1),
                  onRemove: () => _removeImageForFrame(1),
                ),
                SizedBox(width: 16.w),
                _buildUploadFrame(
                  isRequired: false,
                  imagePath: optionalPhoto2Path,
                  onTap: () => _pickImageForFrame(2),
                  onRemove: () => _removeImageForFrame(2),
                ),
              ],
            ),
          ],
        ),
      ),
      SizedBox(height: 8.h),
      Align(
        alignment: Alignment.center,
        child: SizedBox(
          width: (95.w * 3) + (32.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '필수 이미지는 정면을 보고 있는 사진을 업로드 해주세요!',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey[600],
                  fontFamily: 'NotoSansKR',
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                '본인 사진이 아닌 경우 운영정책에 따라 처벌을 받을 수 있습니다.',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey[600],
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: 24.h),
    ];
  }

  List<Widget> _buildShortformStepWidgets() {
    return [
      Text(
        "이제 짧은 영상으로 나를 소개해봐요!",
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
      SizedBox(height: 12.h),
      Text(
        '30초 내외의 숏폼 영상으로 개성과 매력을 보여주세요.\n영상이 길거나 파일이 손상되면 업로드가 실패할 수 있어요.',
        style: TextStyle(
          fontSize: 13.sp,
          color: Colors.grey[600],
          fontFamily: 'NotoSansKR',
          height: 1.4,
        ),
      ),
      SizedBox(height: 24.h),
      UploadShortForm(
        initialVideoPath: shortformVideoPath,
        onShortformUploaded: (file) async {
          debugPrint('[INFO] 숏폼 선택됨: ${file.path}');
          shortformVideoPath = file.path;
          shortformVideoUrl = null;
          _saveCachedData();
        },
        onShortformDeleted: () async {
          await _deleteShortform();
        },
      ),
      SizedBox(height: 24.h),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
        ),
      ),
      body: Stack(
        children: [
          // 1. 스크롤 가능한 컨텐츠 (헤더 + 공간 + 숏폼)
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              if (notification is ScrollUpdateNotification) {
                final bool scrolled = notification.metrics.pixels > 10;
                if (scrolled != _isScrolled) {
                  setState(() {
                    _isScrolled = scrolled;
                  });
                }
              }
              return false;
            },
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              padding: EdgeInsets.only(
                left: 16.w,
                right: 16.w,
                top: 16.h,
                bottom: 160.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                  _buildStepIndicator(),
                  SizedBox(height: 16.h),
                  if (_currentStep == CareerInputStep.images)
                    ..._buildImageStepWidgets()
                  else
                    ..._buildShortformStepWidgets(),
                ],
              ),
            ),
          ),
          // 2. 하단 고정 버튼 (job_post_create 스타일)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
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
                          onPressed: _isSaving ? null : _handleBackAction,
                          style: ButtonStyle(
                            backgroundColor:
                                MaterialStateProperty.all(Colors.grey.shade300),
                            elevation: MaterialStateProperty.all(0),
                            shape: MaterialStateProperty.all(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                          ),
                          child: Text(
                            _currentStep == CareerInputStep.shortform ? "이전" : "뒤로",
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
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
                                  await saveDataToServer();
                                },
                          style: ButtonStyle(
                            backgroundColor:
                                MaterialStateProperty.resolveWith<Color>((states) {
                              if (states.contains(MaterialState.disabled)) {
                                return Colors.grey.shade500;
                              }
                              return const Color(0xFFEAB349);
                            }),
                            elevation: MaterialStateProperty.all(0),
                            shadowColor:
                                MaterialStateProperty.all(Colors.transparent),
                            surfaceTintColor:
                                MaterialStateProperty.all(Colors.transparent),
                            shape: MaterialStateProperty.all(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                          ),
                          child: _isSaving
                              ? SizedBox(
                                  width: 20.w,
                                  height: 20.h,
                                  child:
                                      const CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  _currentStep == CareerInputStep.images ? "다음" : "저장",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18.sp,
                                    fontFamily: 'NotoSansKR',
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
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
