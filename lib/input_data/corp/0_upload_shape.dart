import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '1_select_info.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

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

class CorpCareerImage extends StatefulWidget {
  final String corpId; // ✅ 이 줄 추가
  final bool isEditMode; // 프로필 편집 모드 (저장 후 이전 페이지로 돌아감)

  const CorpCareerImage({
    Key? key,
    required this.corpId,
    this.isEditMode = false,
  }) : super(key: key);

  @override
  CorpCareerInputImageState createState() => CorpCareerInputImageState();
}

// State 클래스 이름을 public으로 변경
class CorpCareerInputImageState extends State<CorpCareerImage> {
  // 이미지 경로 저장 (단일 경로로 변경)
  String? logoPath; // 회사 로고
  String? overview1Path; // 회사 전경 1
  String? overview2Path; // 회사 전경 2
  String? interior1Path; // 회사 내부 1
  String? interior2Path; // 회사 내부 2

  // 기존 변수들 (하위 호환성을 위해 유지)
  List<String> overViewPaths = [];
  List<String> overViewPaths2 = [];
  List<String> overViewPaths3 = [];
  List<String> inViewPaths = [];
  List<String> inViewPaths2 = [];

  final int groupLimit = 2;

  // 서버 URL
  final String serverUrl = "${AppConfig.apiBaseUrl}/corp_career_input0";

  bool _isSaving = false;

  // 중복 업로드 방지를 위한 원본 경로 저장 (DB 로드 시점의 경로)
  String? _originalLogoPath;
  String? _originalOverview1Path;
  String? _originalOverview2Path;
  String? _originalInterior1Path;
  String? _originalInterior2Path;

  // 이미지가 S3 URL인지 확인 (이미 업로드된 이미지)
  bool _isS3Url(String? path) {
    if (path == null || path.isEmpty) return false;
    return path.startsWith('http://') || path.startsWith('https://');
  }

  // 이미지가 새로 추가되었는지 확인 (로컬 파일이고 원본과 다름)
  bool _isNewLocalImage(String? currentPath, String? originalPath) {
    if (currentPath == null || currentPath.isEmpty) return false;
    if (_isS3Url(currentPath)) return false; // S3 URL은 이미 업로드됨
    if (currentPath == originalPath) return false; // 원본과 동일하면 업로드 불필요
    return true; // 새로 추가된 로컬 이미지
  }

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  int _previewIndex = 0;

  bool get _hasAnyPreviewImage =>
      (logoPath?.isNotEmpty ?? false) ||
      (overview1Path?.isNotEmpty ?? false) ||
      (overview2Path?.isNotEmpty ?? false) ||
      (interior1Path?.isNotEmpty ?? false) ||
      (interior2Path?.isNotEmpty ?? false);

  bool get _isPrimaryButtonEnabled {
    if (_isSaving) return false;
    // 로고는 필수이므로 로고가 있어야 다음 버튼 활성화
    return logoPath?.isNotEmpty ?? false;
  }

  // _saveData() 함수: 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    final String corpId = widget.corpId;

    // 새로 추가된 이미지가 있는지 확인
    final bool hasNewImages =
        _isNewLocalImage(logoPath, _originalLogoPath) ||
        _isNewLocalImage(overview1Path, _originalOverview1Path) ||
        _isNewLocalImage(overview2Path, _originalOverview2Path) ||
        _isNewLocalImage(interior1Path, _originalInterior1Path) ||
        _isNewLocalImage(interior2Path, _originalInterior2Path);

    if (!hasNewImages) {
      debugPrint('⏭️ 새로 추가된 이미지 없음 - 업로드 스킵');
      return;
    }

