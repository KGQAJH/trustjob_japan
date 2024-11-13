import 'package:flutter/foundation.dart'; // kIsWeb을 사용하기 위한 import
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class InputData extends StatefulWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  State<InputData> createState() => _InputDataState();
}

class _InputDataState extends State<InputData> {
  final List<dynamic> _selectedImages =
      []; // File과 URL을 모두 지원하기 위해 dynamic 타입으로 설정
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  String? _mapUrl;

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('최대 6개의 이미지만 등록할 수 있습니다.'),
        ),
      );
      return;
    }

    final pickedFiles =
        await _picker.pickMultiImage(); // 여러 이미지 선택을 위한 pickMultiImage 사용
    setState(() {
      for (var pickedFile in pickedFiles) {
        if (_selectedImages.length < 6) {
          _selectedImages.add(kIsWeb ? pickedFile.path : File(pickedFile.path));
        }
      }
    });
  }

  Future<void> _searchLocation() async {
    final location = _locationController.text;
    if (location.isEmpty) return;

    const apiKey = 'YOUR_DAUM_MAP_API_KEY';
    setState(() {
      _mapUrl = 'https://map.kakao.com/?q=$location&apikey=$apiKey';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        color: const Color(0xFFF5F5F5),
        padding: const EdgeInsets.only(top: 28),
        child: Column(
          children: [
            Container(
              width: 300,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 11),
                    child: Text(
                      '업체 이미지 등록',
                      style: TextStyle(
                        color: Color(0xFF9E9E9E),
                        fontSize: 15,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _pickImages, // 여러 이미지 선택 함수로 변경
                    child: Container(
                      color: const Color(0xFF7851A9),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 27, vertical: 9),
                      child: const Text(
                        '추가',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // 이미지 미리보기 영역
            Container(
              width: 300,
              height: 220, // 높이를 증가시켜 두 줄로 표시
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: GridView.builder(
                itemCount: _selectedImages.isEmpty ? 1 : _selectedImages.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, // 한 줄에 3개의 이미지가 보이도록 설정
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                ),
                itemBuilder: (context, index) {
                  if (_selectedImages.isEmpty) {
                    return _buildImagePlaceholder();
                  } else {
                    return _buildImageThumbnail(_selectedImages[index]);
                  }
                },
                physics:
                    const NeverScrollableScrollPhysics(), // 스크롤을 비활성화하여 고정된 그리드 사용
              ),
            ),
            const SizedBox(height: 20),
            _buildTextInputField('업체명', _companyNameController),
            _buildLocationInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: 100,
      height: 100,
      color: const Color(0xFFF5F5F5),
      child: const Center(
        child: Text(
          '이미지',
          style: TextStyle(
            color: Color(0xFF9E9E9E),
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildImageThumbnail(dynamic image) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        image: DecorationImage(
          image: kIsWeb
              ? NetworkImage(image) // 웹에서 URL을 사용하여 이미지 표시
              : FileImage(image) as ImageProvider, // 모바일에서는 File 사용
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildTextInputField(String label, TextEditingController controller) {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildLocationInput() {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC2C2C2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: '위치',
                labelStyle: TextStyle(color: Color(0xFF9E9E9E), fontSize: 15),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
          TextButton(
            onPressed: _searchLocation,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFF7851A9),
            ),
            child: const Text('찾기'),
          ),
        ],
      ),
    );
  }
}
