import 'dart:async';
import 'dart:io'; // Add this at the top of your file
import 'package:flutter/material.dart';
import '1_input_school.dart'; // 유저 2페이지
import '2_input_career.dart'; // 유저 경력 페이지
import '6_input_self_introduce.dart'; // 자기소개 페이지
import '7_select_additional_data_etc.dart'; // 추가정보 페이지
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data'; // ✅ Uint8List 사용 가능해짐
import '../../components/upload_shortform.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

enum CareerInputStep { images, shortform }

class _PreviewItem {
  final bool isRequired;
  final String label;
  final String defaultAsset;
  final String? imagePath;
  final VoidCallback onRemove;

  const _PreviewItem({
    required this.isRequired,
    required this.label,
    required this.defaultAsset,
    required this.imagePath,
    required this.onRemove,
  });
}

class UserCareerImage extends StatefulWidget {
  final String userId; // ✅ 이 줄 추가
  final CareerInputStep? initialStep; // 초기 스텝 설정
  final bool fileUploadOnly; // 파일 업로드 전용 모드
  final bool isEditMode; // 프로필 편집 모드 (저장 후 이전 페이지로 돌아감)
  final bool requireImageForApply; // ✅ 지원하기 플로우: 최소 1장 필수

  const UserCareerImage({
    Key? key,
    required this.userId,
    this.initialStep,
    this.fileUploadOnly = false,
    this.isEditMode = false,
    this.requireImageForApply = false, // ✅ 기본값 false (일반 모드)
  }) : super(key: key);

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
  bool _isShortformPendingUpload = false;
  bool _isShortformCompressing = false; // 숏폼 압축 중 플래그

  // 기존 변수들 (하위 호환성을 위해 유지)
  List<String> idPhotoPaths = [];
  List<String> fullPhotoPaths = [];
  List<String> facePhotoPaths = [];
  List<String> facePhotoPaths2 = [];
  List<String> facePhotoPaths3 = [];

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false; // 스크롤 상태
  int _previewIndex = 0;

  final int groupLimit = 2;

  // 서버 URL
  final String serverUrl = "${AppConfig.apiBaseUrl}/user_career_input0";

  bool _isSaving = false;
  late CareerInputStep _currentStep;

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
            _isShortformPendingUpload = false;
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

  bool get _hasAnyPreviewImage =>
      (idPhotoPath?.isNotEmpty ?? false) ||
      (optionalPhoto1Path?.isNotEmpty ?? false) ||
      (optionalPhoto2Path?.isNotEmpty ?? false);

  bool get _isPrimaryButtonEnabled {
    if (_isSaving) return false;
    if (_isShortformCompressing) return false; // 숏폼 압축 중에는 버튼 비활성화
    if (_currentStep == CareerInputStep.images) {
      // ✅ 지원하기 플로우: 최소 1장 필수
      if (widget.requireImageForApply) {
        return _hasAnyPreviewImage; // 1장 이상 있어야 활성화
      }
      // ✅ 일반 모드: 이미지 없어도 다음 버튼 활성화
      return true;
    }
    return true;
  }

  Future<bool> checkIfIDPhoto(Uint8List imageBytes) async {
    try {
      debugPrint('[INFO] 백엔드 얼굴 검증 API 호출 시작');

      // 백엔드로 이미지 전송하여 검증
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/checkFacePhoto'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: 'face_check.jpg',
          contentType: http_parser.MediaType('image', 'jpeg'),
        ),
      );

      debugPrint('[INFO] 백엔드로 이미지 전송 중...');
      final response =
          await request.send().timeout(const Duration(seconds: 15));
      final responseBody = await response.stream.bytesToString();

      debugPrint('[INFO] 백엔드 응답 코드: ${response.statusCode}');
      debugPrint('[INFO] 백엔드 응답: $responseBody');

      if (response.statusCode != 200) {
        debugPrint('[ERROR] 백엔드 오류: $responseBody');
        throw Exception('얼굴 검증 API 호출 실패: ${response.statusCode}');
      }

      final data = jsonDecode(responseBody);
      final isValid = data['isValid'] == true;
      final reason = data['reason'];

      if (!isValid) {
        debugPrint('[WARN] 얼굴 검증 실패: $reason');
      } else {
        debugPrint('[INFO] 얼굴 검증 통과');
      }

