// corp_career_input1.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../components/progress.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/career_textedit.dart';
import '../../components/input_bottom_navigation.dart';
import 'corp_career_input_0.dart'; // 이전 페이지
import 'corp_career_input_2.dart'; // 다음 페이지
import '../../components/popup/popup_select_job_2.dart'; // 업태 선택 팝업 추가
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../../components/popup/popup_corp_info.dart';

class CorpCareerInput extends StatefulWidget {
  final String corpId; // ✅ corpId 필드 추가
  const CorpCareerInput({Key? key, required this.corpId}) : super(key: key);

  @override
  // State 클래스 이름을 public으로 변경
  CorpCareerInputState createState() => CorpCareerInputState();
}

class CorpCareerInputState extends State<CorpCareerInput> {
  List<String> selectedJobs = []; // 선택된 업직종 목록
  String selectedemployee = "";
  String selectedsales = "";

  bool _isSaving = false;
  final int groupLimit = 2;

  List<Map<String, String?>> CorpData = [];
  bool _isDialogOpen = false;

  void setData(Map<String, dynamic> jobPref) {
    setState(() {
      selectedJobs = parseList(jobPref['category']);
      String rawDate = jobPref['employee']?.toString() ?? "";
      selectedemployee =
          rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
      selectedsales = jobPref['sales']?.toString() ?? "";
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      // JSON 문자열이면 디코드
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          // 쉼표로만 나눈 일반 문자열로 처리
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }

      // 이미 List<String>이거나 List<dynamic>이 들어온 경우
      if (raw is List) {
        return raw
            .expand((item) {
              try {
                // 이중 인코딩된 항목 처리: '["정규직"]' 같은 것
                final decoded = jsonDecode(item);
                if (decoded is List) {
                  return decoded;
                } else {
                  return [decoded.toString()];
                }
              } catch (_) {
                return [item.toString()];
              }
            })
            .map((e) => e.toString().trim())
            .toList();
      }
    } catch (e) {
      print("parseList 오류: $e");
    }

    return [];
  }

  Future<void> _saveJobData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("로그인이 필요합니다.")),
      );
      print("유저 ID 없음 - 데이터 저장 중단");
      return;
    }

    /* 🎯 값이 있는 항목만 Map에 담기 */
    final jobData = {
      'corpId': corpId,
      'category': selectedJobs.join(','), // 업종 → 문자열
      'employee': selectedemployee, // ex) "10명 이상"
      'sales': selectedsales, // ex) "30억 이상"
    };

    /* 근무 조건(기간·날짜·급여)도 값이 하나라도 있으면 포함 */
    final wc = <String, dynamic>{};
    if (selectedemployee.isNotEmpty) wc['employee'] = selectedemployee;
    if (selectedsales.isNotEmpty) wc['sales'] = selectedsales;

    debugPrint("📤 전송할 데이터: $jobData");

    try {
      final response = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input1/saveCorpInformation'), // 실제 서버 주소
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(jobData),
      );

      if (response.statusCode == 200) {
        print("근무 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("근무 정보가 저장되었습니다.")),
        );
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCachedData(); // ✅ 캐시에서 데이터 복원
  }

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page1';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          selectedJobs = List<String>.from(data['selectedJobs'] ?? []);
          selectedemployee = data['selectedemployee'] ?? "";
          selectedsales = data['selectedsales'] ?? "";
        });
        debugPrint('📥 캐시 복원 완료 (corp_page1): $cacheKey');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    final cacheKey = 'corp_career_input_cache_${corpId}_page1';
    final data = {
      'selectedJobs': selectedJobs,
      'selectedemployee': selectedemployee,
      'selectedsales': selectedsales,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (corp_page1): $cacheKey');
  }

  Future<void> saveJobData() async {
    await _saveJobData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 253, 253),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0),
        child: TopNavigationBarNomalForm(
          title: '기업 정보 등록',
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
              // 업직종
              Text('현재 기업의 업종 선택',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              JobSelectWrap2(
                selectedJobs: selectedJobs,
                onChanged: (newList) {
                  setState(() {
                    selectedJobs = newList;
                  });
                  _saveCachedData(); // ✅ 자동 저장
                },
              ),
              const SizedBox(height: 30),

              // 기업 정보 (종업원 수, 매출액)
              Text('회사 직원·매출 정보',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              PopupCorpInfo(
                initialEmployee:
                    selectedemployee.isNotEmpty ? [selectedemployee] : [],
                initialSales: selectedsales.isNotEmpty ? [selectedsales] : [],
                onChanged: ({
                  required List<String> employee,
                  required List<String> sales,
                }) {
                  setState(() {
                    selectedemployee =
                        employee.isNotEmpty ? employee.first : "";
                    selectedsales = sales.isNotEmpty ? sales.first : "";
                  });
                  _saveCachedData(); // ✅ 자동 저장
                },
              ),
              const SizedBox(height: 30),

              // ✅ 버튼 추가: 스크롤 내리면 함께 따라감
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await _saveCachedData(); // ✅ 뒤로가기 전 캐시 저장

                        // ✅ 진행 상태를 이전 페이지로 되돌리기
                        final prefs = await SharedPreferences.getInstance();
                        final corpId = prefs.getString('corpId');
                        if (corpId != null && corpId.isNotEmpty) {
                          await prefs.setString(
                              'corp_career_input_progress_$corpId', 'corp_0');
                          debugPrint('📍 진행 상태 되돌림: corp_0');
                        }

                        if (mounted) {
                          // ✅ 이전 페이지로 이동
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CorpCareerImage(corpId: corpId ?? ''),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                      ),
                      child: const Text("뒤로"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_isSaving) return; // 중복 클릭 방지
                        await _saveJobData(); // 1️⃣ 실제 서버 저장

                        // ✅ 경력 입력 진행 상태 저장
                        final prefs = await SharedPreferences.getInstance();
                        final corpId = prefs.getString('corpId');
                        if (corpId != null && corpId.isNotEmpty) {
                          await prefs.setString(
                              'corp_career_input_progress_$corpId', 'corp_2');
                          debugPrint('📍 진행 상태 저장: corp_2');
                        }

                        if (mounted) {
                          Navigator.of(context)
                              .push(_createCardRoute()); // 2️⃣ 성공 시 이동
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFEAB349)),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("저장"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              // Bottom safe area padding for Android navigation bar
              SizedBox(
                height: MediaQuery.of(context).viewPadding.bottom + 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 카드 회전 애니메이션이 포함된 라우트
  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (context, animation, secondaryAnimation) =>
          CorpCareerInputData(corpId: widget.corpId), // 이동할 다음 페이지 (corp_2)
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final rotate = Tween(begin: -1.0, end: 0.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        );
        return AnimatedBuilder(
          animation: rotate,
          child: child,
          builder: (context, child) {
            final angle = rotate.value * 3.1416 / 2;
            return Transform(
              transform: Matrix4.rotationY(angle),
              alignment: Alignment.center,
              child: child,
            );
          },
        );
      },
    );
  }
}
