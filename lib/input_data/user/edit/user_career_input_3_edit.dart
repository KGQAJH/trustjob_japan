import 'package:flutter/material.dart';
import '../../../components/add_frame.dart';
import '../../../components/popup/popup_keyword_1.dart';
import '../../../components/input_bottom_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../components/top_navigation_bar_nomal_form.dart';

class UserCareerInputKeyWordEdit extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> keywordsData;

  const UserCareerInputKeyWordEdit({
    Key? key,
    required this.userId,
    required this.keywordsData,
  }) : super(key: key);

  @override
  UserCareerInputKeyWordEditState createState() => UserCareerInputKeyWordEditState();
}

class UserCareerInputKeyWordEditState extends State<UserCareerInputKeyWordEdit> {
  bool _isDialogOpen = false;

  // 각 섹션별 선택 상태
  List<String> jobExperience = []; // 업‧직종 관련 경험
  List<String> mbtiList = []; // MBTI
  List<String> appealList = []; // 어필 키워드
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadKeywordsData();
  }

  void _loadKeywordsData() {
    // 기존 데이터 로드
    if (widget.keywordsData['job_experience'] != null) {
      try {
        var jobExp = widget.keywordsData['job_experience'];
        if (jobExp is String) {
          // JSON 형태인지 확인하고 파싱
          if (jobExp.startsWith('[') && jobExp.endsWith(']')) {
            jobExperience = List<String>.from(jsonDecode(jobExp));
          } else if (jobExp.isNotEmpty) {
            // 쉼표로 구분된 문자열
            jobExperience = jobExp.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (jobExp is List) {
          jobExperience = List<String>.from(jobExp);
        }
      } catch (e) {
        print('job_experience 파싱 오류: $e');
      }
    }

    if (widget.keywordsData['mbti'] != null) {
      try {
        var mbti = widget.keywordsData['mbti'];
        if (mbti is String) {
          // JSON 형태인지 확인하고 파싱
          if (mbti.startsWith('[') && mbti.endsWith(']')) {
            mbtiList = List<String>.from(jsonDecode(mbti));
          } else if (mbti.isNotEmpty) {
            // 쉼표로 구분된 문자열
            mbtiList = mbti.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (mbti is List) {
          mbtiList = List<String>.from(mbti);
        }
      } catch (e) {
        print('mbti 파싱 오류: $e');
      }
    }

    if (widget.keywordsData['appeal_status'] != null) {
      try {
        var appeal = widget.keywordsData['appeal_status'];
        if (appeal is String) {
          // JSON 형태인지 확인하고 파싱
          if (appeal.startsWith('[') && appeal.endsWith(']')) {
            appealList = List<String>.from(jsonDecode(appeal));
          } else if (appeal.isNotEmpty) {
            // 쉼표로 구분된 문자열
            appealList = appeal.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (appeal is List) {
          appealList = List<String>.from(appeal);
        }
      } catch (e) {
        print('appeal_status 파싱 오류: $e');
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// 서버로 데이터 전송하는 API 호출 메서드
  Future<void> _saveKeywordData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final url = Uri.parse('https://api.itlab.io.kr/user_career_input3/saveKeywordData');

      final data = {
        'userId': widget.userId,
        'job_experience': jobExperience.join(','),
        'mbti': mbtiList.join(','),
        'appeal_status': appealList.join(','),
      };

      print('💾 [키워드] 저장할 데이터: $data');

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
        final bool isSuccess = (responseData['ok'] == true) || (responseData['success'] == true);
        if (isSuccess) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('키워드 정보가 성공적으로 수정되었습니다.'),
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

  Map<String, dynamic> getKeywordData() {
    return {
      "job_experience": jobExperience,
      "mbti": mbtiList,
      "appeal_status": appealList,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0),
        child: TopNavigationBarNomalForm(
          title: '키워드 수정',
        ),
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: const Color.fromARGB(255, 255, 253, 253),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "키워드 정보 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 본문
              Container(
                color: const Color.fromARGB(255, 255, 253, 253),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    WorkInputKeyWordWrap(
                      initialJobExperience: jobExperience,
                      initialMbti: mbtiList,
                      initialAppealStatus: appealList,
                      onChanged: ({
                        required List<String> job_experience,
                        required List<String> mbti,
                        required List<String> appeal_status,
                      }) {
                        setState(() {
                          jobExperience = job_experience;
                          mbtiList = mbti;
                          appealList = appeal_status;
                        });

                        debugPrint('선택한 경험     : $jobExperience');
                        debugPrint('선택한 MBTI    : $mbtiList');
                        debugPrint('선택한 어필 키워드: $appealList');
                      },
                    ),
                    const SizedBox(height: 50),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context); // 뒤로가기
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey,
                              ),
                              child: const Text("취소"),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _saveKeywordData,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFFEAB349)),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      "저장하기",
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
                    ),
                    // Bottom safe area padding for Android navigation bar
                    SizedBox(
                      height: MediaQuery.of(context).viewPadding.bottom + 20,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}