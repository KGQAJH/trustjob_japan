import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class InputData extends StatefulWidget {
  const InputData({super.key});

  @override
  _InputDataState createState() => _InputDataState();
}

class _InputDataState extends State<InputData> {
  String? _fileName1;
  String? _fileName2;
  String? _fileName3;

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
          _buildFileUploadButton(context, '파일/이미지 추가하기', 1),
          if (_fileName1 != null) Text('선택된 파일: $_fileName1'),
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
          _buildFileUploadButton(context, '파일/이미지 추가하기', 2),
          if (_fileName2 != null) Text('선택된 파일: $_fileName2'),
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
          _buildFileUploadButton(context, '파일/이미지 추가하기', 3),
          if (_fileName3 != null) Text('선택된 파일: $_fileName3'),
          const SizedBox(height: 177),
        ],
      ),
    );
  }

  Widget _buildFileUploadButton(
      BuildContext context, String buttonText, int fileIndex) {
    return GestureDetector(
      onTap: () async {
        FilePickerResult? result = await FilePicker.platform.pickFiles();
        if (result != null) {
          PlatformFile file = result.files.first;
          setState(() {
            if (fileIndex == 1) {
              _fileName1 = file.name;
            } else if (fileIndex == 2) {
              _fileName2 = file.name;
            } else if (fileIndex == 3) {
              _fileName3 = file.name;
            }
          });
          print('파일 이름: ${file.name}');
          print('파일 경로: ${file.path}');
        } else {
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
        child: Text(
          '+ $buttonText',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.normal,
            color: Color(0xFFC2C2C2),
          ),
        ),
      ),
    );
  }
}
