import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';



class UploadImg extends StatefulWidget {
  final String main; // 메인 텍스트
  final String sub; // 서브 텍스트
  final int numbers; // 업로드 가능한 이미지 최대 개수

  const UploadImg({
    Key? key,
    required this.main,
    required this.sub,
    required this.numbers, // 최대 업로드 개수
  }) : super(key: key);

  @override
  State<UploadImg> createState() => _UploadImgState();
}

class _UploadImgState extends State<UploadImg> {
  final List<XFile> _imageFiles = []; // 업로드된 이미지 파일 목록

  // 이미지 선택 함수
  void _pickImages() async {
    final ImagePicker picker = ImagePicker();
    List<XFile>? pickedFiles;

    if (widget.numbers > 1) {
      pickedFiles = await picker.pickMultiImage(); // 여러 이미지 선택
    } else {
      final XFile? pickedFile =
          await picker.pickImage(source: ImageSource.gallery); // 단일 이미지 선택
      pickedFiles = pickedFile != null ? [pickedFile] : null;
    }

    if (pickedFiles != null) {
      setState(() {
        if (widget.numbers == 1) {
          _imageFiles.clear(); // 단일 업로드의 경우 이전 이미지 초기화
        }
        // 최대 개수를 초과하지 않도록 제한
        final int availableSlots = widget.numbers - _imageFiles.length;
      _imageFiles.addAll(pickedFiles!.take(availableSlots)); // Null 안전하게 사용
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 상단 업로드 버튼 영역
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40), // 외부 마진
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // 내부 패딩
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFF3F3F3), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.main,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF9E9E9E),
                  fontFamily: 'NotoSans',
                  fontWeight: FontWeight.w400,
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (_imageFiles.length < widget.numbers) {
                    _pickImages();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("최대 ${widget.numbers}개의 이미지만 업로드할 수 있습니다."),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7851A9),
                  ),
                  child: Text(
                    widget.sub,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white,
                      fontFamily: 'NotoSans',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // 이미지 미리보기 영역
        if (_imageFiles.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40), // 외부 마진
            padding: const EdgeInsets.all(10), // 내부 패딩
            decoration: BoxDecoration(
              color: Colors.white, // 흰색 배경
              border: Border.all(color: const Color(0xFFF3F3F3)),
              borderRadius: BorderRadius.circular(0),
            ),
            child: _imageFiles.length == 1
                ? Center(
                    child: SizedBox(
                      width: 100,
                      height: 100,
                      child: _buildImagePreview(_imageFiles[0]),
                    ),
                  )
                : SizedBox(
                    height: 100, // 이미지 높이
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal, // 가로 스크롤
                      itemCount: _imageFiles.length,
                      itemBuilder: (context, index) {
                        return Container(
                          margin: const EdgeInsets.only(right: 10), // 이미지 간 간격
                          child: _buildImagePreview(_imageFiles[index]),
                        );
                      },
                    ),
                  ),
          ),
      ],
    );
  }

  Widget _buildImagePreview(XFile file) {
    return Stack(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white, // 프레임 내부 흰색 배경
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
        Positioned(
          top: 5,
          right: 5,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _imageFiles.remove(file); // 이미지 제거
              });
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.7),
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
}
