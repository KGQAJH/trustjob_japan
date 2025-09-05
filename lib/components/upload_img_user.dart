import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

const String googleVisionApiKey =
    'AIzaSyCVzwA0bySXISbv619olYUd78IdPaJptbw'; // 🔑 API 키 입력

class UploadImg extends StatefulWidget {
  final String main; // 예: 증명사진
  final String sub; // 예: 정면 사진만 등록
  final int numbers; // 최대 등록 수
  final Function(List<String>)? onImagesSelected;
  final String imageType; // 'id', 'full', 'face'

  const UploadImg({
    Key? key,
    required this.main,
    required this.sub,
    required this.numbers,
    required this.imageType,
    this.onImagesSelected,
  }) : super(key: key);

  @override
  State<UploadImg> createState() => _UploadImgState();
}

class _UploadImgState extends State<UploadImg> {
  final List<XFile> _imageFiles = [];

  Future<bool> validateImageByType(Uint8List imageBytes, String type) async {
    final base64Image = base64Encode(imageBytes);
    final url = Uri.parse(
        'https://vision.googleapis.com/v1/images:annotate?key=$googleVisionApiKey');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "requests": [
            {
              "image": {"content": base64Image},
              "features": [
                {"type": "FACE_DETECTION"},
                {"type": "LABEL_DETECTION"},
                {"type": "OBJECT_LOCALIZATION"},
              ]
            }
          ]
        }),
      );

      debugPrint('[DEBUG] Vision API 응답 상태: ${response.statusCode}');
      debugPrint('[DEBUG] Vision API 원시 응답: ${response.body}');

      if (response.statusCode != 200) {
        return false;
      }

      final Map<String, dynamic> result = jsonDecode(response.body);

      final responses = result['responses'];
      if (responses == null || responses.isEmpty) {
        debugPrint('[ERROR] Vision API responses가 null 또는 비어 있음');
        return false;
      }

      final labelAnnotations = responses[0]?['labelAnnotations'];
      if (labelAnnotations == null) {
        debugPrint('[ERROR] labelAnnotations가 null임');
        return false;
      }

      final labels = labelAnnotations
          .map((e) => e['description'].toString().toLowerCase())
          .toList();

      debugPrint('[DEBUG] Vision API 라벨: $labels');

      switch (type) {
        case 'id':
          // 증명사진: 얼굴이 정면으로 명확히 보이는 프로필, 여권사진 스타일
          return labels.any((label) =>
              label.contains('portrait') ||
              label.contains('face') ||
              label.contains('headshot') ||
              label.contains('photo') ||
              label.contains('person'));

        case 'full':
          return labels.any((label) =>
              label.contains('person') ||
              label.contains('standing') ||
              label.contains('dress') ||
              label.contains('fashion') ||
              label.contains('clothing') ||
              label.contains('formal wear') ||
              label.contains('suit') ||
              label.contains('body') ||
              label.contains('waist') ||
              label.contains('garment') ||
              label.contains('fashion model') ||
              label.contains('apparel') ||
              label.contains('one-piece'));

        case 'face':
          // 🟡 얼굴사진: 완화 (얼굴 요소 키워드, 셀카 등)
          return labels.any((label) =>
              label.contains('portrait') ||
              label.contains('face') ||
              label.contains('selfie') ||
              label.contains('skin') ||
              label.contains('chin') ||
              label.contains('eyebrow') ||
              label.contains('lip') ||
              label.contains('facial') ||
              label.contains('expression') ||
              label.contains('photo') ||
              label.contains('person') ||
              label.contains('headshot') ||
              label.contains('head'));

        default:
          return false;
      }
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

  Widget _buildImagePreview(XFile file) {
    return Stack(
      children: [
        Container(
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.main, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(widget.sub,
            style: const TextStyle(fontSize: 12, color: Colors.black)),
        const SizedBox(height: 8),
        Row(
          children: [
            ..._imageFiles.map(_buildImagePreview),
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
