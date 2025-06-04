import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// StatefulWidget ----------------------
class UploadImg extends StatefulWidget {
  final String main;
  final String sub;
  final int numbers;
  final Function(List<String>)? onImagesSelected;

  const UploadImg({
    Key? key,
    required this.main,
    required this.sub,
    required this.numbers,
    this.onImagesSelected,
  }) : super(key: key);

  @override
  State<UploadImg> createState() => _UploadImgState();
}

class _UploadImgState extends State<UploadImg> {
  final List<XFile> _imageFiles = [];

  /* ──────────────────────────────────────────────
     Vision API 관련 validateImageByType, _showInvalidDialog
     모두 삭제
  ───────────────────────────────────────────────*/

  // 📌 새롭게 단순화된 이미지 선택 메서드
  Future<void> _pickImage() async {
    debugPrint("[DEBUG] 이미지 선택 시작");

    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      debugPrint("[DEBUG] 갤러리에서 이미지 선택 완료: ${picked?.path}");

      if (!mounted || picked == null) return;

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
                onTap: _pickImage,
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
