import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // MediaType을 위해 추가
import 'dart:convert';
import '../../components/add_frame.dart';
import '../../components/input_bottom_navigation.dart';
import '5_select_personality.dart';
import '../../components/popup/popup_complete.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserCareerUploadFileJob extends StatefulWidget {
  final void Function(Map<String, dynamic>) onUploadSuccess;
  const UserCareerUploadFileJob({
    Key? key,
    required this.onUploadSuccess,
  }) : super(key: key);

  @override
  UserCareerUploadFileJobState createState() => UserCareerUploadFileJobState();
}

class UserCareerUploadFileJobState extends State<UserCareerUploadFileJob> {
  // 각 섹션별 파일 리스트
  List<Map<String, dynamic>> certificateFiles = [];
  List<Map<String, dynamic>> portfolioFiles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input4/files?userId=$userId'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setData(data['files']);
        }
      }
    } catch (e) {
      print("[ERROR] 파일 목록 로드 실패: $e");
    }

    setState(() {
      isLoading = false;
    });
  }

  void setData(List<dynamic> userFiles) {
    setState(() {
      certificateFiles.clear();
      portfolioFiles.clear();

      for (var file in userFiles) {
        final type = (file['file_type'] ?? "").toString().trim().toLowerCase();

        // 📌 파일 이름 처리 → original_name 이 없으면 stored_name 사용
        final fileName = (file['original_name'] ?? "").toString().trim().isEmpty
            ? (file['stored_name'] ?? "이름없음").toString()
            : file['original_name'];

        final fileData = {
          'id': file['id'], // 서버 파일 ID 추가
          'path': file['original_s3_url'],
          'name': fileName,
        };

        if (type == 'certificate') {
          certificateFiles.add(fileData);
        } else if (type == 'portfolio') {
          portfolioFiles.add(fileData);
        }
      }
    });
  }

  Future<void> _deleteFile(Map<String, dynamic> file, List<Map<String, dynamic>> targetList, int index) async {
    final fileId = file['id'];

    // 서버에 저장된 파일인 경우 (id가 있음)
    if (fileId != null) {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');

      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("로그인이 필요합니다.")),
        );
        return;
      }

      try {
        final response = await http.delete(
          Uri.parse('${AppConfig.apiBaseUrl}/user_career_input4/files/$fileId?userId=$userId'),
        );

        if (response.statusCode == 200) {
          setState(() {
            targetList.removeAt(index);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("파일이 삭제되었습니다.")),
          );
          // 삭제 후 파일 목록 새로고침
          await _loadFiles();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("파일 삭제에 실패했습니다.")),
          );
        }
      } catch (e) {
        print("[ERROR] 파일 삭제 중 에러: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("파일 삭제 중 오류가 발생했습니다.")),
        );
      }
    } else {
      // 아직 서버에 업로드되지 않은 파일 (로컬에서만 제거)
      setState(() {
        targetList.removeAt(index);
      });
    }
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
    try {
      print("[INFO] OCR 검증 시작: $requiredDocType - $filePath");

      // ✅ 파일 존재 확인
      final file = File(filePath);
      if (!await file.exists()) {
        print("[ERROR] 파일이 존재하지 않습니다: $filePath");
        return false;
      }

      // ✅ 파일을 메모리에 로드 (fromPath 대신 fromBytes 사용)
      final fileBytes = await file.readAsBytes();
      final fileName = filePath.split('/').last;

      print("[INFO] 파일 크기: ${fileBytes.length} bytes");

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.apiBaseUrl}/checkDocumentType'),
      );

      request.fields['requiredDocType'] = requiredDocType;

      // ✅ fromPath 대신 fromBytes 사용 (더 안정적)
      // ✅ contentType 명시 - 서버가 파일 타입을 올바르게 인식하도록
      final mimeType = fileName.toLowerCase().endsWith('.pdf')
          ? 'application/pdf'
          : fileName.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg';

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
        contentType: MediaType.parse(mimeType),
      ));

      print("[INFO] OCR API 요청 전송 중...");

      // ✅ OCR은 시간이 오래 걸리므로 60초 타임아웃
      final response = await request.send().timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw TimeoutException('OCR 검증 타임아웃 (60초 초과)');
        },
      );

      final responseBody = await response.stream.bytesToString();
      print("[INFO] OCR 응답 상태: ${response.statusCode}");
      print("[INFO] OCR 응답 내용: $responseBody");

      if (response.statusCode == 200) {
        final result = jsonDecode(responseBody);
        final isValid = result['isValid'] as bool;
        print("[INFO] OCR 검증 결과: $isValid");

        // 디버깅: 추출된 텍스트 확인
        if (result.containsKey('extractedText')) {
          print("[DEBUG] 추출된 텍스트: ${result['extractedText']}");
        }

        return isValid;
      } else {
        print("[ERROR] OCR 서버 오류 (${response.statusCode}): $responseBody");
        return false;
      }
    } catch (e) {
      print("[ERROR] OCR 검증 중 에러 발생: $e");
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
      ...certificateFiles.map((file) => {'type': 'certificate', ...file}),
      ...portfolioFiles.map((file) => {'type': 'portfolio', ...file}),
    ];

    // ✅ 이미 서버에 업로드된 파일(id가 있는 파일)은 제외하고 새 파일만 업로드
    allFiles = allFiles.where((file) => file['id'] == null).toList();

    if (allFiles.isEmpty) {
      print("[INFO] 업로드할 새 파일이 없습니다. (이미 업로드된 파일만 있음)");
      return;
    }

    int successCount = 0;
    int failCount = 0;

    try {
      for (var file in allFiles) {
        try {
          // ✅ 파일 존재 여부 확인
          final filePath = file['path'] as String?;
          if (filePath == null || filePath.isEmpty) {
            print("[ERROR] 파일 경로가 없습니다: ${file['name']}");
            failCount++;
            continue;
          }

          final fileObject = File(filePath);
          if (!await fileObject.exists()) {
            print("[ERROR] 파일이 존재하지 않습니다: $filePath");
            failCount++;
            continue;
          }

          // ✅ 파일 크기 확인 (10MB 제한)
          final fileSize = await fileObject.length();
          if (fileSize > 10 * 1024 * 1024) {
            print("[ERROR] 파일 크기가 10MB를 초과합니다: ${file['name']} ($fileSize bytes)");
            failCount++;
            continue;
          }

          print("[INFO] 업로드 시작: ${file['name']} ($fileSize bytes)");

          var request = http.MultipartRequest(
            'POST',
            Uri.parse('${AppConfig.apiBaseUrl}/user_career_input4/uploadFiles'),
          );

          request.fields['userId'] = userId;
          request.fields['fileType'] = file['type'];
          request.files.add(await http.MultipartFile.fromPath(
            'file',
            filePath,
          ));

          // ✅ 타임아웃 설정 (30초)
          var response = await request.send().timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw TimeoutException('업로드 타임아웃: ${file['name']}');
            },
          );

          final responseBody = await response.stream.bytesToString();

          if (response.statusCode == 200) {
            final result = jsonDecode(responseBody);
            print("[SUCCESS] ${file['name']} 업로드 성공: ${result['s3Url']}");
            successCount++;
          } else {
            print("[ERROR] ${file['name']} 업로드 실패 (${response.statusCode}): $responseBody");
            failCount++;
          }
        } catch (fileError) {
          print("[ERROR] ${file['name']} 업로드 중 에러: $fileError");
          failCount++;
        }
      }

      // ✅ 결과 메시지
      if (successCount > 0 && failCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$successCount개 파일이 성공적으로 업로드되었습니다.")),
        );
        // 업로드 성공 후 파일 목록 새로고침
        await _loadFiles();
      } else if (successCount > 0 && failCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$successCount개 성공, $failCount개 실패")),
        );
        // 일부 성공 시에도 새로고침
        await _loadFiles();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("파일 업로드에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("[ERROR] 파일 업로드 중 오류 발생: $e");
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
            "${AppConfig.apiBaseUrl}/getUserGrade?userId=$userId&type=user"),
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
      color: const Color.fromARGB(255, 255, 253, 253),
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // 🔹 shrink-wrap!
        children: [
          const SizedBox(height: 30),

          // 2) 자격증
          _buildFileSection(
            title: '자격증',
            addFrameText: '+ 파일/이미지 추가하기',
            fileList: certificateFiles,
          ),

          const SizedBox(height: 20),

          // 3) 포트폴리오
          _buildFileSection(
            title: '포트폴리오',
            addFrameText: '+ 파일/이미지 추가하기',
            fileList: portfolioFiles,
          ),

          const SizedBox(height: 20), // 하단 여유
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
        Center(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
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
                      onTap: () => _deleteFile(file, fileList, index),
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