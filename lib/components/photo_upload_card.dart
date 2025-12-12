import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// 백엔드 API 엔드포인트
final String backendApiUrl = '${AppConfig.apiBaseUrl}/vision_api/validate';

class PhotoUploadCard extends StatefulWidget {
  final String? iconPath; // SVG 아이콘 경로 (null이면 camera.svg 사용)
  final String title; // 제목 (예: "필수", "선택")
  final String? subtitle; // 부제목
  final bool isRequired; // 필수 여부
  final bool isSmall; // 작은 사이즈 여부
  final Function(String path, String photoType)? onPhotoSelected; // photoType: 'full' or 'side'
  final String? initialPath; // 초기 이미지 경로
  final VoidCallback? onTap; // 카드 클릭 시 (다음 프레임으로 이동 등)

  const PhotoUploadCard({
    Key? key,
    this.iconPath,
    required this.title,
    this.subtitle,
    this.isRequired = false,
    this.isSmall = false,
    this.onPhotoSelected,
    this.initialPath,
    this.onTap,
  }) : super(key: key);

  @override
  State<PhotoUploadCard> createState() => _PhotoUploadCardState();
}

class _PhotoUploadCardState extends State<PhotoUploadCard> {
  String? _imagePath;
  String? _photoType; // 'full' or 'side'

  @override
  void initState() {
    super.initState();
    _imagePath = widget.initialPath;
  }

  @override
  void didUpdateWidget(PhotoUploadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPath != oldWidget.initialPath) {
      setState(() {
        _imagePath = widget.initialPath;
      });
    }
  }

  /// 이미지가 전신샷인지 측면 사진인지 자동 체크
  Future<String?> _checkPhotoType(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);

    try {
      // 전신샷 체크
      final fullResponse = await http.post(
        Uri.parse(backendApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'imageBase64': base64Image,
          'imageType': 'full',
        }),
      );

      if (fullResponse.statusCode == 200) {
        final fullResult = jsonDecode(fullResponse.body);
        if (fullResult['success'] == true && fullResult['valid'] == true) {
          return 'full'; // 전신샷
        }
      }

      // 측면 사진 체크 (face 타입으로 체크)
      final faceResponse = await http.post(
        Uri.parse(backendApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'imageBase64': base64Image,
          'imageType': 'face',
        }),
      );

      if (faceResponse.statusCode == 200) {
        final faceResult = jsonDecode(faceResponse.body);
        if (faceResult['success'] == true && faceResult['valid'] == true) {
          return 'side'; // 측면 사진
        }
      }

      // 둘 다 아니면 기본값으로 'side' 반환
      return 'side';
    } catch (e) {
      debugPrint('[ERROR] 사진 타입 체크 실패: $e');
      return 'side'; // 기본값
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;

      final imageBytes = await picked.readAsBytes();
      
      // 필수 사진(증명사진)인 경우 id 타입으로 검증
      if (widget.isRequired) {
        final response = await http.post(
          Uri.parse(backendApiUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'imageBase64': base64Encode(imageBytes),
            'imageType': 'id',
          }),
        );

        if (response.statusCode == 200) {
          final result = jsonDecode(response.body);
          if (result['success'] != true || result['valid'] != true) {
            if (mounted) {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("사진 등록 실패"),
                  content: const Text('증명사진(정면 얼굴 사진)이 아닙니다.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("확인"),
                    ),
                  ],
                ),
              );
            }
            return;
          }
        }
        setState(() {
          _imagePath = picked.path;
          _photoType = 'id';
        });
        widget.onPhotoSelected?.call(picked.path, 'id');
      } else {
        // 선택 사진인 경우 전신샷/측면 사진 자동 체크
        final photoType = await _checkPhotoType(imageBytes);
        setState(() {
          _imagePath = picked.path;
          _photoType = photoType ?? 'side';
        });
        widget.onPhotoSelected?.call(picked.path, _photoType!);
      }
    } catch (e) {
      debugPrint('[ERROR] 이미지 선택 실패: $e');
    }
  }

  void _removeImage() {
    setState(() {
      _imagePath = null;
      _photoType = null;
    });
    widget.onPhotoSelected?.call('', '');
  }

  // 아이콘 위젯 빌드 (SVG 또는 PNG 자동 감지)
  Widget _buildIconWidget(String iconPath, {bool fillCard = false}) {
    final isSvg = iconPath.toLowerCase().endsWith('.svg');
    final iconWidth = fillCard ? double.infinity : (widget.isSmall ? 30.w : 50.w);
    final iconHeight = fillCard ? double.infinity : (widget.isSmall ? 30.h : 50.h);

    Widget imageWidget;
    if (isSvg) {
      imageWidget = SvgPicture.asset(
        iconPath,
        width: iconWidth,
        height: iconHeight,
        fit: fillCard ? BoxFit.cover : BoxFit.contain,
        allowDrawingOutsideViewBox: true,
        placeholderBuilder: (_) => Container(
          width: iconWidth,
          height: iconHeight,
          color: Colors.transparent,
        ),
      );
    } else {
      // PNG, JPG 등 일반 이미지
      imageWidget = Image.asset(
        iconPath,
        width: iconWidth,
        height: iconHeight,
        fit: fillCard ? BoxFit.cover : BoxFit.contain,
      );
    }

    // fillCard인 경우 모서리 둥글게 처리
    if (fillCard) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = widget.isSmall ? 120.h : 280.h; // 크기 키움
    final cardWidth = widget.isSmall ? 80.w : double.infinity;

    return GestureDetector(
      onTap: widget.onTap ?? _pickImage,
      child: Container(
        width: cardWidth,
        height: cardHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 0),
              spreadRadius: 0,
            ),
          ],
        ),
        child: _imagePath != null && _imagePath!.isNotEmpty
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Image.file(
                      File(_imagePath!),
                      width: cardWidth,
                      height: cardHeight,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8.h,
                    right: 8.w,
                    child: GestureDetector(
                      onTap: _removeImage,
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
                  // 필수/선택 배지 (최하단 중앙)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: widget.isRequired 
                            ? Colors.red.withOpacity(0.8) 
                            : Colors.blue.withOpacity(0.8),
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(12.r),
                          bottomRight: Radius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        widget.isRequired ? '필수' : '선택',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  // 아이콘 이미지 (1번 프레임의 경우 전체 크기로)
                  if (widget.iconPath != null)
                    _buildIconWidget(
                      widget.iconPath!,
                      fillCard: widget.iconPath!.contains('id_pic_user'),
                    )
                  else
                    Center(
                      child: SvgPicture.asset(
                        'assets/icon_img/input/camera.svg',
                        width: widget.isSmall ? 30.w : 50.w,
                        height: widget.isSmall ? 30.h : 50.h,
                      ),
                    ),
                  // 필수/선택 배지 (최하단 중앙)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: widget.isRequired 
                            ? Colors.red.withOpacity(0.8) 
                            : Colors.blue.withOpacity(0.8),
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(12.r),
                          bottomRight: Radius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        widget.isRequired ? '필수' : '선택',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

