// corp_career_input1.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'components/progress.dart';
import 'components/top_navigation_bar_nomal_form.dart';
import 'components/career_textedit.dart';
import 'components/upload_img.dart';
import 'components/input_bottom_navigation.dart';
import 'corp_career_input_2.dart'; // 회사 2페이지
import 'popup/popup_select_job.dart'; // 업종 선택 팝업 추가
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:intl/intl.dart';

class CorpCareerInput extends StatefulWidget {
  const CorpCareerInput({Key? key}) : super(key: key);

  @override
  // State 클래스 이름을 public으로 변경
  CorpCareerInputState createState() => CorpCareerInputState();
}

class CorpCareerInputState extends State<CorpCareerInput> {
  List<String> selectedImages = []; // 선택된 이미지 경로 저장
  String? _selectedJob; // ✅ 추가: 선택된 직종 저장
  final int groupLimit = 2;

  List<Map<String, String?>> CorpData = [];
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _loadAccountCorpInfo(); // 업체정보 불러오기
  }

  void setData(Map<String, dynamic> data) {
    setState(() {
      CorpData = [
        {
          'corpName': data['corp_name'] ?? '',
          'corpLocation': data['corp_location'] ?? '',
          'corpLocationDetail': data['corp_location_detail'] ?? '',
        }
      ];
      _selectedJob = data['category'];
    });
  }

  /// Account_corp에서 저장한 업체 정보를 SharedPreferences에서 불러와 CorpData에 초기값으로 설정
  Future<void> _loadAccountCorpInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final businessName = prefs.getString('businessName') ?? "";
    final address = prefs.getString('address') ?? "";
    final detailedAddress = prefs.getString('detailedAddress') ?? "";

    setState(() {
      CorpData = [
        {
          'corpName': businessName, // businessName 값을 corpName으로 매핑
          'corpLocation': address, // address 값을 corpLocation으로 매핑
          'corpLocationDetail':
              detailedAddress, // detailedAddress 값을 corpLocationDetail으로 매핑
        }
      ];
    });
    print("불러온 업체 정보: $CorpData");
  }

  void _showJobSelectionPopup() async {
    if (_isDialogOpen) return; // 이미 열려있으면 return
    setState(() {
      _isDialogOpen = true; // ✅ 플래그 설정
    });

    final selectedJob = await showDialog<String>(
      context: context,
      builder: (context) => const PopupSelectJob(),
    );

    if (selectedJob != null) {
      setState(() {
        _selectedJob = selectedJob;
      });

      // ✅ 선택된 직종을 데이터베이스에 저장
      await _saveCategoryToDatabase(selectedJob);
    }

    setState(() {
      _isDialogOpen = false; // ✅ 팝업이 닫히면 다시 열릴 수 있도록 플래그 리셋
    });
  }

  // 서버 URL (예: AWS, 로컬 서버)
  final String serverUrl = "http://43.203.226.194:3000/corp_career_input1";

  Future<String?> _getcorpId() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null) {
      print("유저 ID가 존재하지 않습니다. 로그인이 필요합니다.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인 상태를 확인해주세요.")),
      );
    } else {
      print("현재 저장된 유저 ID: $corpId");
    }
    return corpId;
  }

  // 회사 정보 데이터를 저장하는 메서드
  Future<void> _saveCorpInfoToDatabase(
      Map<String, String?> corpinfoData) async {
    try {
      final corpId = await _getcorpId();
      if (corpId == null) {
        print("[_saveCorpInfoToDatabase] 유저 ID가 존재하지 않아 데이터 저장 불가.");
        return;
      }

      final requestData = {
        "corpId": corpId,
        "corp_name": corpinfoData['corpName'] ?? "",
        "corp_location": corpinfoData['corpLocation'] ?? "",
        "corp_location_detail": corpinfoData['corpLocationDetail'] ?? "",
        "category": _selectedJob ?? "", // 🔹 직종 정보도 함께 전송
      };

      print("[_saveCorpInfoToDatabase] http.post 직전: $requestData");

      final url = Uri.parse("$serverUrl/saveCorpInformation");
      print("[_saveCorpInfoToDatabase] POST 요청 보내는 중: $url");

      final response = await http
          .post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestData),
      )
          .timeout(const Duration(seconds: 15), onTimeout: () {
        print("[_saveCorpInfoToDatabase] 요청 타임아웃 발생");
        throw TimeoutException("서버 응답이 없습니다.");
      });

      print(
          "[_saveCorpInfoToDatabase] http.post 응답 도착: ${response.statusCode}, ${response.body}");

      if (response.statusCode == 200) {
        print("[_saveCorpInfoToDatabase] 회사 정보 데이터 저장 성공");
      } else {
        print("[_saveCorpInfoToDatabase] 회사 정보 데이터 저장 실패: ${response.body}");
        throw Exception("회사 정보 데이터 저장 실패");
      }
    } on TimeoutException catch (e) {
      print("[_saveCorpInfoToDatabase] 회사 정보 데이터 저장 중 타임아웃 발생: $e");
      throw e;
    } catch (e) {
      print("[_saveCorpInfoToDatabase] 회사 정보 데이터 저장 중 오류 발생: $e");
      throw e;
    }

    // 여기는 저장이 성공했을 때만 실행
    print("[_saveCorpInfoToDatabase] 회사 정보 데이터 저장 완료");
  }

  // 회사 직종 카테고리 선택
  Future<void> _saveCategoryToDatabase(String category) async {
    try {
      final corpId = await _getcorpId();
      if (corpId == null) return;

      // [중요] "category" 필드를 함께 보냄
      final requestData = {
        "corpId": corpId,
        "category": category, // 업종명
      };

      final url = Uri.parse("$serverUrl/saveCorpInformation");

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestData),
      );

      if (response.statusCode == 200) {
        print("✅ 업종 저장 성공: $category");
      } else {
        print("❌ 업종 저장 실패(응답 오류): ${response.body}");
      }
    } catch (e) {
      print("❌ 업종 저장 실패(예외): $e");
    }
  }

  // 이미지를 업로드하는 메서드
  Future<void> _uploadImageToDatabase(String imagePath) async {
    try {
      final corpId = await _getcorpId();
      if (corpId == null) {
        print("[_uploadImageToDatabase] 유저 ID가 존재하지 않아 데이터 저장 불가.");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("로그인 상태를 확인해주세요.")),
        );
        return;
      }

      final fileType =
          "portfolio"; // Replace with the correct file type if needed.

      // Check if the file exists
      final file = File(imagePath);
      if (!file.existsSync()) {
        print("[_uploadImageToDatabase] 이미지 파일이 존재하지 않습니다: $imagePath");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("이미지 파일이 존재하지 않습니다.")),
        );
        return;
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse("$serverUrl/uploadFiles"),
      );

      // Add corpId and fileType to the request fields
      request.fields['corpId'] = corpId;
      request.fields['fileType'] =
          fileType; // Ensure this matches the server's expected field name
      request.files.add(await http.MultipartFile.fromPath('file', imagePath));

      print("[_uploadImageToDatabase] 이미지 업로드 요청 보내는 중: $imagePath");

      final streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 30), onTimeout: () {
        print("[_uploadImageToDatabase] 이미지 업로드 요청 타임아웃 발생");
        throw TimeoutException("서버 응답이 없습니다.");
      });

      final response = await http.Response.fromStream(streamedResponse);

      print("[_uploadImageToDatabase] 응답 상태 코드: ${response.statusCode}");
      print("[_uploadImageToDatabase] 응답 본문: ${response.body}");

      if (response.statusCode == 200) {
        print("[_uploadImageToDatabase] 이미지 업로드 성공");
      } else {
        print("[_uploadImageToDatabase] 이미지 업로드 실패: ${response.body}");
        throw Exception("이미지 업로드 실패");
      }
    } on TimeoutException catch (e) {
      print("[_uploadImageToDatabase] 이미지 업로드 중 타임아웃 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("이미지 업로드가 너무 느립니다. 나중에 다시 시도해주세요.")),
      );
    } catch (e) {
      print("[_uploadImageToDatabase] 이미지 업로드 중 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("이미지 업로드 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    }
  }

  bool _isSaving = false; // 현재 저장 중인지 여부

  // 다음 버튼 클릭 시 호출
  void _onNextButtonPressed() async {
    print("=== 저장 버튼 클릭됨 ===");
    print("현재 회사 정보 데이터: $CorpData");
    print("현재 선택된 이미지: $selectedImages");

    setState(() {
      _isSaving = true; // 저장 시작
    });

    // 10초 후에도 _isSaving == true 라면, "아직 대기 중" 로그 출력
    Future.delayed(const Duration(seconds: 10), () {
      if (_isSaving) {
        print("[DEBUG] 10초 지났지만 아직 요청 대기 중입니다...");
      }
    });

    try {
      // 회사 정보 데이터 저장
      if (CorpData.isNotEmpty) {
        print("회사 정보 데이터 저장 시작");
        for (var corpInfo in CorpData) {
          await _saveCorpInfoToDatabase(corpInfo);
        }
        print("회사 정보 데이터 저장 완료");
      }

      // 이미지 업로드
      if (selectedImages.isNotEmpty) {
        print("이미지 업로드 시작");
        for (var imagePath in selectedImages) {
          await _uploadImageToDatabase(imagePath);
        }
        print("이미지 업로드 완료");
      }

      print("모든 데이터 저장 완료. 다음 페이지로 이동합니다.");

      // 저장이 다 끝났으니 _isSaving = false
      setState(() {
        _isSaving = false;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const CorpCareerInputData(),
        ),
      );
    } catch (e) {
      print("데이터 저장 중 오류 발생: $e");
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    }
  }

  // 회사 정보 입력을 위한 인덱스
  int index = 0;

  Widget _buildWidgetGroup({required bool hasRemoveButton, required int key}) {
    // 현재 인덱스에 해당하는 데이터 가져오기
    Map<String, String?> currentData =
        CorpData.length > index ? CorpData[index] : {};

    final TextEditingController corpNameController = TextEditingController(
      text: currentData['corpName'],
    );
    final TextEditingController corpLocationController = TextEditingController(
      text: currentData['corpLocation'],
    );
    final TextEditingController corpLocationDetailController =
        TextEditingController(
      text: currentData['corpLocationDetail'],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ✅ 업체명 입력 필드
        CareerTextEdit(
          mainText: "업체명",
          subText: currentData['corpName'] ?? "업체명 입력",
          controller: corpNameController,
          readOnly: true, // 읽기 전용 설정

          onChanged: (value) {
            setState(() {
              if (CorpData.length > index) {
                CorpData[index]['corpName'] = value;
              } else {
                CorpData.add({
                  'corpName': value,
                  'corpLocation': '',
                  'corpLocationDetail': '',
                });
              }
            });
          },
        ),

        // ✅ 추가할 부분: 직종 선택 필드
        GestureDetector(
          onTap: () {
            print(
                "📢 CareerTextEdit GestureDetector onTap 실행됨!"); // ✅ 디버깅 로그 추가
            FocusScope.of(context).unfocus(); // ✅ 키보드 닫기
            _showJobSelectionPopup(); // ✅ 팝업 실행
          },
          child: AbsorbPointer(
            // ✅ 내부 입력 방지 (텍스트 변경 가능)
            child: CareerTextEdit(
              mainText: "회사 직종 선택",
              subText: _selectedJob ?? "직종을 선택하세요",
              controller: TextEditingController(text: _selectedJob ?? ""),
              onChanged: (_) {}, // ✅ 입력 가능하지만 직접 입력 방지
            ),
          ),
        ),

        // 주소 입력 필드
        CareerTextEdit(
          mainText: "주소",
          subText: currentData['corpLocation'] ?? "주소 입력",
          controller: corpLocationController,
          readOnly: true, // 읽기 전용 설정

          onChanged: (value) {
            setState(() {
              if (CorpData.length > index) {
                CorpData[index]['corpLocation'] = value;
              } else {
                CorpData.add({
                  'corpName': '',
                  'corpLocation': value,
                  'corpLocationDetail': '',
                });
              }
              print("Updated corpLocation: $CorpData");
            });
          },
        ),
        // 상세 주소 입력 필드
        CareerTextEdit(
          mainText: "상세 주소",
          subText: currentData['corpLocationDetail'] ?? "상세 주소 입력",
          controller: corpLocationDetailController,
          readOnly: true, // 읽기 전용 설정

          onChanged: (value) {
            setState(() {
              if (CorpData.length > index) {
                CorpData[index]['corpLocationDetail'] = value;
              } else {
                CorpData.add({
                  'corpName': '',
                  'corpLocation': '',
                  'corpLocationDetail': value,
                });
              }
              print("Updated corpLocationDetail: $CorpData");
            });
          },
        ),
        //지도 부분 추가 부탁드립니다.
        // 예를 들어, 위치 선택을 위한 지도 위젯을 추가할 수 있습니다.
        // 여기서는 간단히 주소 입력 필드로 대체합니다.
      ],
    );
  }

  Future<void> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      // 1) 텍스트(회사 정보) 저장
      if (CorpData.isNotEmpty) {
        for (var corpInfo in CorpData) {
          await _saveCorpInfoToDatabase(corpInfo);
        }
      }

      // 2) 이미지 업로드 로직 추가
      if (selectedImages.isNotEmpty) {
        for (var imagePath in selectedImages) {
          await _uploadImageToDatabase(imagePath);
        }
      }
    } catch (e) {
      throw e;
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "기업 기본 정보",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        Container(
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
              // 간격 50 추가
              const SizedBox(height: 50),
              _buildWidgetGroup(
                  hasRemoveButton: false, key: index), // 현재 인덱스에 해당하는 그룹 생성
              const SizedBox(height: 50),
            ],
          ),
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
