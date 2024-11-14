import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:webview_flutter/webview_flutter.dart';

class InputData extends StatefulWidget {
  const InputData({super.key});

  @override
  State<InputData> createState() => _InputDataState();
}

class _InputDataState extends State<InputData> {
  final List<dynamic> _selectedImages = []; // 이미지 선택 저장 리스트
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  WebViewController? _controller; // WebViewController를 위한 변수
  String? _mapUrl;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('최대 6개의 이미지만 등록할 수 있습니다.'),
        ),
      );
      return;
    }

    final pickedFiles = await _picker.pickMultiImage();
    setState(() {
      for (var pickedFile in pickedFiles) {
        if (_selectedImages.length < 6) {
          _selectedImages.add(File(pickedFile.path));
        }
      }
    });
  }

  Future<void> _searchLocation() async {
    final location = _locationController.text;
    if (location.isEmpty) return;

    const apiKey = 'ed69126b87625ccd6f432cbc1635c95f';
    _mapUrl = 'https://map.kakao.com/?q=$location&apikey=$apiKey';

    setState(() {
      _controller?.loadRequest(Uri.parse(_mapUrl!)); // WebView URL 업데이트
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
                    onTap: _pickImages,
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
              height: 205,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: GridView.builder(
                itemCount: _selectedImages.isEmpty ? 1 : _selectedImages.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                ),
                shrinkWrap: true,
                padding: const EdgeInsets.all(8.0),
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return _selectedImages.isEmpty
                      ? _buildImagePlaceholder()
                      : _buildImageThumbnail(_selectedImages[index]);
                },
              ),
            ),
            const SizedBox(height: 20),
            _buildTextInputField('업체명', _companyNameController),
            _buildLocationInput(),
            if (_mapUrl != null)
              Container(
                width: 300,
                height: 300,
                margin: const EdgeInsets.only(top: 10),
                child: WebViewWidget(
                  controller: WebViewController()
                    ..loadRequest(Uri.parse(_mapUrl!))
                    ..setJavaScriptMode(JavaScriptMode.unrestricted),
                ),
              ),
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
          image: FileImage(image),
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
