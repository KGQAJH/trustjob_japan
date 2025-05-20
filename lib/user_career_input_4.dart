import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'components/add_frame.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_3.dart';
import 'popup/popup_complete.dart';
import 'package:image_picker/image_picker.dart';

class UserCareerUploadFile extends StatefulWidget {
  const UserCareerUploadFile({Key? key}) : super(key: key);

  @override
  UserCareerUploadFileState createState() => UserCareerUploadFileState();
}

class UserCareerUploadFileState extends State<UserCareerUploadFile> {
  // 각 섹션별 파일 리스트
  List<Map<String, dynamic>> taxFiles = [];
  List<Map<String, dynamic>> employmentFiles = [];
  List<Map<String, dynamic>> portfolioFiles = [];

  void setData(List<dynamic> userFiles) {
    setState(() {
      taxFiles.clear();
      employmentFiles.clear();
      portfolioFiles.clear();

      for (var file in userFiles) {
        final type = (file['file_type'] ?? "").toString().trim().toLowerCase();

        // 📌 파일 이름 처리 → original_name 이 없으면 stored_name 사용
        final fileName = (file['original_name'] ?? "").toString().trim().isEmpty
            ? (file['stored_name'] ?? "이름없음").toString()
            : file['original_name'];

        final fileData = {
          'path': file['original_s3_url'],
          'name': fileName,
        };

        if (type == 'tax')
          taxFiles.add(fileData);
        else if (type == 'employment')
          employmentFiles.add(fileData);
        else if (type == 'portfolio') portfolioFiles.add(fileData);
      }
    });
  }

  Future<void> _pickImage(
      List<Map<String, dynamic>> targetList, String requiredDocType) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedImage = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedImage != null) {
      final filePath = pickedImage.path;
      final fileName = filePath.split('/').last;

      // '졸업증명서' 혹은 '자격증' 키워드를 서버에 전달
      final docType = requiredDocType == "졸업증명서"
          ? "졸업증명서"
          : requiredDocType == "자격증"
              ? "자격증"
              : "";

      bool isValid = await _analyzeDocumentType(filePath, docType);

      if (isValid) {
        setState(() {
          targetList.add({
            'path': filePath,
            'name': fileName,
          });
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("[$docType] 문서가 확인되었습니다.")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("선택한 파일은 '$docType' 문서가 아닙니다.")),
        );
      }
    }
  }

  Future<void> _pickFile(
      List<Map<String, dynamic>> targetList, String requiredDocType) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: [
        'pdf',
        'doc',
        'docx',
        'ppt',
        'pptx',
        'hwp',
        'jpg',
        'png'
      ],
    );

    if (result != null) {
      final filePath = result.files.single.path!;
      final fileName = result.files.single.name;

      setState(() {
        targetList.add({
          'path': filePath,
          'name': fileName,
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("파일이 추가되었습니다.")),
      );
    }
  }

  Future<bool> _analyzeDocumentType(
      String filePath, String requiredDocType) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('http://43.203.226.194:3000/checkDocumentType'),
    );

    request.fields['requiredDocType'] = requiredDocType;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final result = jsonDecode(responseBody);
      return result['isValid'] as bool;
    } else {
      print("서버 오류: ${response.reasonPhrase}");
      return false;
    }
  }

  // 파일 업로드 및 DB 저장
  Future<void> _uploadFilesToServer() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    List<Map<String, dynamic>> allFiles = [
      ...taxFiles.map((file) => {'type': 'tax', ...file}),
      ...employmentFiles.map((file) => {'type': 'employment', ...file}),
      ...portfolioFiles.map((file) => {'type': 'portfolio', ...file}),
    ];

    try {
      for (var file in allFiles) {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse(
              'http://43.203.226.194:3000/user_career_input4/uploadFiles'), // 기존 URL 유지
        );

        request.fields['userId'] = userId;
        request.fields['fileType'] = file['type'];
        request.files.add(await http.MultipartFile.fromPath(
          'file',
          file['path'],
        ));

        var response = await request.send();
        final responseBody = await response.stream.bytesToString();

        if (response.statusCode == 200) {
          final result = jsonDecode(responseBody);
          print("${file['name']} 업로드 성공: S3 URL - ${result['s3Url']}");
        } else {
          print("${file['name']} 업로드 실패: ${response.reasonPhrase}");
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("파일이 성공적으로 업로드되었습니다.")),
      );
    } catch (e) {
      print("파일 업로드 중 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("파일 업로드에 실패했습니다.")),
      );
    }
  }

// 서버에서 `career_score` 가져오는 메서드
  Future<String> fetchUserGradeFromDB(String userId) async {
    try {
      final response = await http.get(
        Uri.parse(
            "http://43.203.226.194:3000/getUserGrade?userId=$userId&type=user"),
      );

      print("API 응답 상태 코드: ${response.statusCode}");
      print("API 응답 데이터: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        int score = data['career_score'];

        if (score == null) score = 0; // 🚀 `null`을 방지하여 기본값 설정

        if (score == 0) return "Lv.0";
        if (score == 1) return "Lv.30";
        if (score == 2) return "Lv.50";
        if (score == 3) return "Lv.70";
        return "Lv.90"; // 📌 `career_score 3` + `portfolio_score 1`인 경우 최종 등급 추가
      } else {
        return "등급 불러오기 실패";
      }
    } catch (e) {
      print("등급 가져오기 오류: $e");
      return "오류 발생";
    }
  }

  // 외부 호출용 메서드 추가
  Future<void> uploadFilesToServer() async {
    await _uploadFilesToServer();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F3F3),
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // 🔹 shrink-wrap!
        children: [
          // (선택) 헤더
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '유저 기본 정보',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),

          const SizedBox(height: 30),

          // 1) 졸업증명서
          _buildFileSection(
            title: '졸업증명서',
            addFrameText: '+ 파일/이미지 추가하기',
            fileList: taxFiles,
          ),

          // 2) 자격증
          _buildFileSection(
            title: '자격증',
            addFrameText: '+ 파일/이미지 추가하기',
            fileList: employmentFiles,
          ),

          const SizedBox(height: 20),

          // 3) 포트폴리오
          _buildFileSection(
            title: '포트폴리오',
            addFrameText: '+ 파일/이미지 추가하기',
            fileList: portfolioFiles,
          ),

          const SizedBox(height: 100), // 하단 여유
        ],
      ),
    );
  }

  Widget _buildFileSection({
    required String title,
    required String addFrameText,
    required List<Map<String, dynamic>> fileList,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 10),
        Column(
          children: fileList.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: const Color(0xFFBDBDBD),
                    width: 0.5,
                  ),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.insert_drive_file,
                        size: 50, color: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        file['name'],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          fileList.removeAt(index);
                        });
                      },
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: Color(0xFF960000),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.remove,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 15),
        AddFrame(
          text: addFrameText,
          limit: 3,
          currentCount: fileList.length,
          onAddFrame: () {
            if (title == "포트폴리오") {
              _pickFile(fileList, title); // 파일 선택
            } else {
              _pickImage(fileList, title); // 이미지 선택 및 OCR 분석
            }
          },
        ),
      ],
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
