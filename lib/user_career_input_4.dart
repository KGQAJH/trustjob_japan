import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'components/add_frame.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/input_bottom_navigation.dart';
import 'user_career_input_3.dart'; //유저 3페이지
import 'popup/popup_complete.dart';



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

  // 파일 선택 다이얼로그
  Future<void> _pickFile(List<Map<String, dynamic>> targetList) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (result != null) {
      String filePath = result.files.single.path!;
      String fileName = result.files.single.name;
      String fileExtension = fileName.split('.').last.toLowerCase();

      setState(() {
        targetList.add({
          'path': filePath,
          'name': fileName,
          'type': fileExtension,
        });
      });
    }
  }
    Future<String> fetchUserGradeFromDB() async {
      try {
        // 서버 API 호출을 통해 등급 정보를 가져옵니다.
        // 여기서는 예제이므로 지연을 추가한 후 '전문가' 등급을 반환합니다.
        await Future.delayed(Duration(seconds: 2)); // Mock delay
        return '전문가'; // 서버에서 받은 등급
      } catch (e) {
        // 서버 연결 실패 시 기본값
        return '';
      }
    }


  // 파일 전송 함수 (주석 처리된 서버 전송 샘플)
  void _uploadFilesToServer() {
    // 주석 처리된 샘플 전송 코드
    /*
    for (var file in taxFiles) {
      // 서버로 원천징수 파일 전송
    }
    for (var file in employmentFiles) {
      // 서버로 재직증명서 파일 전송
    }
    for (var file in portfolioFiles) {
      // 서버로 포트폴리오 파일 전송
    }
    print("All files uploaded to server.");
    */
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "정보 입력!"),
          const Progress(
            maintext: "파일/이미지 추가",
            subtext: "를 완료해주세요.",
            total: 4,
            current: 4,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    _buildFileSection(
                      title: "원천징수",
                      addFrameText: "+ 파일/이미지 추가하기",
                      fileList: taxFiles,
                    ),
                    const SizedBox(height: 20),
                    _buildFileSection(
                      title: "재직 증명서",
                      addFrameText: "+ 파일/이미지 추가하기",
                      fileList: employmentFiles,
                    ),
                    const SizedBox(height: 20),
                    _buildFileSection(
                      title: "포토폴리오",
                      addFrameText: "+ 파일/이미지 추가하기",
                      fileList: portfolioFiles,
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
            previous: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserCareerInputKeyWord(),
                ),
              );
            },
            next: () async {
              // 파일 업로드 함수 실행 (서버 요청 예시, 주석 해제 후 필요에 맞게 수정)
              //await _uploadFilesToServer();

              // 업로드 완료 후 CompletePopup 표시
              showDialog(
              context: context,
              builder: (context) {
                return CompletePopup(
                  type: 'user', 
                  gradeFuture: fetchUserGradeFromDB(),
                );
              },
            );
            }
          )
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
        // 파일 목록 표시
        Column(
          children: fileList.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            final isImage = ['jpg', 'jpeg', 'png', 'gif'].contains(file['type']);

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: const Color(0xFFBDBDBD), width: 0.5),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    // 미리보기: 이미지 또는 문서 아이콘
                    isImage
                        ? Image.file(
                            File(file['path']),
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          )
                        : const Icon(Icons.insert_drive_file, size: 50, color: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        file['name'],
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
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
                        decoration: BoxDecoration(
                          color: const Color(0xFF960000),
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
        // 파일 추가 버튼
        AddFrame(
          text: addFrameText,
          limit: 3,
          currentCount: fileList.length,
          onAddFrame: () => _pickFile(fileList),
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