      return isValid;
    } catch (e) {
      debugPrint('[ERROR] checkIfIDPhoto 오류: $e');
      rethrow;
    }
  }

  void _handleScrollChange() {
    final bool scrolled = _verticalScrollController.hasClients &&
        _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  List<_PreviewItem> _getPreviewItems() {
    final List<_PreviewItem> items = [];

    if (idPhotoPath?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: false, // ✅ 항상 선택으로 표시
          label: '선택', // ✅ 항상 선택으로 표시
          defaultAsset: 'assets/icon_img/input/id_pic_user.png',
          imagePath: idPhotoPath,
          onRemove: () => _removeImageForFrame(0),
        ),
      );
    }

    if (optionalPhoto1Path?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: false,
          label: '선택',
          defaultAsset: 'assets/icon_img/input/id_pic_user_2.png',
          imagePath: optionalPhoto1Path,
          onRemove: () => _removeImageForFrame(1),
        ),
      );
    }

    if (optionalPhoto2Path?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: false,
          label: '선택',
          defaultAsset: 'assets/icon_img/input/id_pic_user_2.png',
          imagePath: optionalPhoto2Path,
          onRemove: () => _removeImageForFrame(2),
        ),
      );
    }

    return items;
  }

  void _changePreviewIndex(int delta, int length) {
    if (length <= 1) return;
    setState(() {
      final next = _previewIndex + delta;
      _previewIndex = ((next % length) + length) % length;
    });
  }

  Future<void> _uploadImageData() async {
    // ✅ userId 유효성 검사 및 SharedPreferences에서 가져오기
    String userId = widget.userId;

    if (userId.isEmpty) {
      debugPrint('[WARN] widget.userId가 비어있음, SharedPreferences에서 가져오기 시도');
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';

      if (userId.isEmpty) {
        debugPrint('[ERROR] userId를 찾을 수 없음');
        throw Exception('사용자 ID를 찾을 수 없습니다. 다시 로그인해주세요.');
      }

      debugPrint('[INFO] SharedPreferences에서 userId 가져옴: $userId');
    }

    try {
      // ✅ DB에 이미지가 이미 있는지 확인
      bool mainImageExists = false;
      bool subImageExists = false;

      try {
        // main 이미지 확인
        final mainCheckResponse = await http
            .get(
              Uri.parse('$serverUrl/checkImage/$userId/main'),
            )
            .timeout(const Duration(seconds: 10));

        if (mainCheckResponse.statusCode == 200) {
          final mainData = jsonDecode(mainCheckResponse.body);
          mainImageExists = mainData['exists'] == true;
          debugPrint('[INFO] DB main 이미지 존재 여부: $mainImageExists');
        }

        // sub 이미지 확인
        final subCheckResponse = await http
            .get(
              Uri.parse('$serverUrl/checkImage/$userId/sub'),
            )
            .timeout(const Duration(seconds: 10));

        if (subCheckResponse.statusCode == 200) {
          final subData = jsonDecode(subCheckResponse.body);
          subImageExists = subData['exists'] == true;
          debugPrint('[INFO] DB sub 이미지 존재 여부: $subImageExists');
        }
      } catch (checkError) {
        debugPrint('[WARN] 이미지 존재 확인 중 오류 (계속 진행): $checkError');
      }

      // 필수 이미지: DB에 없고 로컬에 있으면 업로드
      if (!mainImageExists && idPhotoPath != null && idPhotoPath!.isNotEmpty) {
        debugPrint('[INFO] 필수 이미지 업로드 시작');
        await _uploadImageWithType(idPhotoPath!, userId, 'id', 'id');
      } else if (mainImageExists) {
        debugPrint('[INFO] 필수 이미지 이미 DB에 존재 - 업로드 건너뜀');
      }

      // 선택 이미지: DB에 없고 로컬에 있으면 업로드
      if (!subImageExists) {
        if (optionalPhoto1Path != null && optionalPhoto1Path!.isNotEmpty) {
          debugPrint('[INFO] 선택 이미지1 업로드 시작');
          await _uploadImageWithType(optionalPhoto1Path!, userId,
              optionalPhoto1Type ?? 'side', optionalPhoto1Type ?? 'side');
        }
        if (optionalPhoto2Path != null && optionalPhoto2Path!.isNotEmpty) {
          debugPrint('[INFO] 선택 이미지2 업로드 시작');
          await _uploadImageWithType(optionalPhoto2Path!, userId,
              optionalPhoto2Type ?? 'side', optionalPhoto2Type ?? 'side');
        }
      } else {
        debugPrint('[INFO] 선택 이미지 이미 DB에 존재 - 업로드 건너뜀');
      }

      // 기존 변수들 (하위 호환성)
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
      if (shortformVideoPath != null && _isShortformPendingUpload) {
        debugPrint('[INFO] 숏폼 업로드 시작: $shortformVideoPath');
        await _uploadShortform(File(shortformVideoPath!));
      } else {
        debugPrint('[INFO] 선택된 숏폼 없음 - 업로드 건너뜀');
      }

      // fileUploadOnly 모드일 때는 profile_user.dart로 이동
      if (widget.fileUploadOnly) {
        if (mounted) {
          Navigator.of(context).pop(true);
        }
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_1');
        // ✅ shape_input_progress 삭제 (핫리로드 시 숏폼 페이지로 돌아가지 않도록)
        await prefs.remove('shape_input_progress_$userId');
        debugPrint('📍 진행 상태 저장: career_1, shape_input_progress 삭제');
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
  Future<void> _uploadImageWithType(String imagePath, String userId,
      String fileType, String photoType) async {
    try {
      debugPrint(
          '[INFO] $fileType 이미지 업로드 시작: $imagePath (photoType: $photoType)');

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
      request.fields['imageType'] =
          fileType == 'id' ? 'main' : 'sub'; // ✅ type: main 또는 sub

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
        if (!mounted) return;

        // ✅ isEditMode일 때는 이미지 저장 후 바로 이전 페이지로 돌아감
        if (widget.isEditMode) {
          debugPrint('📍 편집 모드 - 이미지 저장 완료, 이전 페이지로 이동');
          Navigator.of(context).pop(true); // true 반환하여 새로고침 트리거
          return;
        }

        // ✅ requireImageForApply 모드일 때는 이미지 저장 후 바로 이전 페이지로 돌아감
        if (widget.requireImageForApply) {
          debugPrint('📍 지원하기 플로우 - 이미지 저장 완료, 이전 페이지로 이동');
          Navigator.of(context).pop(true); // true 반환하여 지원하기 계속 진행
          return;
        }

        setState(() {
          _currentStep = CareerInputStep.shortform;
        });
        // 진행 상태 저장
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? widget.userId;
        if (userId.isNotEmpty) {
          await prefs.setString('shape_input_progress_$userId', 'shortform');
          debugPrint('📍 진행 상태 저장: shortform (숏폼 업로드)');
        }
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
    // 초기 스텝 설정 (위젯에서 전달받거나 기본값 사용)
    _currentStep = widget.initialStep ?? CareerInputStep.images;

    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    _loadDataFromDB(); // ✅ DB에서 데이터 조회
    _checkExistingShortform(); // ✅ 서버에서 기존 숏폼 체크
    // ✅ 편집 모드가 아닐 때만 저장된 진행 상태 확인 및 이동
    if (!widget.isEditMode) {
      _checkAndNavigateToSavedProgress();
    }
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

  // 업로드 프레임 빌드 (90x90 정사각형)
  Widget _buildUploadFrame({
    required bool isRequired,
    required String? imagePath,
    required VoidCallback onTap,
    required VoidCallback onRemove,
    String? label, // ✅ 프레임 내부 상단 라벨 (선택)
  }) {
    final bool hasImage = imagePath?.isNotEmpty ?? false;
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
            // ✅ 상단 라벨 (label이 있을 경우에만 표시)
            if (label != null)
              Positioned(
                top: 4.h,
                left: 0,
                right: 0,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),
              ),
            if (hasImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: imagePath!.startsWith('http')
                    ? Image.network(
                        imagePath,
                        width: 95.w,
                        height: 90.w,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 95.w,
                            height: 90.w,
                            color: Colors.grey.shade300,
                            child: Icon(
                              Icons.image_not_supported,
                              size: 30,
                              color: Colors.grey.shade500,
                            ),
                          );
                        },
                      )
                    : Image.file(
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
            if (hasImage)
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
                      ? Colors.red.withOpacity(0.9)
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

  Widget _buildPreviewCard({
    required bool isRequired,
    required String label,
    required String defaultAsset,
    required String? imagePath,
    required VoidCallback onRemove,
    double? customWidth,
    double? customHeight,
  }) {
    final bool hasImage = imagePath?.isNotEmpty ?? false;
    final double targetWidth = customWidth ?? (hasImage ? 210.w : 180.w);
    final double targetHeight = customHeight ?? (hasImage ? 270.h : 230.h);
    final Color tagColor =
        isRequired ? Colors.red.withOpacity(0.9) : Colors.blue.withOpacity(0.9);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: targetWidth,
      height: targetHeight,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 22,
            spreadRadius: 2,
            offset: Offset.zero,
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: hasImage
                ? (imagePath!.startsWith('http')
                    ? Image.network(
                        imagePath,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: Lottie.asset(
                                'assets/lottie/loading_ui.json',
                                fit: BoxFit.contain,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('⚠️ 이미지 로드 실패: $error');
                          return Image.asset(
                            defaultAsset,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          );
                        },
                      )
                    : Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ))
                : Image.asset(
                    defaultAsset,
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    width: double.infinity,
                    height: double.infinity,
                  ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              decoration: BoxDecoration(
                color: tagColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(14.r),
                  bottomRight: Radius.circular(14.r),
                ),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                ),
              ),
            ),
          ),
          if (hasImage)
            Positioned(
              top: 8.h,
              right: 8.w,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 16.sp,
                  ),
                ),
              ),
            ),
        ],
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
      // 필수 사진(frameIndex == 0)일 때는 정면 얼굴 검증
      if (frameIndex == 0) {
        try {
          debugPrint('[INFO] 필수 사진 검증 시작');
          final bytes = await pickedFile.readAsBytes();
          final isValidIDPhoto = await checkIfIDPhoto(bytes);

          if (!isValidIDPhoto) {
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("정면 사진이 아닙니다"),
                  content: const Text(
                      "필수 사진은 얼굴이 정면을 향하고 있는 증명사진 형태의 사진이어야 합니다. 다시 선택해주세요."),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("확인"),
                    ),
                  ],
                ),
              );
            }
            debugPrint('[WARN] 정면 사진 검증 실패');
            return; // 등록 거부
          }
          debugPrint('[INFO] 정면 사진 검증 통과');
        } catch (e) {
          debugPrint('[ERROR] 얼굴 검증 중 오류: $e');
          // 검증 실패 시에도 일단 등록은 허용 (API 오류 등의 경우)
          if (mounted) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("검증 오류"),
                content: Text(
                    "얼굴 검증 중 오류가 발생했습니다.\n계속 진행하시겠습니까?\n\n오류: ${e.toString()}"),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("취소"),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        idPhotoPath = pickedFile.path;
                      });
                    },
                    child: const Text("계속"),
                  ),
                ],
              ),
            );
            return;
          }
        }
      }

      setState(() {
        if (frameIndex == 0) {
          idPhotoPath = pickedFile.path;
        } else if (frameIndex == 1) {
          optionalPhoto1Path = pickedFile.path;
        } else if (frameIndex == 2) {
          optionalPhoto2Path = pickedFile.path;
        }
      });
    }
  }

  // 이미지 제거 (프레임 인덱스별)
  void _removeImageForFrame(int frameIndex) {
    // ✅ 먼저 로컬 상태 즉시 업데이트 (UI 반응성 향상)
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
      if (!_hasAnyPreviewImage) {
        _previewIndex = 0;
      }
    });

    // ✅ 백그라운드에서 DB 삭제 수행
    _deleteImageFromDB(frameIndex);
  }

  // DB에서 이미지 삭제
  Future<void> _deleteImageFromDB(int frameIndex) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      if (userId.isNotEmpty) {
        // imageType 결정: frameIndex 0은 'main', 나머지는 'sub'
        final imageType = frameIndex == 0 ? 'main' : 'sub';

        debugPrint('[INFO] DB 이미지 삭제 시작 - type: $imageType, frameIndex: $frameIndex');

        final deleteResponse = await http
            .delete(
              Uri.parse('$serverUrl/deleteImage/$userId/$imageType'),
            )
            .timeout(const Duration(seconds: 10));

        debugPrint('[INFO] DB 이미지 삭제 응답: ${deleteResponse.statusCode}');

        if (deleteResponse.statusCode == 200) {
          final deleteData = jsonDecode(deleteResponse.body);
          debugPrint('[INFO] DB 이미지 삭제 완료: ${deleteData['deleted']}개');
        }
      }
    } catch (e) {
      debugPrint('[ERROR] DB 이미지 삭제 중 오류: $e');
    }
  }

  /// 서버에서 기존 숏폼 체크
  Future<void> _checkExistingShortform() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    try {
      debugPrint('[INFO] 서버에서 기존 숏폼 체크 시작 - userId: $userId');
      final response = await http
          .get(
            Uri.parse('$serverUrl/checkShortform/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[INFO] 숏폼 체크 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('[INFO] 숏폼 체크 결과: $data');

        if (data['exists'] == true) {
          setState(() {
            shortformVideoUrl = data['videoUrl'];
          });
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

      if (shortformVideoUrl == null || shortformVideoUrl!.isEmpty) {
        await _removeLocalShortform(showMessage: true);
        return;
      }

      final response = await http
          .delete(
            Uri.parse('$serverUrl/deleteShortform/$userId'),
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[INFO] 숏폼 삭제 응답 코드: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 404) {
        await _removeLocalShortform(showMessage: response.statusCode == 200);
        if (response.statusCode == 404) {
          debugPrint('[WARN] 서버에 삭제할 숏폼이 없어 404 반환 - 로컬만 초기화');
        }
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

  Future<void> _removeLocalShortform({bool showMessage = false}) async {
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
      _isShortformPendingUpload = false;
    });

    if (showMessage && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('숏폼이 삭제되었습니다.')),
      );
    }
  }

  /// 캐시에서 데이터 복원
  /// DB에서 이미지 데이터 조회
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    try {
      debugPrint('🔍 [0_upload_shape] DB에서 이미지 데이터 조회 시작');
      debugPrint('   - userId: $userId');
      debugPrint('   - URL: $serverUrl/getImages/$userId');

      final response = await http.get(
        Uri.parse('$serverUrl/getImages/$userId'),
      );

      debugPrint('📡 [0_upload_shape] 응답 코드: ${response.statusCode}');
      debugPrint('📡 [0_upload_shape] 응답 본문: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];

          if (mounted) {
            setState(() {
              // DB에서 조회한 URL을 로컬 경로처럼 사용
              // (실제로는 S3 URL이지만, 앱에서는 표시용으로 사용)
              idPhotoPath = data['id'];
              optionalPhoto1Path = data['full'] ?? data['face'];
              optionalPhoto2Path = data['side'];
              optionalPhoto1Type = data['full'] != null ? 'full' : 'face';
              optionalPhoto2Type = 'side';
              shortformVideoUrl = data['shortform'];

              debugPrint('✅ [0_upload_shape] DB 데이터 로드 완료');
              debugPrint('   - ID Photo: $idPhotoPath');
              debugPrint('   - Optional 1: $optionalPhoto1Path');
              debugPrint('   - Optional 2: $optionalPhoto2Path');
              debugPrint('   - Shortform: $shortformVideoUrl');
            });
          }
        } else {
          debugPrint('📭 [0_upload_shape] 저장된 이미지 데이터 없음: ${json.toString()}');
        }
      } else {
        debugPrint('⚠️ [0_upload_shape] 이미지 조회 실패: ${response.statusCode}');
        debugPrint('   - 응답 본문: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ [0_upload_shape] DB 조회 오류: $e');
    }

    // 진행 상태는 유지 (리로드 시 마지막 페이지로 이동)
    // ✅ requireImageForApply 모드에서는 진행 상태 복원 건너뛰기
    if (widget.initialStep == null && !widget.fileUploadOnly && !widget.requireImageForApply) {
      final progressState = prefs.getString('shape_input_progress_$userId');
      debugPrint('📍 저장된 진행 상태: $progressState');

      if (progressState == 'shortform') {
        setState(() {
          _currentStep = CareerInputStep.shortform;
        });
        debugPrint('📍 진행 상태 복원: shortform (숏폼 업로드 페이지)');
      }
    }
  }

  /// 저장된 진행 상태 확인 및 해당 페이지로 이동
  Future<void> _checkAndNavigateToSavedProgress() async {
    // fileUploadOnly 모드거나 initialStep이 지정된 경우 또는 requireImageForApply 모드인 경우 체크하지 않음
    if (widget.fileUploadOnly || widget.initialStep != null || widget.requireImageForApply) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    // 경력 입력 진행 상태 확인
    final careerProgress = prefs.getString('career_input_progress_$userId');
    // 학력 입력 진행 상태 확인
    final schoolProgress = prefs.getString('school_input_progress_$userId');
    // 자기소개 입력 진행 상태 확인
    final selfintroProgress =
        prefs.getString('selfintro_input_progress_$userId');
    // 추가정보 입력 진행 상태 확인
    final additionalProgress =
        prefs.getString('additional_input_progress_$userId');

    debugPrint('📍 [0_upload_shape] 저장된 진행 상태 확인:');
    debugPrint('   - careerProgress: $careerProgress');
    debugPrint('   - schoolProgress: $schoolProgress');
    debugPrint('   - selfintroProgress: $selfintroProgress');
    debugPrint('   - additionalProgress: $additionalProgress');

    // 우선순위: additional > selfintro > career_4/5 > school_4 > 기타
    if (additionalProgress == 'additional') {
      // 추가정보 입력 페이지로 이동
      debugPrint('📍 [0_upload_shape] 추가정보 입력 페이지로 이동');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const UserCareerbasicState(),
            ),
          );
        }
      });
    } else if (selfintroProgress == 'selfintro') {
      // 자기소개 입력 페이지로 이동
      debugPrint('📍 [0_upload_shape] 자기소개 입력 페이지로 이동');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const UserCareerInputSelfIntro(),
            ),
          );
        }
      });
    } else if (careerProgress == 'career_4' || careerProgress == 'career_5') {
      // 경력 입력 페이지의 자격증/포트폴리오 페이지로 이동
      debugPrint('📍 [0_upload_shape] 경력 입력 페이지로 이동: $careerProgress');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => UserCareerInput(userId: userId),
            ),
          );
        }
      });
    } else if (schoolProgress == 'school_4') {
      // 학력 입력 페이지의 졸업증명서 페이지로 이동
      debugPrint('📍 [0_upload_shape] 학력 입력 페이지로 이동: $schoolProgress');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => UserEducationInput(userId: userId),
            ),
          );
        }
      });
    }
    // 그 외의 경우 현재 페이지(0_upload_shape) 유지
  }

  /// 캐시 저장 함수 제거됨 - DB에 즉시 저장하는 방식으로 변경

  void _handleBackAction() {
    // fileUploadOnly 모드일 때는 profile_user.dart로 이동
    if (widget.fileUploadOnly) {
      Navigator.of(context).pop();
      return;
    }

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
              _hasAnyPreviewImage ? '미리 보기' : '예시 이미지',
              style: TextStyle(
                fontSize: 16.sp,
                color: Colors.grey[600],
                fontFamily: 'NotoSansKR',
              ),
            ),
            SizedBox(height: 12.h),
            if (_hasAnyPreviewImage)
              Builder(
                builder: (context) {
                  final previewItems = _getPreviewItems();
                  final length = previewItems.length;
                  final safeIndex =
                      length == 0 ? 0 : _previewIndex.clamp(0, length - 1);
                  final currentItem =
                      length == 0 ? null : previewItems[safeIndex];

                  Color _arrowColor(bool enabled) =>
                      enabled ? const Color(0xFFEAB349) : Colors.grey[300]!;

                  Widget _buildArrowButton({
                    required bool enabled,
                    required IconData icon,
                    required VoidCallback onTap,
                  }) {
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 18,
                            spreadRadius: 0,
                            offset: Offset.zero,
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: enabled ? onTap : null,
                        icon: Icon(
                          icon,
                          size: 30.sp,
                          color: _arrowColor(enabled),
                        ),
                      ),
                    );
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildArrowButton(
                        enabled: length > 1,
                        icon: Icons.chevron_left,
                        onTap: () => _changePreviewIndex(-1, length),
                      ),
                      SizedBox(width: 16.w),
                      if (currentItem != null)
                        _buildPreviewCard(
                          isRequired: currentItem.isRequired,
                          label: currentItem.label,
                          defaultAsset: currentItem.defaultAsset,
                          imagePath: currentItem.imagePath,
                          onRemove: currentItem.onRemove,
                        ),
                      SizedBox(width: 16.w),
                      _buildArrowButton(
                        enabled: length > 1,
                        icon: Icons.chevron_right,
                        onTap: () => _changePreviewIndex(1, length),
                      ),
                    ],
                  );
                },
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPreviewCard(
                    isRequired: false, // ✅ 항상 선택으로 표시
                    label: '선택', // ✅ 항상 선택으로 표시
                    defaultAsset: 'assets/icon_img/input/id_pic_user.png',
                    imagePath: null,
                    onRemove: () {},
                    customWidth: 165.w,
                    customHeight: 215.h,
                  ),
                  SizedBox(width: 16.w),
                  _buildPreviewCard(
                    isRequired: false,
                    label: '선택',
                    defaultAsset: 'assets/icon_img/input/id_pic_user_2.png',
                    imagePath: null,
                    onRemove: () {},
                    customWidth: 165.w,
                    customHeight: 215.h,
                  ),
                ],
              ),
            SizedBox(height: 32.h),
            if (idPhotoPath == null ||
                optionalPhoto1Path == null ||
                optionalPhoto2Path == null)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16.w,
                runSpacing: 12.h,
                children: [
                  if (idPhotoPath == null)
                    _buildUploadFrame(
                      isRequired: false, // ✅ 항상 선택으로 표시
                      imagePath: idPhotoPath,
                      onTap: () => _pickImageForFrame(0),
                      onRemove: () => _removeImageForFrame(0),
                      label: '정면사진', // ✅ 프레임 내부 상단에 라벨 표시
                    ),
                  if (optionalPhoto1Path == null)
                    _buildUploadFrame(
                      isRequired: false,
                      imagePath: optionalPhoto1Path,
                      onTap: () => _pickImageForFrame(1),
                      onRemove: () => _removeImageForFrame(1),
                    ),
                  if (optionalPhoto2Path == null)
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
                '첫번째 이미지는 정면을 보고 있는 사진을 업로드 해주세요!',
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
        "짧은 영상으로 나를 소개해봐요!",
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
      SizedBox(height: 12.h),
      Text(
        '30초 내외의 숏폼 영상으로 개성과 매력을 보여주세요.\n영상이 길거나 파일이 손상되면 업로드가 실패할 수 있어요.\n\n숏폼은 필수 업로드가 아닌 선택 사항입니다.',
        style: TextStyle(
          fontSize: 13.sp,
          color: Colors.grey[600],
          fontFamily: 'NotoSansKR',
          height: 1.4,
        ),
      ),
      SizedBox(height: 100.h),
      UploadShortForm(
        initialVideoPath: shortformVideoPath,
        initialVideoUrl: shortformVideoUrl, // ✅ DB에서 로드한 S3 URL 전달
        onShortformUploaded: (file) async {
          debugPrint('[INFO] 숏폼 선택됨: ${file.path}');
          shortformVideoPath = file.path;
          shortformVideoUrl = null;
          _isShortformPendingUpload = true;
        },
        onShortformDeleted: () async {
          await _deleteShortform();
        },
        onCompressionStateChanged: (isCompressing) {
          setState(() {
            _isShortformCompressing = isCompressing;
          });
          debugPrint('🎬 숏폼 압축 상태 변경: $isCompressing');
        },
      ),
      SizedBox(height: 24.h),
    ];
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
                  onPressed: _isSaving ? null : _handleBackAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    _currentStep == CareerInputStep.shortform ? "이전" : "뒤로",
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
                  onPressed: _isPrimaryButtonEnabled
                      ? () async {
                          await saveDataToServer();
                        }
                      : null,
                  style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    shape: MaterialStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    backgroundColor:
                        MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey.shade700;
                      }
                      return const Color(0xFFEAB349);
                    }),
                  ),
                  child: Text(
                    widget.fileUploadOnly &&
                            _currentStep == CareerInputStep.shortform
                        ? "저장"
                        : (_currentStep == CareerInputStep.images
                            ? "다음"
                            : "다음"),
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
        preferredSize: Size.fromHeight(80.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
          currentStep: 1,
          totalSteps: 8,
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // 1. 스크롤 가능한 컨텐츠 (헤더 + 공간 + 숏폼)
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
                      if (_currentStep == CareerInputStep.images)
                        ..._buildImageStepWidgets()
                      else
                        ..._buildShortformStepWidgets(),
                    ],
                  ),
                ),
              ),
              // 2. 하단 고정 버튼 (job_post_create 스타일)
              _buildBottomButton(),
            ],
          ),
          // ✅ 화면 중앙 로딩 오버레이
          if (_isSaving || _isShortformCompressing)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 120.w,
                      height: 120.h,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      _isShortformCompressing ? '영상 압축 중...' : '저장 중...',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansKR',
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 다음 페이지로 이동하는 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          UserEducationInput(userId: widget.userId),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // 왼쪽에서 오른쪽으로 슬라이드
        final offsetAnimation = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }
}
