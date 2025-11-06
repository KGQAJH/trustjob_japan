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
  final List<String>? initialPaths;

  const UploadImg({
    Key? key,
    required this.main,
    required this.sub,
    required this.numbers,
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

  // 📌 이미지 교체 메서드 추가
  Future<void> _replaceImage(int index) async {
    debugPrint("[DEBUG] 이미지 교체 시작 (index: $index)");

    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      debugPrint("[DEBUG] 갤러리에서 이미지 선택 완료: ${picked?.path}");

      if (!mounted || picked == null) return;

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
