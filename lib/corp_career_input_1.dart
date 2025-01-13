import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/career_textedit.dart';
import 'components/upload_img.dart';
import 'components/input_bottom_navigation.dart';
import 'corp_career_input_2.dart'; //회사 2페이지
import 'package:http/http.dart' as http;
import 'dart:convert';

class CorpCareerInput extends StatefulWidget {
  const CorpCareerInput({Key? key}) : super(key: key);

  @override
  _CorpCareerInputState createState() => _CorpCareerInputState();
}

class _CorpCareerInputState extends State<CorpCareerInput> {
  List<String> selectedImages = []; // 선택된 이미지 경로 저장

  final int groupLimit = 2;

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];
  bool _isDialogOpen = false;

// 서버 URL (예: AWS, 로컬 서버)
  final String serverUrl = "http://43.203.226.194:3000/user_career_input1";

  // 모든 학력 데이터를 저장
  Future<void> _saveAllEducationToDatabase() async {
    print("전송 전 educationData: $educationData");
    for (var education in educationData) {
      await _saveEducationToDatabase(education);
    }
  }

  // 학력 데이터 저장 API 호출
  Future<void> _saveEducationToDatabase(Map<String, String?> education) async {
    try {
      // userId 추가
      final data = {
        "userId": "1", // 실제 로그인된 사용자 ID로 교체 필요
        ...education.map((key, value) => MapEntry(key, value ?? "")),
      };
      print("전송 데이터: $data");

      final response = await http.post(
        Uri.parse("$serverUrl/saveEducation"),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      );

      print("서버 응답 상태 코드: ${response.statusCode}");
      print("서버 응답 메시지: ${response.body}");

      if (response.statusCode == 200) {
        print("학력 데이터 저장 성공");
      } else {
        print("학력 데이터 저장 실패: ${response.body}");
      }
    } catch (e) {
      print("학력 데이터 저장 중 오류 발생: $e");
    }
  }

  // 모든 경력 데이터를 저장
  Future<void> _saveAllCareersToDatabase() async {
    if (careers.length > 3) {
      print("경력 데이터는 최대 3개까지만 저장할 수 있습니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("경력 데이터는 최대 3개까지만 저장할 수 있습니다.")),
      );
      return;
    }

    for (var career in careers) {
      await _saveCareerToDatabase(career);
    }
  }

// 경력 데이터 저장 API 호출
  Future<void> _saveCareerToDatabase(Map<String, String> career) async {
    try {
      // userId 추가
      final data = {
        "userId": "2", // 실제 사용자 ID로 변경
        ...career,
      };
      print("전송 데이터: $data");

      final response = await http.post(
        Uri.parse("$serverUrl/career"),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        print("경력 데이터 저장 성공: ${response.body}");
      } else {
        print("경력 데이터 저장 실패: ${response.body}");
      }
    } catch (e) {
      print("경력 데이터 저장 중 오류 발생: $e");
    }
  }

  // 이미지를 서버에 저장
  Future<void> _saveImagesToDatabase() async {
    for (String imagePath in selectedImages) {
      print("이미지 업로드 시도 중: $imagePath"); // 업로드 시작 로그
      try {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse("$serverUrl/uploadImages"), // 서버 URL 확인
        );
        request.files
            .add(await http.MultipartFile.fromPath('image', imagePath));

        final response = await request.send();

        // 응답 상태 로그 출력
        if (response.statusCode == 200) {
          print("이미지 업로드 성공: $imagePath");
        } else {
          print("이미지 업로드 실패: 상태코드 ${response.statusCode}");
          print("응답 메시지: ${await response.stream.bytesToString()}");
        }
      } catch (e) {
        // 에러 메시지 로그
        print("이미지 업로드 중 오류 발생: $e");
      }
    }
  }

// 다음 버튼 클릭 시 호출
  void _onNextButtonPressed() async {
    print("학력 및 경력 데이터 저장 시작");

    // 학력 데이터 저장 호출
    await _saveAllEducationToDatabase();

    // 경력 데이터 저장 호출
    await _saveAllCareersToDatabase();

    await _saveImagesToDatabase(); // 이미지 저장 호출

    // 다음 화면으로 이동
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const CorpCareerInputData(),
      ),
    );
  }


  Widget _buildWidgetGroup() {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // 업체명 입력 필드
        CareerTextEdit(
          mainText: "업체명",
          subText: "업체명을 입력해주세요.",
          controller: null,
          onChanged: null,
        ),
        // 위치
        CareerTextEdit(
          mainText: "위치",
          subText: "클릭해주세요.",
          controller: null,
          onChanged: null,
        ),
        //상세 위치
        CareerTextEdit(
          mainText: "상세 위치",
          subText: "" ,
          controller: null,
          onChanged: null,
        ),
        //지도 부분 추가 부탁드립니다.
      ],
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Column(
        children: [
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "업체 정보 등록!"),
          const Progress(
            maintext: "업체 기본정보",
            subtext: "를 입력해주세요.",
            total: 4,
            current: 1,
            color: Color(0xFF7851A9),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF3F3F3),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: UploadImg(
                        main: "프로필 이미지 업로드",
                        sub: "추가",
                        numbers: 3,
                        onImagesSelected: (images) {
                          setState(() {
                            selectedImages = images; // 선택된 이미지 경로 저장
                          });
                        },
                      ),
                    ),
                    _buildWidgetGroup(),
                    const SizedBox(height: 300),
                  ],
                ),
              ),
            ),
          ),
          InputBottomNavigationBar(
              previous: null,
              next: () {
                _onNextButtonPressed();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CorpCareerInputData(),
                  ),
                );
              }),
        ],
      ),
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
