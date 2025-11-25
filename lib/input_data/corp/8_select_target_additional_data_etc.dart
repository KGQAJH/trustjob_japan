import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../components/top_navigation_bar_nomal_form.dart';
import '../../components/popup/popup_state_basic.dart';
import '../../maching_card/corp/match_card_all_list_corp.dart'; // ✅ 추가: 기업 데일리 페이지로 이동
import 'package:flutter_screenutil/flutter_screenutil.dart';

class corpCareerbasicState extends StatefulWidget {
  const corpCareerbasicState({Key? key}) : super(key: key);

  @override
  corpCareerInputbasicState createState() => corpCareerInputbasicState();
}

class corpCareerInputbasicState extends State<corpCareerbasicState> {
  bool _isSaving = false;
  
  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 각 섹션별 선택 상태
  List<String> selectedSmoke = [];
  List<String> selectedDrunk = [];
  List<String> selectedReligion = [];
  List<String> selectedSpecialty = [];

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedSmoke = List<String>.from(keywordData['smoke'] ?? []);
      selectedDrunk = List<String>.from(keywordData['drunk'] ?? []);
      selectedReligion = List<String>.from(keywordData['religion'] ?? []);
      selectedSpecialty = List<String>.from(keywordData['specialty'] ?? []);
    });
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
  }
  
  @override
  void dispose() {
    _verticalScrollController.removeListener(_handleScrollChange);
    _verticalScrollController.dispose();
    super.dispose();
  }
  
  void _handleScrollChange() {
    final bool scrolled =
        _verticalScrollController.hasClients &&
            _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  /// 1. 서버로 데이터 전송하는 API 호출 메서드 추가
  Future<void> _saveKeywordData() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'corpId': corpId};

    if (selectedSmoke.isNotEmpty) payload['smoke'] = selectedSmoke;
    if (selectedDrunk.isNotEmpty) payload['drunk'] = selectedDrunk;
    if (selectedReligion.isNotEmpty) payload['religion'] = selectedReligion;
    if (selectedSpecialty.isNotEmpty) payload['specialty'] = selectedSpecialty;

    try {
      final res = await http.post(
        Uri.parse(
            'https://api.itlab.io.kr/corp_career_input4/saveKeywordData'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );
      } else {
        debugPrint('❌ 저장 실패: ${res.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      debugPrint('❌ 서버 오류: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "smoke": selectedSmoke,
      "drunk": selectedDrunk,
      "religion": selectedReligion,
      "specialty": selectedSpecialty,
    };
  }

  Future<void> saveKeywordData() async {
    await _saveKeywordData();
  }

  Widget _buildBottomButton() {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          Navigator.pop(context); // 뒤로가기
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    "뒤로",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: SizedBox(
                height: 52.h,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          if (_isSaving) return; // 중복 클릭 방지
                          setState(() => _isSaving = true);

                          await _saveKeywordData(); // 1️⃣ 실제 서버 저장

                          setState(() => _isSaving = false);

                          if (mounted) {
                            // ✅ 추가 정보 입력 완료 - 기업 데일리 페이지로 이동
                            final prefs =
                                await SharedPreferences.getInstance();
                            final corpId = prefs.getString('corpId');

                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => MatchCardAllListCorp(
                                  title: "데일리",
                                  corpId: corpId ?? '',
                                ),
                              ),
                            );
                          }
                        },
                  style: ButtonStyle(
                    elevation: MaterialStateProperty.all(0),
                    shape: MaterialStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    backgroundColor:
                        MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey.shade700;
                      }
                      return const Color(0xFFEAB349);
                    }),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          "저장",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSansKR',
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '기업 정보 등록',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              padding: EdgeInsets.only(
                left: 16.w,
                right: 16.w,
                top: 16.h,
                bottom: 20.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "지원자 흡연·음주·종교·특기 정보",
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontFamily: 'NotoSansKR',
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // 본문
                  WorkInputStateWrap2(
                    onChanged: ({
                      required List<String> smoke,
                      required List<String> drunk,
                      required List<String> religion,
                      required List<String> specialty,
                    }) {
                      setState(() {
                        selectedSmoke = smoke;
                        selectedDrunk = drunk;
                        selectedReligion = religion;
                        selectedSpecialty = specialty;
                      });

                      debugPrint('선택한 흡연여부     : $smoke');
                      debugPrint('선택한 음주여부    : $drunk');
                      debugPrint('선택한 종교: $religion');
                      debugPrint('선택한 특기: $specialty');
                    },
                  ),
                ],
              ),
            ),
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }
}
