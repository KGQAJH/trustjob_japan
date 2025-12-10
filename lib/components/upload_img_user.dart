import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

// ⚠️ Google Vision API 키를 제거하고 백엔드로 이동했습니다.
// 백엔드 API 엔드포인트
final String backendApiUrl = '${AppConfig.apiBaseUrl}/vision_api/validate';

class UploadImg extends StatefulWidget {
  final String main; // 예: 증명사진
  final String sub; // 예: 정면 사진만 등록
  final int numbers; // 최대 등록 수
  final Function(List<String>)? onImagesSelected;
  final String imageType; // 'id', 'full', 'face'
  final List<String>? initialPaths;

  const UploadImg({
    Key? key,
    required this.main,
    required this.sub,
    required this.numbers,
    required this.imageType,
    this.onImagesSelected,
    this.initialPaths,
  }) : super(key: key);

  @override
  State<UploadImg> createState() => _UploadImgState();
}

class _UploadImgState extends State<UploadImg> {
  final List<XFile> _imageFiles = [];

  @override
  void initState() {
    super.initState();
    _updateFromInitialPaths();
  }

  @override
  void didUpdateWidget(UploadImg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPaths != oldWidget.initialPaths) {
      _updateFromInitialPaths();
    }
  }

  void _updateFromInitialPaths() {
    if (widget.initialPaths != null && widget.initialPaths!.isNotEmpty) {
      setState(() {
        _imageFiles.clear();
        for (final path in widget.initialPaths!) {
          _imageFiles.add(XFile(path));
        }
      });
    }
  }

  Future<bool> validateImageByType(Uint8List imageBytes, String type) async {
    final base64Image = base64Encode(imageBytes);

    try {
      // 백엔드 API 호출
      final response = await http.post(
        Uri.parse(backendApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'imageBase64': base64Image,
          'imageType': type,
        }),
      );

      debugPrint('[DEBUG] Vision API 응답 상태: ${response.statusCode}');
      debugPrint('[DEBUG] Vision API 원시 응답: ${response.body}');

      if (response.statusCode != 200) {
        debugPrint('[ERROR] 백엔드 API 오류: ${response.statusCode}');
        return false;
      }

      final Map<String, dynamic> result = jsonDecode(response.body);

      // 백엔드 응답 확인
      if (result['success'] != true) {
        debugPrint('[ERROR] 백엔드 API 실패: ${result['message']}');
        return false;
      }

      final bool isValid = result['valid'] ?? false;
      final List<dynamic>? labels = result['labels'];

      debugPrint('[DEBUG] Vision API 검증 결과: $isValid');
      debugPrint('[DEBUG] Vision API 라벨: $labels');

      return isValid;

    } catch (e, stack) {
      debugPrint('[ERROR] Vision API 처리 중 예외: $e');
      debugPrint('[STACKTRACE] $stack');
      return false;
    }
  }

  Future<void> _pickAndValidateImage() async {
    debugPrint("[DEBUG] 이미지 선택 시작");

    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);

      debugPrint("[DEBUG] 갤러리에서 이미지 선택 완료: ${picked?.path}");

      if (!mounted || picked == null) return;

      final imageBytes = await picked.readAsBytes();
      debugPrint("[DEBUG] 이미지 바이트 로딩 완료");

      final isValid = await validateImageByType(imageBytes, widget.imageType);
      debugPrint("[DEBUG] Vision API 분석 결과: $isValid");

      if (!isValid) {
        _showInvalidDialog(widget.imageType);
        return;
      }

      setState(() {
        _imageFiles.add(picked);
        widget.onImagesSelected?.call(_imageFiles.map((e) => e.path).toList());
      });

      debugPrint("[DEBUG] 이미지 등록 완료");
    } catch (e, stack) {
      debugPrint("[ERROR] 이미지 선택 중 예외 발생: $e");
      debugPrint("[STACKTRACE] $stack");
    }
  }

  // 📌 이미지 교체 메서드 추가
  Future<void> _replaceImage(int index) async {
    debugPrint("[DEBUG] 이미지 교체 시작 (index: $index)");

    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      debugPrint("[DEBUG] 갤러리에서 이미지 선택 완료: ${picked?.path}");

      if (!mounted || picked == null) return;

      final imageBytes = await picked.readAsBytes();
      debugPrint("[DEBUG] 이미지 바이트 로딩 완료");

      final isValid = await validateImageByType(imageBytes, widget.imageType);
      debugPrint("[DEBUG] Vision API 분석 결과: $isValid");

      if (!isValid) {
        _showInvalidDialog(widget.imageType);
        return;
      }

      setState(() {
        _imageFiles[index] = picked;
        widget.onImagesSelected?.call(_imageFiles.map((e) => e.path).toList());
      });

      debugPrint("[DEBUG] 이미지 교체 완료");
    } catch (e, stack) {
      debugPrint("[ERROR] 이미지 교체 중 예외 발생: $e");
      debugPrint("[STACKTRACE] $stack");
    }
  }

  // 📌 이미지 삭제 메서드 추가
  void _removeImage(int index) {
    setState(() {
      _imageFiles.removeAt(index);
      widget.onImagesSelected?.call(_imageFiles.map((e) => e.path).toList());
    });
    debugPrint("[DEBUG] 이미지 삭제 완료 (index: $index)");
  }

  void _showInvalidDialog(String type) {
    String message;

    switch (type) {
      case 'id':
        message = '증명사진(정면 얼굴 사진)이 아닙니다.';
        break;
      case 'full':
        message = '전신 사진이 아닙니다.';
        break;
      case 'face':
        message = '얼굴 중심 사진이 아닙니다.';
        break;
      default:
        message = '유효하지 않은 사진입니다.';
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("사진 등록 실패"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("확인"),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(XFile file, int index) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => _replaceImage(index),
          child: Container(
            width: 100,
            height: 100,
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFF3F3F3)),
              borderRadius: BorderRadius.circular(5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.file(
                File(file.path),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            onTap: () => _removeImage(index),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center, // ✅ 가운데 정렬로 변경
      children: [
        Text(widget.main, style: const TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center), // ✅ textAlign 추가
        const SizedBox(height: 4),
        Text(widget.sub,
            style: const TextStyle(fontSize: 12, color: Colors.black),
            textAlign: TextAlign.center), // ✅ textAlign 추가
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center, // ✅ 가운데 정렬 추가
          children: [
            ..._imageFiles.asMap().entries.map((entry) => _buildImagePreview(entry.value, entry.key)),
            if (_imageFiles.length < widget.numbers)
              GestureDetector(
                onTap: _pickAndValidateImage,
                child: Container(
                  width: 100,
                  height: 100,
                  margin: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Icon(Icons.add_a_photo),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
