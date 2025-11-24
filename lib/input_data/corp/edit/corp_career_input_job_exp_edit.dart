import 'package:flutter/material.dart';
import '../../../components/top_navigation_bar_nomal_form.dart';
import '../../../components/add_frame.dart';
import '../../../components/popup/popup_keyword_1.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CorpCareerInputJobExpEdit extends StatefulWidget {
  final String corpId;
  final Map<String, dynamic> jobExpData;

  const CorpCareerInputJobExpEdit({
    Key? key,
    required this.corpId,
    required this.jobExpData,
  }) : super(key: key);

  @override
  CorpCareerInputJobExpEditState createState() => CorpCareerInputJobExpEditState();
}

class CorpCareerInputJobExpEditState extends State<CorpCareerInputJobExpEdit> {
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
    // 기존 키워드 데이터 로드
    if (widget.jobExpData['job_experience'] != null) {
      try {
        var jobExp = widget.jobExpData['job_experience'];
        if (jobExp is String) {
          if (jobExp.startsWith('[') && jobExp.endsWith(']')) {
            jobExperience = List<String>.from(jsonDecode(jobExp));
          } else if (jobExp.isNotEmpty) {
            jobExperience = jobExp.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (jobExp is List) {
          jobExperience = List<String>.from(jobExp);
        }
      } catch (e) {
        print('job_experience 파싱 오류: $e');
      }
    }

    if (widget.jobExpData['mbti'] != null) {
      try {
        var mbti = widget.jobExpData['mbti'];
        if (mbti is String) {
          if (mbti.startsWith('[') && mbti.endsWith(']')) {
            mbtiList = List<String>.from(jsonDecode(mbti));
          } else if (mbti.isNotEmpty) {
            mbtiList = mbti.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        } else if (mbti is List) {
          mbtiList = List<String>.from(mbti);
        }
      } catch (e) {
        print('mbti 파싱 오류: $e');
      }
    }

    if (widget.jobExpData['appeal_status'] != null) {
      try {
        var appeal = widget.jobExpData['appeal_status'];
        if (appeal is String) {
          if (appeal.startsWith('[') && appeal.endsWith(']')) {
            appealList = List<String>.from(jsonDecode(appeal));
          } else if (appeal.isNotEmpty) {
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
  Future<void> saveCorpKeywordData() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final corpId = prefs.getString('corpId');

      if (corpId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("로그인이 필요합니다.")),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }

      final Map<String, dynamic> payload = {'corpId': corpId};

      if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience.join(',');
      if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList.join(',');
      if (appealList.isNotEmpty) payload['appeal_status'] = appealList.join(',');

      debugPrint('📤 전송할 데이터: $payload');

      final response = await http.post(
        Uri.parse('https://api.itlab.io.kr/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("업직종 경험 & MBTI & 성격이 성공적으로 수정되었습니다."),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        print("저장 실패: ${response.body}");
        throw Exception("저장에 실패했습니다: ${response.body}");
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("저장 실패: $e")),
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
          title: '업직종 경험 & MBTI & 성격 수정',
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
                "업직종 경험 & MBTI & 성격 수정",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // 본문 - 키워드 선택 부분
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
                              onPressed: _isSaving ? null : saveCorpKeywordData,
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