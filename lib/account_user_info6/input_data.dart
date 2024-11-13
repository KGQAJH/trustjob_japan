import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class InputData extends StatelessWidget {
  const InputData({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F5F5),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(30, 44, 30, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '원친징수',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          _buildFileUploadButton(context),
          const SizedBox(height: 36),
          const Text(
            '재직증명서',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          _buildFileUploadButton(context),
          const SizedBox(height: 36),
          const Text(
            '포토폴리오',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          _buildFileUploadButton(context),
          const SizedBox(height: 177),
        ],
      ),
    );
  }

  Widget _buildFileUploadButton(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        FilePickerResult? result = await FilePicker.platform.pickFiles();
        if (result != null) {
          PlatformFile file = result.files.first;
          // 파일 정보 처리 로직 추가
          print('파일 이름: ${file.name}');
          print('파일 경로: ${file.path}');
        } else {
          // 사용자가 파일 선택을 취소한 경우
          print('파일 선택 취소됨');
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 70),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFC2C2C2)),
        ),
        child: const Text(
          '+ 파일/이미지 추가하기',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.normal,
            color: Color(0xFFC2C2C2),
          ),
        ),
      ),
    );
  }
}
