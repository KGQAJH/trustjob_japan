import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
// 외모정보 선택은 내장 팝업 사용

class UserCareerAppearanceEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> appearanceData;

  const UserCareerAppearanceEdit({
    Key? key,
    required this.userId,
    required this.appearanceData,
  }) : super(key: key);

  @override
  UserCareerAppearanceEditState createState() =>
      UserCareerAppearanceEditState();
}

class UserCareerAppearanceEditState extends State<UserCareerAppearanceEdit> {
  bool _isDialogOpen = false;
  bool _isSaving = false;

  // 각 섹션별 선택 상태
  List<String> selectedHeight = [];
  List<String> selectedBody = [];
  List<String> selectedFace = [];

  @override
  void initState() {
    super.initState();
    _loadAppearanceData();
  }

  void _loadAppearanceData() {
    // 기존 데이터 로드
    if (widget.appearanceData['height'] != null) {
      try {
        var height = widget.appearanceData['height'];
        if (height is String) {
          if (height.startsWith('[') && height.endsWith(']')) {
            selectedHeight = List<String>.from(jsonDecode(height));
          } else if (height.isNotEmpty) {
            selectedHeight =
                height.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (height is List) {
          selectedHeight = List<String>.from(height);
        }
      } catch (e) {
        print('height 파싱 오류: $e');
      }
    }

    if (widget.appearanceData['body'] != null) {
      try {
        var body = widget.appearanceData['body'];
        if (body is String) {
          if (body.startsWith('[') && body.endsWith(']')) {
            selectedBody = List<String>.from(jsonDecode(body));
          } else if (body.isNotEmpty) {
            selectedBody =
                body.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (body is List) {
          selectedBody = List<String>.from(body);
        }
      } catch (e) {
        print('body 파싱 오류: $e');
      }
    }

    if (widget.appearanceData['face'] != null) {
      try {
        var face = widget.appearanceData['face'];
        if (face is String) {
          if (face.startsWith('[') && face.endsWith(']')) {
            selectedFace = List<String>.from(jsonDecode(face));
          } else if (face.isNotEmpty) {
            selectedFace =
                face.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (face is List) {
          selectedFace = List<String>.from(face);
        }
      } catch (e) {
        print('face 파싱 오류: $e');
      }
    }
  }

  void setData(Map<String, dynamic> appearanceData) {
    setState(() {
      selectedHeight = List<String>.from(appearanceData['height'] ?? []);
      selectedBody = List<String>.from(appearanceData['body'] ?? []);
      selectedFace = List<String>.from(appearanceData['face'] ?? []);
    });
  }

  Future<void> _saveAppearanceData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse(
          'https://api.itlab.io.kr/user_career_input3/saveKeywordData');

      final data = {
        'userId': widget.userId,
        'height': selectedHeight.join(','),
        'body': selectedBody.join(','),
        'face': selectedFace.join(','),
      };

      print('💾 [외모정보] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        // 서버가 { "ok": true, "message": "저장 완료" } 형태를 반환하므로 ok 필드를 확인
        final bool isSuccess =
            (responseData['ok'] == true) || (responseData['success'] == true);
        if (isSuccess) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('외모 정보가 성공적으로 수정되었습니다.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          throw Exception(responseData['message'] ?? '저장 실패');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('❌ 저장 실패: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '외모정보 수정',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "외모정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 외모정보 선택 버튼
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isDialogOpen
                      ? null
                      : () async {
                          setState(() {
                            _isDialogOpen = true;
                          });

                          final result = await showDialog<Map<String, dynamic>>(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => StateAppearancePopup(
                              initialHeight: selectedHeight,
                              initialBody: selectedBody,
                              initialFace: selectedFace,
                            ),
                          );

                          setState(() {
                            _isDialogOpen = false;
                          });

                          if (result != null) {
                            setData(result);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Colors.black, width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    "외모정보 선택하기",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 선택된 외모정보 표시
              if (selectedHeight.isNotEmpty ||
                  selectedBody.isNotEmpty ||
                  selectedFace.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "선택된 외모정보:",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (selectedHeight.isNotEmpty)
                        Text("키: ${selectedHeight.join(', ')}"),
                      if (selectedBody.isNotEmpty)
                        Text("체형: ${selectedBody.join(', ')}"),
                      if (selectedFace.isNotEmpty)
                        Text("얼굴형: ${selectedFace.join(', ')}"),
                    ],
                  ),
                ),
              const SizedBox(height: 40),

              // 저장 버튼
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: const Text("취소"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveAppearanceData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFEAB349),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              '저장하기',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 외모정보 선택 팝업 (기본 팝업이 없으면 간단하게 만들기)
class StateAppearancePopup extends StatefulWidget {
  final List<String> initialHeight;
  final List<String> initialBody;
  final List<String> initialFace;

  const StateAppearancePopup({
    Key? key,
    required this.initialHeight,
    required this.initialBody,
    required this.initialFace,
  }) : super(key: key);

  @override
  _StateAppearancePopupState createState() => _StateAppearancePopupState();
}

class _StateAppearancePopupState extends State<StateAppearancePopup> {
  List<String> selectedHeight = [];
  List<String> selectedBody = [];
  List<String> selectedFace = [];

  final List<String> heightOptions = [
    '150cm 미만',
    '150-160cm',
    '160-170cm',
    '170-180cm',
    '180cm 이상'
  ];
  final List<String> bodyOptions = ['마른체형', '보통체형', '통통체형', '근육질체형', '다부진체형'];
  final List<String> faceOptions = ['둥근형', '타원형', '사각형', '긴형', '하트형'];

  @override
  void initState() {
    super.initState();
    selectedHeight = List<String>.from(widget.initialHeight);
    selectedBody = List<String>.from(widget.initialBody);
    selectedFace = List<String>.from(widget.initialFace);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('외모정보 선택'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 키 선택
            _buildSection('키', heightOptions, selectedHeight, (option) {
              setState(() {
                selectedHeight.clear();
                selectedHeight.add(option);
              });
            }),
            const SizedBox(height: 20),

            // 체형 선택
            _buildSection('체형', bodyOptions, selectedBody, (option) {
              setState(() {
                selectedBody.clear();
                selectedBody.add(option);
              });
            }),
            const SizedBox(height: 20),

            // 얼굴형 선택
            _buildSection('얼굴형', faceOptions, selectedFace, (option) {
              setState(() {
                selectedFace.clear();
                selectedFace.add(option);
              });
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'height': selectedHeight,
              'body': selectedBody,
              'face': selectedFace,
            });
          },
          child: const Text('확인'),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<String> options,
      List<String> selected, Function(String) onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: options.map((option) {
            final isSelected = selected.contains(option);
            return GestureDetector(
              onTap: () => onTap(option),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.black : Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