    try {
      // ✅ 새로운 단일 경로 업로드 (새로 추가된 이미지만)
      if (_isNewLocalImage(logoPath, _originalLogoPath)) {
        await _uploadImageWithType(logoPath!, corpId, 'overview', isLogo: true); // 로고는 main
        _originalLogoPath = logoPath; // 업로드 후 원본 업데이트
      }
      if (_isNewLocalImage(overview1Path, _originalOverview1Path)) {
        await _uploadImageWithType(overview1Path!, corpId, 'overview', isLogo: false); // 나머지는 sub
        _originalOverview1Path = overview1Path;
      }
      if (_isNewLocalImage(overview2Path, _originalOverview2Path)) {
        await _uploadImageWithType(overview2Path!, corpId, 'overview', isLogo: false); // 나머지는 sub
        _originalOverview2Path = overview2Path;
      }
      if (_isNewLocalImage(interior1Path, _originalInterior1Path)) {
        await _uploadImageWithType(interior1Path!, corpId, 'inview', isLogo: false); // 나머지는 sub
        _originalInterior1Path = interior1Path;
      }
      if (_isNewLocalImage(interior2Path, _originalInterior2Path)) {
        await _uploadImageWithType(interior2Path!, corpId, 'inview', isLogo: false); // 나머지는 sub
        _originalInterior2Path = interior2Path;
      }

      // ✅ 기존 리스트 업로드 (하위 호환성) - 로컬 파일만 업로드
      await _uploadImages(overViewPaths.where((p) => !_isS3Url(p)).toList(), corpId, 'overview');
      await _uploadImages(overViewPaths2.where((p) => !_isS3Url(p)).toList(), corpId, 'overview');
      await _uploadImages(overViewPaths3.where((p) => !_isS3Url(p)).toList(), corpId, 'overview');
      await _uploadImages(inViewPaths.where((p) => !_isS3Url(p)).toList(), corpId, 'inview');
      await _uploadImages(inViewPaths2.where((p) => !_isS3Url(p)).toList(), corpId, 'inview');

      // ✅ 업로드 완료 후 DB 저장 시간 확보를 위한 지연 (로고가 첫 번째로 조회되도록)
      // 로고를 먼저 업로드했으므로, DB에 저장되는 시간을 확보
      await Future.delayed(const Duration(milliseconds: 1000));

      debugPrint('[INFO] 모든 이미지 업로드 완료');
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

  /// 단일 이미지 업로드
  Future<void> _uploadImageWithType(
      String imagePath, String corpId, String fileType, {bool isLogo = false}) async {
    try {
      debugPrint('[INFO] $fileType 이미지 업로드 시작: $imagePath');

      final file = File(imagePath);
      if (!await file.exists()) {
        debugPrint('[WARN] 파일이 존재하지 않음: $imagePath');
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/uploadFiles'),
      );

      request.fields['corpId'] = corpId;
      request.fields['fileType'] = fileType;
      request.fields['isLogo'] = isLogo ? 'true' : 'false';
      request.fields['imageType'] = isLogo ? 'main' : 'sub'; // ✅ type: main 또는 sub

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
      final responseBody = await response.stream.bytesToString();
      debugPrint('[INFO] 업로드 응답 코드: ${response.statusCode}');
      debugPrint('[INFO] 업로드 응답 본문: $responseBody');

      if (response.statusCode != 200) {
        debugPrint('[ERROR] 업로드 실패: ${response.statusCode} $responseBody');
        throw Exception('$fileType 이미지 업로드 실패: ${response.statusCode}');
      }

      // 응답 본문 확인
      try {
        final responseJson = jsonDecode(responseBody);
        debugPrint('[INFO] 업로드 응답 JSON: $responseJson');
        if (responseJson['message'] != null) {
          debugPrint('[INFO] 업로드 메시지: ${responseJson['message']}');
        }
        if (responseJson['s3Url'] != null) {
          debugPrint('[INFO] 업로드된 S3 URL: ${responseJson['s3Url']}');
        }
      } catch (e) {
        debugPrint('[WARN] 응답 본문 파싱 실패: $e');
      }

      debugPrint('[INFO] $fileType 이미지 업로드 성공: $imagePath');
      
      // ✅ 각 이미지 업로드 후 짧은 지연 (DB 저장 시간 확보)
      await Future.delayed(const Duration(milliseconds: 200));
    } catch (e) {
      debugPrint('[ERROR] $fileType 이미지 업로드 중 오류: $e');
      rethrow;
    }
  }

  Future<void> _uploadImages(
      List<String> imagePaths, String corpId, String fileType) async {
    // ✅ 빈 리스트는 건너뛰기
    if (imagePaths.isEmpty) {
      debugPrint('[INFO] $fileType 이미지가 없어서 업로드 건너뜀');
      return;
    }

    for (final path in imagePaths) {
      debugPrint('📤 [업로드 시작] $fileType: $path');

      // ✅ 파일 존재 여부 확인
      final file = File(path);
      if (!await file.exists()) {
        debugPrint('[WARN] 파일이 존재하지 않음: $path');
        continue; // 존재하지 않는 파일은 건너뜀
      }

      final fileSize = await file.length();
      debugPrint('[INFO] 파일 크기: $fileSize bytes');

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

        request.fields['corpId'] = corpId;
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

        // ✅ 타임아웃 설정 (5분)
        final response = await request.send().timeout(
          const Duration(minutes: 5),
          onTimeout: () {
            debugPrint('⏱️ [타임아웃] $fileType 업로드 시간 초과');
            throw Exception('업로드 시간이 초과되었습니다. 네트워크 연결을 확인해주세요.');
          },
        );

        final responseBody = await response.stream.bytesToString();
        debugPrint('[INFO] 업로드 응답 코드: ${response.statusCode}');
        debugPrint('[INFO] 업로드 응답 본문: $responseBody');

        if (response.statusCode != 200) {
          debugPrint('❌ [업로드 실패] $fileType: ${response.statusCode} - $responseBody');
          throw Exception('$fileType 이미지 업로드 실패: ${response.statusCode}');
        }

        // 응답 본문 확인
        try {
          final responseJson = jsonDecode(responseBody);
          debugPrint('[INFO] 업로드 응답 JSON: $responseJson');
          if (responseJson['message'] != null) {
            debugPrint('[INFO] 업로드 메시지: ${responseJson['message']}');
          }
          if (responseJson['s3Url'] != null) {
            debugPrint('[INFO] 업로드된 S3 URL: ${responseJson['s3Url']}');
          }
        } catch (e) {
          debugPrint('[WARN] 응답 본문 파싱 실패: $e');
        }

        debugPrint('✅ [업로드 성공] $fileType: $path');
        
        // ✅ 각 이미지 업로드 후 짧은 지연 (DB 저장 시간 확보)
        await Future.delayed(const Duration(milliseconds: 200));
      } catch (e) {
        debugPrint('🔴 [업로드 오류] $fileType: $e');
        rethrow;
      }
    }
  }

