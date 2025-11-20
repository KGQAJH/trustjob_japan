import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import '../../../components/add_frame.dart';
import '../../../components/popup/popup_add_career.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class UserCareerMultipleEdit extends StatefulWidget {
  final String userId;
  final List<dynamic> careerList;

  const UserCareerMultipleEdit({
    Key? key,
    required this.userId,
    required this.careerList,
  }) : super(key: key);

  @override
  State<UserCareerMultipleEdit> createState() => _UserCareerMultipleEditState();
}

class _UserCareerMultipleEditState extends State<UserCareerMultipleEdit> {
  List<Map<String, String>> careers = [];
  bool _isSaving = false;
  bool _isDialogOpen = false;
  final int careerLimit = 3;

  @override
  void initState() {
    super.initState();
    _loadCareerData();
  }

  void _loadCareerData() {
    setState(() {
      careers.clear();
      for (var career in widget.careerList) {
        careers.add({
          'company': career['company']?.toString() ?? "",
          'task': career['task']?.toString() ?? "",
          'duration': career['duration']?.toString() ?? "",
        });
      }
    });
  }

  Future<void> _saveCareerData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      // 유효한 경력만 필터링 (모든 필드가 비어있지 않은 경우)
      final validCareers = careers
          .where((c) =>
              c['company']?.toString().trim().isNotEmpty == true &&
              c['task']?.toString().trim().isNotEmpty == true &&
              c['duration']?.toString().trim().isNotEmpty == true)
          .map((c) => {
                'company': c['company']?.toString().trim() ?? '',
                'task': c['task']?.toString().trim() ?? '',
                'duration': c['duration']?.toString().trim() ?? '',
              })
          .toList();

      print('💾 [경력 삭제 체크] careers.length: ${careers.length}');
      print('💾 [경력 삭제 체크] validCareers.length: ${validCareers.length}');

      // 경력이 없는 경우 update_user API로 빈 배열 전송
      final url = validCareers.isEmpty
          ? Uri.parse('https://api.itlab.io.kr/update_user/${widget.userId}')
          : Uri.parse('https://api.itlab.io.kr/user_career_input1/career');

      final data = validCareers.isEmpty
          ? {
              'careerList': [], // 빈 배열로 모든 경력 삭제
            }
          : {
              'userId': widget.userId,
              'careerList': validCareers,
            };

      print('💾 [경력] 사용 API: ${url.toString()}');
      print('💾 [경력] 현재 careers 리스트: $careers');
      print('💾 [경력] 필터링된 validCareers: $validCareers');
      print('💾 [경력] 저장할 데이터: $data');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      print('📡 응답 상태: ${response.statusCode}');
      print('📡 응답 내용: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('경력 정보가 성공적으로 수정되었습니다.'),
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

  void _showPopupAddCareer(
      {Map<String, String>? existingCareer, int? index}) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => PopupAddCareer(
        existingCareer: existingCareer,
      ),
    );
    _isDialogOpen = false;
    if (result != null && mounted) {
      setState(() {
        if (index != null) {
          careers[index] = result;
        } else {
          careers.add(result);
        }
      });
    }
  }

  Widget _buildCareerItem(Map<String, String> career, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFC2C2C2), width: 0.5),
          color: Colors.white,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Text(
                        "회사명",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: 70),
                      Expanded(
                        child: Text(
                          career['company']!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Colors.black,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _showPopupAddCareer(
                            existingCareer: career, index: index);
                      },
                      child: const Icon(
                        Icons.edit,
                        color: Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () async {
                        final bool? shouldDelete = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('경력 삭제'),
                              content: const Text('이 경력을 삭제하시겠습니까?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: const Text('취소'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  child: const Text('삭제',
                                      style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            );
                          },
                        );
                        if (shouldDelete == true) {
                          setState(() {
                            careers.removeAt(index);
                            print('💾 [경력 삭제] 현재 careers 리스트: $careers');
                            print('💾 [경력 삭제] 남은 경력 개수: ${careers.length}');
                          });
                        }
                      },
                      child: const Icon(
                        Icons.delete,
                        color: Colors.red,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "근무 기간",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 52),
                Row(
                  children: [
                    // 기간 표시 개선
                    if (career['duration']!.contains("~")) ...[
                      Text(
                        career['duration']!.split('~')[0].trim(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.normal,
                          color: Colors.black,
                        ),
                      ),
                      const Text(" ~ ",
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                      career['duration']!.contains("재직 중")
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Color.fromARGB(255, 0, 0, 0),
                                border: Border.all(
                                    color:
                                        const Color.fromARGB(255, 82, 17, 162),
                                    width: 0.3),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                '재직 중',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color.fromARGB(255, 255, 255, 255),
                                  fontWeight: FontWeight.normal,
                                ),
                              ),
                            )
                          : Text(
                              career['duration']!.split('~').length > 1
                                  ? career['duration']!.split('~')[1].trim()
                                  : "",
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                                color: Colors.black,
                              ),
                            ),
                    ] else
                      Text(
                        career['duration']!,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.normal,
                          color: Colors.black,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  "담당 업무",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(width: 50),
                Expanded(
                  child: Text(
                    career['task']!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '경력 수정',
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
                "경력 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 경력 목록
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 경력입력 헤더
                    const Padding(
                      padding: EdgeInsets.only(left: 16, bottom: 12),
                      child: Text(
                        "경력입력",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    ...careers
                        .asMap()
                        .entries
                        .map(
                            (entry) => _buildCareerItem(entry.value, entry.key))
                        .toList(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: AddFrame(
                        text: "+ 경력 추가하기",
                        limit: careerLimit,
                        currentCount: careers.length,
                        onAddFrame: () {
                          if (careers.length < careerLimit) {
                            _showPopupAddCareer();
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // 안내 텍스트
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '최대 3개까지 경력을 등록할 수 있습니다. 경력이 없는 경우 "신입" 또는 "경력 없음"으로 입력해주세요.',
                        style: TextStyle(
                          color: Colors.blue[800],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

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
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveCareerData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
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