  // 외부에서 호출할 수 있는 public 메서드
  Future<void> saveDataToServer() async {
    if (_isSaving) return;

    // ✅ 필수 이미지(로고) 체크
    if (logoPath == null || logoPath!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("기업 로고는 필수입니다. 로고를 등록해주세요.")),
        );
      }
      return;
    }

    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();

      // ✅ isEditMode일 때는 이미지 저장 후 바로 이전 페이지로 돌아감
      if (widget.isEditMode) {
        debugPrint('📍 편집 모드 - 이미지 저장 완료, 이전 페이지로 이동');
        if (mounted) {
          Navigator.of(context).pop(true); // true 반환하여 새로고침 트리거
        }
        return;
      }

      // ✅ 경력 입력 진행 상태 저장
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId') ?? widget.corpId;
      if (corpId.isNotEmpty) {
        await prefs.setString(
            'corp_career_input_progress_$corpId', 'corp_1');
        debugPrint('📍 진행 상태 저장: corp_1');
      }

      if (mounted) {
        // 2️⃣ 완료 후 페이지 이동
        Navigator.of(context).push(_createCardRoute());
      }
    } catch (e) {
      if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
      }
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
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    _loadDataFromDB(); // ✅ DB에서 데이터 복원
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

  /// DB에서 데이터 복원
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId') ?? widget.corpId;
    if (corpId.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp_career_input0/getImages?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['images'] != null) {
          final List<dynamic> images = json['images'];

          if (mounted) {
            setState(() {
              // type='main'인 첫 번째 이미지를 로고로 설정
              final mainImages = images.where((img) => img['type'] == 'main').toList();
              final subImages = images.where((img) => img['type'] == 'sub').toList();

              if (mainImages.isNotEmpty) {
                logoPath = mainImages[0]['url'];
              }

              // sub 이미지들을 overview1, overview2에 할당
              if (subImages.isNotEmpty) {
                overview1Path = subImages[0]['url'];
              }
              if (subImages.length > 1) {
                overview2Path = subImages[1]['url'];
              }

              // 원본 경로 저장 (중복 업로드 방지용)
              _originalLogoPath = logoPath;
              _originalOverview1Path = overview1Path;
              _originalOverview2Path = overview2Path;
              _originalInterior1Path = interior1Path;
              _originalInterior2Path = interior2Path;
            });
            debugPrint('📥 DB에서 데이터 복원 완료 (corp_page0)');
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ DB 데이터 로드 실패: $e');
    }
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
                  onPressed: null, // ✅ 이전 버튼 비활성화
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
                    "다음",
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

  List<_PreviewItem> _getPreviewItems() {
    final List<_PreviewItem> items = [];

    if (logoPath?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: true,
          label: '기업 로고',
          defaultAsset: 'assets/icon_img/input/id_pic_user.png',
          imagePath: logoPath,
          onRemove: () => _removeImageForFrame(0),
        ),
      );
    }

    if (overview1Path?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: false,
          label: '전경',
          defaultAsset: 'assets/icon_img/input/id_pic_user_2.png',
          imagePath: overview1Path,
          onRemove: () => _removeImageForFrame(1),
        ),
      );
    }

    if (overview2Path?.isNotEmpty ?? false) {
      items.add(
        _PreviewItem(
          isRequired: false,
          label: '전경',
          defaultAsset: 'assets/icon_img/input/id_pic_user_2.png',
          imagePath: overview2Path,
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
          logoPath = pickedFile.path;
        } else if (frameIndex == 1) {
          overview1Path = pickedFile.path;
        } else if (frameIndex == 2) {
          overview2Path = pickedFile.path;
        } else if (frameIndex == 3) {
          interior1Path = pickedFile.path;
        } else if (frameIndex == 4) {
          interior2Path = pickedFile.path;
        }
      });
    }
  }

  // 이미지 제거 (프레임 인덱스별)
  void _removeImageForFrame(int frameIndex) {
    // 삭제할 이미지 URL 저장 (DB 삭제용)
    String? imageToDelete;
    if (frameIndex == 0) {
      imageToDelete = logoPath;
    } else if (frameIndex == 1) {
      imageToDelete = overview1Path;
    } else if (frameIndex == 2) {
      imageToDelete = overview2Path;
    } else if (frameIndex == 3) {
      imageToDelete = interior1Path;
    } else if (frameIndex == 4) {
      imageToDelete = interior2Path;
    }

    // ✅ 먼저 로컬 상태 즉시 업데이트 (UI 반응성 향상)
    setState(() {
      if (frameIndex == 0) {
        logoPath = null;
        _originalLogoPath = null;
      } else if (frameIndex == 1) {
        overview1Path = null;
        _originalOverview1Path = null;
      } else if (frameIndex == 2) {
        overview2Path = null;
        _originalOverview2Path = null;
      } else if (frameIndex == 3) {
        interior1Path = null;
        _originalInterior1Path = null;
      } else if (frameIndex == 4) {
        interior2Path = null;
        _originalInterior2Path = null;
      }
      if (!_hasAnyPreviewImage) {
        _previewIndex = 0;
      }
    });

    // ✅ 백그라운드에서 DB 삭제 수행
    if (imageToDelete != null && _isS3Url(imageToDelete)) {
      _deleteImageFromDB(imageToDelete);
    }
  }

  // DB에서 이미지 삭제
  Future<void> _deleteImageFromDB(String imageUrl) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId') ?? widget.corpId;

      debugPrint('[INFO] DB 이미지 삭제 시작 - imageUrl: $imageUrl');

      final response = await http.delete(
        Uri.parse('$serverUrl/deleteImage'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'corpId': corpId,
          'imageUrl': imageUrl,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        debugPrint('[INFO] DB 이미지 삭제 완료: $imageUrl');
      } else {
        debugPrint('[ERROR] 이미지 삭제 실패: ${response.body}');
      }
    } catch (e) {
      debugPrint('[ERROR] DB 이미지 삭제 중 오류: $e');
    }
  }

  // 업로드 프레임 빌드 (90x90 정사각형)
  Widget _buildUploadFrame({
    required bool isRequired,
    required String? imagePath,
    required VoidCallback onTap,
    required VoidCallback onRemove,
  }) {
    final bool hasImage = imagePath?.isNotEmpty ?? false;
    final bool isUrl = _isS3Url(imagePath);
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
            if (hasImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: isUrl
                    ? Image.network(
                        imagePath!,
                        width: 95.w,
                        height: 90.w,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 95.w,
                            height: 90.w,
                            color: Colors.grey[200],
                            child: Icon(Icons.error, color: Colors.grey),
                          );
                        },
                      )
                    : Image.file(
                        File(imagePath!),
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
    String? customLabelText, // 예시 이미지용 커스텀 라벨 텍스트
  }) {
    final bool hasImage = imagePath?.isNotEmpty ?? false;
    final bool isUrl = _isS3Url(imagePath);
    final double targetWidth =
        customWidth ?? (hasImage ? 210.w : 180.w);
    final double targetHeight =
        customHeight ?? (hasImage ? 270.h : 230.h);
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
                ? (isUrl
                    ? Image.network(
                        imagePath!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            defaultAsset,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          );
                        },
                      )
                    : Image.file(
                        File(imagePath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ))
                : Image.asset(
                    defaultAsset,
                    fit: BoxFit.cover,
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
                customLabelText ?? (isRequired ? '필수' : '선택'),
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

  List<Widget> _buildImageStepWidgets() {
    return [
      Text(
        "우리 회사 사진을 등록해봐요!",
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
          color: Colors.black,
          fontFamily: 'NotoSansKR',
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
                    isRequired: true,
                    label: '기업 로고',
                    defaultAsset: 'assets/icon_img/input/id_pic_corp_1.png',
                    imagePath: null,
                    onRemove: () {},
                    customWidth: 165.w,
                    customHeight: 215.h,
                    customLabelText: '기업 로고',
                  ),
                  SizedBox(width: 16.w),
                  _buildPreviewCard(
                    isRequired: false,
                    label: '전경',
                    defaultAsset: 'assets/icon_img/input/id_pic_corp_2.png',
                    imagePath: null,
                    onRemove: () {},
                    customWidth: 165.w,
                    customHeight: 215.h,
                  ),
                ],
              ),
            SizedBox(height: 32.h),
            if (logoPath == null ||
                overview1Path == null ||
                overview2Path == null ||
                interior1Path == null ||
                interior2Path == null)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16.w,
                runSpacing: 12.h,
                children: [
                  if (logoPath == null)
                    _buildUploadFrame(
                      isRequired: true,
                      imagePath: logoPath,
                      onTap: () => _pickImageForFrame(0),
                      onRemove: () => _removeImageForFrame(0),
                    ),
                  if (overview1Path == null)
                    _buildUploadFrame(
                      isRequired: false,
                      imagePath: overview1Path,
                      onTap: () => _pickImageForFrame(1),
                      onRemove: () => _removeImageForFrame(1),
                    ),
                  if (overview2Path == null)
                    _buildUploadFrame(
                      isRequired: false,
                      imagePath: overview2Path,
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
                '기업 로고, 기업과 관련된 사진등을 업로드해주세요!',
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight = dynamicTopPadding + 50.h; // dynamicTopPadding + title area
    
    // 하단 버튼 높이 계산 (SafeArea 포함)
    final double bottomButtonHeight = 52.h + 32.r + media.viewPadding.bottom; // 버튼 높이 + padding + SafeArea

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 상단 콘텐츠 영역 (하단 버튼 높이만큼 bottom padding 추가)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomButtonHeight),
              child: Column(
                children: [
                  SizedBox(height: navHeight),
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
                          ..._buildImageStepWidgets(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '기업 정보 등록',
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              currentStep: 1,
              totalSteps: 9,
            ),
          ),

          // 하단 버튼 (고정)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomButton(),
          ),
          // ✅ 화면 중앙 로딩 오버레이
          if (_isSaving)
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
                      '저장 중...',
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

  /// 좌우 슬라이드 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => CorpCareerInput(
        corpId: widget.corpId,
      ), // 이동할 다음 페이지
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
