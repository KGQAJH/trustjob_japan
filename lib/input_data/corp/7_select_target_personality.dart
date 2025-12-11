import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '5_select_job_opening_info.dart'; // 이전 페이지
import '6_select_target_type.dart';
import '8_select_target_additional_data_etc.dart'; // 다음 페이지
import '../../input_data/user/99_check_point.dart'; // 체크포인트 팝업
import '../../maching_card/corp/match_card_all_list_corp.dart'; // 홈 화면
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class CorpCareerInputKeyWord extends StatefulWidget {
  final bool isEditMode; // 수정 모드 여부
  final Map<String, dynamic>? existingData; // 기존 데이터

  const CorpCareerInputKeyWord({
    Key? key,
    this.isEditMode = false,
    this.existingData,
  }) : super(key: key);

  @override
  CorpCareerInputKeyWordState createState() => CorpCareerInputKeyWordState();
}

class CorpCareerInputKeyWordState extends State<CorpCareerInputKeyWord>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex =
      0; // 0: 근무지 위치, 1: MBTI, 2: 성격, 3: 어떤 인재를 채용하고 싶나요?, 4: 지원자의 어떤 부분에 높은 점수를 주고 싶나요?

  // 근무지 위치 관련
  List<String> selectedLocations = []; // 선택된 근무지 위치 목록
  String? selectedMainLocation; // 선택된 대분류
  String? selectedLocationInitial; // 선택된 초성 필터 (근무지 위치 대분류)
  String? selectedSubLocationInitial; // 선택된 초성 필터 (근무지 위치 소분류)

  List<String> jobExperience = []; // 업직종 관련 경험 (팝업에서 설정)
  List<String> appealList = []; // 어필 키워드
  List<String> selectedMbtiList = []; // 선택된 MBTI 조합 리스트 (최대 3개)
  List<String> _selectedPerson = []; // 어떤 인재를 채용하고 싶나요? (최대 3개)
  List<String> _selectedSpecialty = []; // 지원자의 어떤 부분에 높은 점수를 주고 싶나요? (최대 3개)
  bool _isSaving = false;

  // 중복 저장 방지를 위한 원본 데이터 저장
  List<String> _originalLocations = [];
  List<String> _originalJobExperience = [];
  List<String> _originalMbtiList = [];
  List<String> _originalAppealList = [];
  List<String> _originalPerson = [];
  List<String> _originalSpecialty = [];

  // 데이터 변경 여부 확인
  bool get _hasDataChanged {
    if (!_listEquals(selectedLocations, _originalLocations)) return true;
    if (!_listEquals(jobExperience, _originalJobExperience)) return true;
    if (!_listEquals(selectedMbtiList, _originalMbtiList)) return true;
    if (!_listEquals(appealList, _originalAppealList)) return true;
    if (!_listEquals(_selectedPerson, _originalPerson)) return true;
    if (!_listEquals(_selectedSpecialty, _originalSpecialty)) return true;
    return false;
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final sortedA = List<String>.from(a)..sort();
    final sortedB = List<String>.from(b)..sort();
    for (int i = 0; i < sortedA.length; i++) {
      if (sortedA[i] != sortedB[i]) return false;
    }
    return true;
  }

  // MBTI 선택 상태 (각 컬럼별로 0 또는 1) - 현재 선택 중인 MBTI
  int _mbtiEnergy = 0; // 0: E, 1: I
  int _mbtiPerception = 0; // 0: S, 1: N
  int _mbtiJudgment = 0; // 0: T, 1: F
  int _mbtiPlanning = 0; // 0: J, 1: P

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무지 위치 데이터 (3_select_target_info.dart에서 가져옴)
  final Map<String, List<String>> locationData = {
    '강원도': [
      '강릉시',
      '춘천시',
      '철원군',
      '홍천군',
      '횡성군',
      '평창군',
      '원주시',
      '화천군',
      '양구군',
      '속초시',
      '인제군',
      '양양군',
      '동해시',
      '영월군',
      '태백시',
      '삼척시',
      '정선군'
    ],
    '경기도': [
      '고양시',
      '남양주시',
      '부천시',
      '성남시 (분당/판교)',
      '수원시',
      '시흥시',
      '안산시',
      '안양시',
      '용인시',
      '의정부시',
      '평택시',
      '하남시',
      '화성시',
      '구리시',
      '광명시',
      '군포시',
      '김포시',
      '과천시',
      '안성시',
      '양주시',
      '의왕시',
      '여주시',
      '오산시',
      '이천시',
      '파주시',
      '포천시',
      '광주시(경기)',
      '양평군',
      '가평군',
      '동두천시',
      '연천군'
    ],
    '경상남도': [
      '김해시',
      '진주시',
      '창원시',
      '통영시',
      '사천시',
      '거제시',
      '밀양시',
      '양산시',
      '의령군',
      '합천군',
      '함안군',
      '창녕군',
      '고성군',
      '남해군',
      '하동군',
      '산청군',
      '함양군',
      '거창군'
    ],
    '경상북도': [
      '경산시',
      '구미시',
      '포항시',
      '경주시',
      '김천시',
      '안동시',
      '영주시',
      '영천시',
      '상주시',
      '문경시',
      '의성군',
      '청송군',
      '영양군',
      '영덕군',
      '청도군',
      '고령군',
      '성주군',
      '칠곡군',
      '예천군',
      '봉화군',
      '울진군',
      '울릉군'
    ],
    '광주광역시': ['동구', '북구', '서구', '광산구', '남구'],
    '대구광역시': ['남구', '달서구', '수성구', '중구', '달성군', '북구', '동구', '서구'],
    '대전광역시': ['서구', '유성구', '중구', '동구', '대덕구'],
    '부산광역시': [
      '남구',
      '북구',
      '금정구',
      '해운대구',
      '동구',
      '동래구',
      '부산진구',
      '서구',
      '영도구',
      '연제구',
      '사상구',
      '사하구',
      '중구',
      '기장군'
    ],
    '서울특별시': [
      '강남구',
      '강동구',
      '강북구',
      '강서구',
      '관악구',
      '광진구',
      '구로구',
      '금천구',
      '노원구',
      '도봉구',
      '동대문구',
      '동작구',
      '마포구',
      '서대문구',
      '서초구',
      '성동구',
      '성북구',
      '송파구',
      '양천구',
      '영등포구',
      '용산구',
      '은평구',
      '종로구',
      '중구',
      '중랑구'
    ],
    '세종특별자치시': ['전체'],
    '울산광역시': ['남구', '중구', '동구', '북구', '울주군'],
    '인천광역시': ['남동구', '부평구', '계양구', '미추홀구', '동구', '서구', '강화군', '옹진군', '연수구'],
    '전라남도': [
      '목포시',
      '순천시',
      '여수시',
      '나주시',
      '광양시',
      '담양군',
      '곡성군',
      '구례군',
      '고흥군',
      '보성군',
      '화순군',
      '장흥군',
      '강진군',
      '해남군',
      '영암군',
      '무안군',
      '함평군',
      '영광군',
      '장성군',
      '완도군',
      '진도군',
      '신안군'
    ],
    '전라북도': [
      '전주시',
      '군산시',
      '익산시',
      '정읍시',
      '남원시',
      '김제시',
      '완주군',
      '진안군',
      '무주군',
      '장수군',
      '임실군',
      '순창군',
      '고창군',
      '부안군'
    ],
    '제주특별자치도': ['서귀포시', '제주시'],
    '충청남도': [
      '공주시',
      '보령시',
      '아산시',
      '서산시',
      '논산시',
      '계룡시',
      '당진시',
      '금산군',
      '부여군',
      '서천군',
      '청양군',
      '홍성군',
      '예산군',
      '태안군'
    ],
    '충청북도': [
      '청주시',
      '충주시',
      '제천시',
      '보은군',
      '옥천군',
      '영동군',
      '증평군',
      '진천군',
      '괴산군',
      '음성군',
      '단양군'
    ],
  };

  // 성격 키워드 옵션
  final List<String> _appealOptions = [
    '차분한',
    '쿨한',
    '현실적인',
    '신중한',
    '상냥한',
    '자상한',
    '꼼꼼한',
    '센스있는',
    '창의적인',
    '도도한',
    '열정적인',
    '낙천적인',
    '리더형',
    '유머있는',
    '귀여운',
    '조용한',
    '신뢰적인',
    '사교적인',
    '성실한',
    '느긋한',
    '논리적인',
    '센치한',
    '사고적인'
  ];

  // 어떤 인재를 채용하고 싶나요? 옵션
  final List<String> _personOptions = [
    '성실하고 책임감 있는 사람',
    '스스로 업무를 찾아서 하는 적극적인 사람',
    '변화에 빠르게 적응하는 유연한 사람',
    '소통이 원활하고 협업을 좋아하는 사람',
    '꼼꼼하고 디테일에 강한 사람',
    '고객 중심 사고를 가진 사람',
    '긍정적이고 문제 해결을 즐기는 사람',
    '목표를 향해 집요하게 추진하는 사람',
    '규칙과 프로세스를 잘 지키는 사람',
    '창의적인 아이디어를 제안하는 사람',
    '성장 의지가 강한 사람',
    '팀의 분위기를 좋게 만드는 사람',
  ];

  // 지원자의 어떤 부분에 높은 점수를 주고 싶나요? 옵션
  final List<String> _specialtyOptions = [
    "커뮤니케이션",
    "문제 해결 능력",
    "팀워크/협업",
    "빠른 학습 능력",
    "리더십",
    "시간 관리",
    "멀티태스킹",
    "문서 작성",
    "프레젠테이션/발표",
    "서비스 마인드",
    "외국어 능력",
    "데이터 분석",
    "디자인 툴 활용",
    "SNS·콘텐츠 제작",
    "마케팅 감각",
    "협상·세일즈 스킬",
    "창의적인 아이디어",
    "분석적 사고",
    "통계 해석",
    "스트레스 관리",
    "긍정 마인드",
    "글로벌 이해",
  ];

  // MBTI 설명 맵 (개별 이니셜)
  final Map<String, String> _mbtiDescriptions = {
    'E': '외향형',
    'I': '내향형',
    'S': '감각형',
    'N': '직관형',
    'T': '사고형',
    'F': '감정형',
    'J': '판단형(체계적)',
    'P': '인식형(융통성)',
  };

  // MBTI 조합 설명 맵 (현재 미사용, 향후 확장 가능)
  // ignore: unused_field
  final Map<String, String> _mbtiCombinationDescriptions = {
    'INTJ': '목표를 향해 조용히 전략을 설계하는 완벽주의 전략가',
    'INTP': '호기심으로 세상을 해부하는 논리적 탐구자',
    'ENTJ': '효율과 성과를 위해 움직이는 타고난 리더형 지휘관',
    'ENTP': '토론과 아이디어로 세상을 뒤흔드는 발명가형 혁신가',
    'INFJ': '깊은 통찰로 사람을 이해하는 조용한 상담가',
    'INFP': '마음속 가치에 충실하며 따뜻함을 전하는 이상주의자',
    'ENFJ': '타인을 이끄는 따뜻하고 karisma 있는 조화중재자',
    'ENFP': '열정과 창의력으로 주변을 밝히는 에너지 폭발형 탐험가',
    'ISTJ': '책임감 강하고 체계적으로 움직이는 현실주의 관리자',
    'ISFJ': '세심하고 헌신적으로 주변을 챙기는 수호자',
    'ESTJ': '규율과 조직을 중요시하는 현실적 리더형 관리자',
    'ESFJ': '배려와 화합을 중시하는 따뜻한 조화주의자',
    'ISTP': '문제 해결 중심으로 조용히 움직이는 실전형 장인',
    'ISFP': '자유롭고 온화하며 감성적인 아티스트',
    'ESTP': '순간 판단과 행동력이 뛰어난 모험가형 사업가',
    'ESFP': '사람들 속에서 에너지를 발산하는 천생 엔터테이너',
  };

  // MBTI 한글 이름 맵
  final Map<String, String> _mbtiKoreanNames = {
    'INTJ': '인티제',
    'INTP': '인팁',
    'ENTJ': '엔티제',
    'ENTP': '엔팁',
    'INFJ': '인프제',
    'INFP': '인프피',
    'ENFJ': '엔프제',
    'ENFP': '엔프피',
    'ISTJ': '잇티제',
    'ISFJ': '잇프제',
    'ESTJ': '엣티제',
    'ESFJ': '엣프제',
    'ISTP': '잇티피',
    'ISFP': '잇프피',
    'ESTP': '엣티피',
    'ESFP': '엣프피',
  };

  // 현재 선택 중인 MBTI 조합 생성 (문자열로)
  String get currentMbtiString {
    final energy = _mbtiEnergy == 0 ? 'E' : 'I';
    final perception = _mbtiPerception == 0 ? 'S' : 'N';
    final judgment = _mbtiJudgment == 0 ? 'T' : 'F';
    final planning = _mbtiPlanning == 0 ? 'J' : 'P';
    return energy + perception + judgment + planning;
  }

  // 서버 전송용 MBTI 리스트 (백엔드가 배열을 쉼표로 구분된 문자열로 변환)
  List<String> get mbtiList {
    return selectedMbtiList; // ["INTJ", "ENFP"] -> 백엔드에서 "INTJ,ENFP"로 변환
  }

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedLocations = parseList(keywordData['locations'] ?? []);

      // job_experience 처리: String 또는 List 모두 처리
      final jobExp = keywordData['job_experience'];
      if (jobExp == null) {
        jobExperience = [];
      } else if (jobExp is List) {
        jobExperience = List<String>.from(jobExp);
      } else if (jobExp is String) {
        jobExperience = parseList(jobExp);
      } else {
        jobExperience = [];
      }

      final savedMbti = keywordData['mbti'];
      if (savedMbti != null) {
        if (savedMbti is List) {
          // 리스트 형태로 저장된 경우 (각 MBTI가 4개 문자 배열)
          selectedMbtiList = savedMbti
              .map((mbti) {
                if (mbti is List && mbti.length >= 4) {
                  return mbti.join('');
                } else if (mbti is String && mbti.length == 4) {
                  return mbti;
                }
                return '';
              })
              .where((mbti) => mbti.isNotEmpty)
              .toList()
              .cast<String>();
        } else if (savedMbti is String) {
          // 문자열 형태로 저장된 경우
          if (savedMbti.length == 4) {
            selectedMbtiList = [savedMbti];
          }
        }
      }

      // appeal_status 처리: String 또는 List 모두 처리
      final appealStatus = keywordData['appeal_status'];
      if (appealStatus == null) {
        appealList = [];
      } else if (appealStatus is List) {
        appealList = List<String>.from(appealStatus);
      } else if (appealStatus is String) {
        appealList = parseList(appealStatus);
      } else {
        appealList = [];
      }

      _selectedPerson = parseList(keywordData['self_intro3'] ?? []);
      _selectedSpecialty = parseList(keywordData['specialty'] ?? []);
    });
  }

  List<String> parseList(dynamic raw) {
    try {
      if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e.toString().trim()).toList();
          }
        } catch (_) {
          return raw.split(',').map((e) => e.trim()).toList();
        }
      }

      if (raw is List) {
        return raw
            .expand((item) {
              try {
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
      debugPrint('⚠️ parseList 오류: $e');
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);

    // 수정 모드면 기존 데이터 로드, 아니면 DB에서 복원
    if (widget.isEditMode && widget.existingData != null) {
      setData(widget.existingData!);
    } else {
      _loadDataFromDB();
    }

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
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
    super.dispose();
  }

  void _handleScrollChange() {
    final bool scrolled = _verticalScrollController.hasClients &&
        _verticalScrollController.offset > 10;
    if (scrolled != _isScrolled) {
      if (!mounted) return;
      setState(() {
        _isScrolled = scrolled;
      });
    }
  }

  /// DB에서 데이터 복원
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');
    if (corpId == null || corpId.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/corp-data/all?corpId=$corpId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final data = json['data'];
          if (mounted) {
            setState(() {
              selectedLocations = parseList(data['locations']);
              jobExperience = parseList(data['job_experience']);

              // mbti 처리
              final savedMbti = data['mbti'];
              if (savedMbti != null) {
                if (savedMbti is List) {
                  selectedMbtiList = savedMbti
                      .map((mbti) {
                        if (mbti is List && mbti.length >= 4) {
                          return mbti.join('');
                        } else if (mbti is String && mbti.length == 4) {
                          return mbti;
                        }
                        return '';
                      })
                      .where((mbti) => mbti.isNotEmpty)
                      .toList()
                      .cast<String>();
                } else if (savedMbti is String) {
                  if (savedMbti.length == 4) {
                    selectedMbtiList = [savedMbti];
                  } else if (savedMbti.contains(',')) {
                    selectedMbtiList = savedMbti
                        .split(',')
                        .where((s) => s.length == 4)
                        .toList();
                  }
                }
              }

              appealList = parseList(data['appeal_status']);
              _selectedPerson = parseList(data['self_intro3']);
              _selectedSpecialty = parseList(data['specialty']);

              // 원본 데이터 저장 (중복 저장 방지용)
              _originalLocations = List<String>.from(selectedLocations);
              _originalJobExperience = List<String>.from(jobExperience);
              _originalMbtiList = List<String>.from(selectedMbtiList);
              _originalAppealList = List<String>.from(appealList);
              _originalPerson = List<String>.from(_selectedPerson);
              _originalSpecialty = List<String>.from(_selectedSpecialty);
            });
            debugPrint('📥 DB에서 데이터 복원 완료 (corp_page4)');
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ DB 데이터 로드 실패: $e');
    }
  }

  /// 서버로 데이터 전송
  Future<void> saveCorpKeywordData() async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      debugPrint('⏭️ 최종 저장 - 데이터 변경 없음 스킵 (corp_page4)');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그인이 필요합니다.")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'corpId': corpId};

    if (selectedLocations.isNotEmpty)
      payload['locations'] = selectedLocations.join(',');
    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;
    // self_intro3는 백엔드에서 csvOrNull을 거치지 않으므로 JSON 배열 문자열로 저장됨
    // 하지만 다른 필드들과 일관성을 위해 쉼표로 구분된 문자열로 전송
    if (_selectedPerson.isNotEmpty)
      payload['self_intro3'] = _selectedPerson.join(',');
    if (_selectedSpecialty.isNotEmpty)
      payload['specialty'] = _selectedSpecialty;

    debugPrint('📤 전송할 데이터: $payload');

    try {
      // 근무지 위치는 별도 API로 저장
      if (selectedLocations.isNotEmpty) {
        final locationPayload = {
          'corpId': corpId,
          'locations': selectedLocations.join(','),
        };
        await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input3/saveWorkConditions'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(locationPayload),
        );
      }

      final response = await http.post(
        Uri.parse(
            '${AppConfig.apiBaseUrl}/corp_career_input4/saveCorpKeywordData'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        print("키워드 정보 저장 성공!");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("키워드 정보가 저장되었습니다.")),
        );

        // 저장 성공 후 원본 데이터 업데이트
        _originalLocations = List<String>.from(selectedLocations);
        _originalJobExperience = List<String>.from(jobExperience);
        _originalMbtiList = List<String>.from(selectedMbtiList);
        _originalAppealList = List<String>.from(appealList);
        _originalPerson = List<String>.from(_selectedPerson);
        _originalSpecialty = List<String>.from(_selectedSpecialty);
      } else {
        print("저장 실패: ${response.body}");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장에 실패했습니다.")),
        );
      }
    } catch (e) {
      print("서버 오류 발생: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("서버와의 연결에 실패했습니다.")),
      );
    }
  }

  Map<String, dynamic> getKeywordData() {
    return {
      "locations": selectedLocations,
      "job_experience": jobExperience,
      "mbti": mbtiList,
      "appeal_status": appealList,
      "self_intro3": _selectedPerson,
      "specialty": _selectedSpecialty,
    };
  }

  Future<void> saveKeywordData() async {
    await saveCorpKeywordData();
  }

  // 체크박스 위젯 (애니메이션 포함)
  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    if (!_checkAnimationControllers.containsKey(label)) {
      _checkAnimationControllers[label] = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      );
    }
    final controller = _checkAnimationControllers[label]!;

    if (isSelected && controller.status != AnimationStatus.completed) {
      controller.forward();
    } else if (!isSelected && controller.status != AnimationStatus.dismissed) {
      controller.reverse();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isSelected ? Colors.grey.shade200 : Colors.white,
          border: isSelected
              ? Border.all(
                  color: Colors.grey.shade300,
                  width: 1,
                )
              : null,
          borderRadius: BorderRadius.circular(0.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(24.w, 24.w),
                  painter: CheckmarkPainter(
                    progress: controller.value,
                    color: const Color(0xFFEAB349),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildLocationStep();
      case 1:
        return _buildMbtiStep();
      case 2:
        return _buildAppealStep();
      case 3:
        return _buildPersonStep();
      case 4:
        return _buildSpecialtyStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 한글 초성 추출 함수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);

    // 한글 유니코드 범위: AC00(가) ~ D7A3(힣)
    if (code >= 0xAC00 && code <= 0xD7A3) {
      final initialIndex = (code - 0xAC00) ~/ (21 * 28);
      const initials = [
        'ㄱ',
        'ㄲ',
        'ㄴ',
        'ㄷ',
        'ㄸ',
        'ㄹ',
        'ㅁ',
        'ㅂ',
        'ㅃ',
        'ㅅ',
        'ㅆ',
        'ㅇ',
        'ㅈ',
        'ㅉ',
        'ㅊ',
        'ㅋ',
        'ㅌ',
        'ㅍ',
        'ㅎ'
      ];
      return initials[initialIndex];
    }
    return '';
  }

  // 초성 필터 버튼 위젯
  Widget _buildInitialFilter({
    required List<String> items,
    required String? selectedInitial,
    required Function(String?) onInitialSelected,
  }) {
    // 실제로 존재하는 초성만 추출
    final Set<String> availableInitials = {};
    for (final item in items) {
      final initial = getInitialConsonant(item);
      if (initial.isNotEmpty) {
        availableInitials.add(initial);
      }
    }

    // 초성을 정렬 (ㄱ, ㄴ, ㄷ, ㄹ, ㅁ, ㅂ, ㅅ, ㅇ, ㅈ, ㅊ, ㅋ, ㅌ, ㅍ, ㅎ 순서)
    const initialOrder = [
      'ㄱ',
      'ㄲ',
      'ㄴ',
      'ㄷ',
      'ㄸ',
      'ㄹ',
      'ㅁ',
      'ㅂ',
      'ㅃ',
      'ㅅ',
      'ㅆ',
      'ㅇ',
      'ㅈ',
      'ㅉ',
      'ㅊ',
      'ㅋ',
      'ㅌ',
      'ㅍ',
      'ㅎ'
    ];
    final sortedInitials = availableInitials.toList()
      ..sort((a, b) {
        final indexA = initialOrder.indexOf(a);
        final indexB = initialOrder.indexOf(b);
        if (indexA == -1 && indexB == -1) return a.compareTo(b);
        if (indexA == -1) return 1;
        if (indexB == -1) return -1;
        return indexA.compareTo(indexB);
      });

    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        // 전체 버튼
        GestureDetector(
          onTap: () => onInitialSelected(null),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              '전체',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansKR',
                color: selectedInitial == null
                    ? const Color(0xFFEAB349)
                    : Colors.grey,
              ),
            ),
          ),
        ),
        // 초성 버튼들 (실제로 존재하는 초성만 표시)
        ...sortedInitials.map((initial) {
          final isSelected = selectedInitial == initial;
          return GestureDetector(
            onTap: () => onInitialSelected(isSelected ? null : initial),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                  color: isSelected ? const Color(0xFFEAB349) : Colors.grey,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // 스텝 0: 근무지 위치 선택
  Widget _buildLocationStep() {
    // 대분류 목록 (ㄱ, ㄴ, ㄷ 순서)
    final sortedMainLocations = locationData.keys.toList()..sort();

    // 초성 필터 적용
    final filteredMainLocations = selectedLocationInitial == null
        ? sortedMainLocations
        : sortedMainLocations.where((location) {
            return getInitialConsonant(location) == selectedLocationInitial;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '근무지 위치를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // 선택된 위치 목록 표시
        if (selectedLocations.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedLocations.map((location) {
              return Chip(
                label: Text(
                  location,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: 'NotoSansKR',
                    color: const Color(0xFFEAB349),
                  ),
                ),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: const Color(0xFFEAB349),
                  width: 1.5,
                ),
                deleteIcon: Icon(Icons.close,
                    size: 18.sp, color: const Color(0xFFEAB349)),
                onDeleted: () {
                  setState(() {
                    selectedLocations.remove(location);
                  });
                },
              );
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],

        // 대분류 선택
        Text(
          selectedMainLocation != null
              ? '$selectedMainLocation > 소분류 선택'
              : '대분류',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8.h),

        // 초성 필터 (대분류 선택 중이 아닐 때만 표시)
        if (selectedMainLocation == null) ...[
          _buildInitialFilter(
            items: sortedMainLocations,
            selectedInitial: selectedLocationInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedLocationInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
        ],

        if (selectedMainLocation == null) ...[
          ...filteredMainLocations.map((mainLocation) {
            return _buildCheckboxItem(
              label: mainLocation,
              isSelected: false,
              onTap: () {
                setState(() {
                  selectedMainLocation = mainLocation;
                });
              },
            );
          }),
        ],

        // 소분류 선택
        if (selectedMainLocation != null) ...[
          SizedBox(height: 8.h),
          // 소분류 초성 필터
          _buildInitialFilter(
            items: locationData[selectedMainLocation!] ?? [],
            selectedInitial: selectedSubLocationInitial,
            onInitialSelected: (initial) {
              setState(() {
                selectedSubLocationInitial = initial;
              });
            },
          ),
          SizedBox(height: 16.h),
          // 초성 필터 적용된 소분류 목록
          ...(locationData[selectedMainLocation!] ?? []).where((subLocation) {
            if (selectedSubLocationInitial == null) return true;
            return getInitialConsonant(subLocation) ==
                selectedSubLocationInitial;
          }).map((subLocation) {
            final locationStr = '$selectedMainLocation $subLocation';
            final isSelected = selectedLocations.isNotEmpty &&
                selectedLocations.first == locationStr;
            return _buildCheckboxItem(
              label: subLocation,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    // 선택 해제
                    selectedLocations.clear();
                  } else {
                    // 기존 선택 제거 후 새로 선택 (단일 선택)
                    selectedLocations.clear();
                    selectedLocations.add(locationStr);
                  }
                });
              },
            );
          }),
        ],
      ],
    );
  }

  // MBTI 컬럼 위젯 빌드
  Widget _buildMbtiColumn({
    required String title,
    required List<String> options,
    required int selectedIndex,
    required Function(int) onChanged,
  }) {
    final selectedValue = options[selectedIndex];
    final description = _mbtiDescriptions[selectedValue] ?? '';

    return Expanded(
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              if (selectedIndex > 0) {
                onChanged(selectedIndex - 1);
              }
            },
            child: Icon(
              Icons.keyboard_arrow_up,
              size: 20.sp,
              color: selectedIndex > 0 ? const Color(0xFFEAB349) : Colors.grey,
            ),
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onVerticalDragUpdate: (details) {},
            onVerticalDragEnd: (details) {
              if (details.primaryVelocity != null) {
                if (details.primaryVelocity! < -500 &&
                    selectedIndex < options.length - 1) {
                  onChanged(selectedIndex + 1);
                } else if (details.primaryVelocity! > 500 &&
                    selectedIndex > 0) {
                  onChanged(selectedIndex - 1);
                }
              }
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    selectedValue,
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onTap: () {
              if (selectedIndex < options.length - 1) {
                onChanged(selectedIndex + 1);
              }
            },
            child: Icon(
              Icons.keyboard_arrow_down,
              size: 20.sp,
              color: selectedIndex < options.length - 1
                  ? const Color(0xFFEAB349)
                  : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // MBTI 조합 프레임 위젯 (작은 크기)
  Widget _buildMbtiCombinationCard(String mbti) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: const Color(0xFFEAB349),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mbti,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'NotoSansKR',
              color: const Color(0xFFEAB349),
            ),
          ),
          SizedBox(width: 4.w),
          Text(
            _mbtiKoreanNames[mbti] ?? '',
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
              color: Colors.grey,
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () {
              setState(() {
                selectedMbtiList.remove(mbti);
              });
            },
            child: Icon(
              Icons.close,
              size: 18.sp,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // 스텝 1: MBTI 선택
  Widget _buildMbtiStep() {
    final currentMbti = currentMbtiString;
    final canAdd =
        selectedMbtiList.length < 3 && !selectedMbtiList.contains(currentMbti);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MBTI를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // 선택된 MBTI 조합 프레임들 (작은 크기)
        if (selectedMbtiList.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: selectedMbtiList.map((mbti) {
              return _buildMbtiCombinationCard(mbti);
            }).toList(),
          ),
          SizedBox(height: 20.h),
        ],

        // MBTI 컨트롤 프레임
        Row(
          children: [
            _buildMbtiColumn(
              title: '에너지 방향',
              options: ['E', 'I'],
              selectedIndex: _mbtiEnergy,
              onChanged: (index) {
                setState(() {
                  _mbtiEnergy = index;
                });
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '인식',
              options: ['S', 'N'],
              selectedIndex: _mbtiPerception,
              onChanged: (index) {
                setState(() {
                  _mbtiPerception = index;
                });
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '판단',
              options: ['T', 'F'],
              selectedIndex: _mbtiJudgment,
              onChanged: (index) {
                setState(() {
                  _mbtiJudgment = index;
                });
              },
            ),
            SizedBox(width: 8.w),
            _buildMbtiColumn(
              title: '계획성',
              options: ['J', 'P'],
              selectedIndex: _mbtiPlanning,
              onChanged: (index) {
                setState(() {
                  _mbtiPlanning = index;
                });
              },
            ),
          ],
        ),

        // 추가 버튼 (MBTI 컨트롤 프레임 밑에 배치)
        SizedBox(height: 20.h),
        SizedBox(
          width: double.infinity,
          height: 48.h,
          child: ElevatedButton(
            onPressed: canAdd
                ? () {
                    setState(() {
                      if (selectedMbtiList.length < 3 &&
                          !selectedMbtiList.contains(currentMbti)) {
                        selectedMbtiList.add(currentMbti);
                      } else if (selectedMbtiList.length >= 3) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('최대 3개까지 추가 가능합니다.')),
                        );
                      } else if (selectedMbtiList.contains(currentMbti)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('이미 추가된 MBTI입니다.')),
                        );
                      }
                    });
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  canAdd ? const Color(0xFFEAB349) : Colors.grey.shade300,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              '추가',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansKR',
                color: canAdd ? Colors.white : Colors.grey,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 스텝 2: 성격 선택
  Widget _buildAppealStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '성격 키워드를 선택해주세요! (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._appealOptions.map((appeal) {
          final isSelected = appealList.contains(appeal);
          return _buildCheckboxItem(
            label: appeal,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  appealList.remove(appeal);
                } else {
                  if (appealList.length < 3) {
                    appealList.add(appeal);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 3: 어떤 인재를 채용하고 싶나요?
  Widget _buildPersonStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '어떤 인재를 채용하고 싶나요? (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._personOptions.map((person) {
          final isSelected = _selectedPerson.contains(person);
          return _buildCheckboxItem(
            label: person,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedPerson.remove(person);
                } else {
                  if (_selectedPerson.length < 3) {
                    _selectedPerson.add(person);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 스텝 4: 지원자의 어떤 부분에 높은 점수를 주고 싶나요?
  Widget _buildSpecialtyStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '지원자의 어떤 부분에 높은 점수를 주고 싶나요? (최대 3개)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        ..._specialtyOptions.map((specialty) {
          final isSelected = _selectedSpecialty.contains(specialty);
          return _buildCheckboxItem(
            label: specialty,
            isSelected: isSelected,
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedSpecialty.remove(specialty);
                } else {
                  if (_selectedSpecialty.length < 3) {
                    _selectedSpecialty.add(specialty);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                    );
                  }
                }
              });
            },
          );
        }),
      ],
    );
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        // 근무지 위치: 1개만 선택되어 있으면 활성화
        return selectedLocations.length == 1;
      case 1:
        return selectedMbtiList.isNotEmpty; // 최소 1개 이상 선택되어야 함
      case 2:
        return appealList.isNotEmpty;
      case 3:
        return _selectedPerson.isNotEmpty;
      case 4:
        return _selectedSpecialty.isNotEmpty;
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

    // 소분류 선택 중이면 대분류 초기화하고 다음 스텝으로
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // 소분류 초성 필터 초기화
      });
    }

    if (stepIndex < 4) {
      setState(() {
        stepIndex++;
      });

      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  /// 각 단계에서 현재 데이터를 DB에 부분 저장
  Future<void> _saveCurrentStepData() async {
    // 데이터가 변경되지 않았으면 저장 스킵
    if (!_hasDataChanged) {
      debugPrint('⏭️ 데이터 변경 없음 - 저장 스킵 (corp_page4)');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null || corpId.isEmpty) {
      debugPrint('⚠️ corpId가 없어서 저장 스킵');
      return;
    }

    try {
      final Map<String, dynamic> payload = {'corpId': corpId};

      // locations (근무지 위치)
      if (selectedLocations.isNotEmpty) {
        payload['locations'] = selectedLocations;
      }
      // mbti
      if (selectedMbtiList.isNotEmpty) {
        payload['mbti'] = selectedMbtiList;
      }
      // appeal_status (성격 키워드)
      if (appealList.isNotEmpty) {
        payload['appeal_status'] = appealList;
      }
      // self_intro3 (인재상)
      if (_selectedPerson.isNotEmpty) {
        payload['self_intro3'] = _selectedPerson;
      }
      // specialty (평가 가치)
      if (_selectedSpecialty.isNotEmpty) {
        payload['specialty'] = _selectedSpecialty;
      }

      if (payload.length > 1) {
        final res = await http.post(
          Uri.parse(
              '${AppConfig.apiBaseUrl}/corp_career_input4/saveCorpKeywordData'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );
        debugPrint('📤 키워드 단계별 저장: $payload');
        debugPrint('📥 응답: ${res.statusCode}');

        // 저장 성공 후 원본 데이터 업데이트
        if (res.statusCode == 200) {
          _originalLocations = List<String>.from(selectedLocations);
          _originalJobExperience = List<String>.from(jobExperience);
          _originalMbtiList = List<String>.from(selectedMbtiList);
          _originalAppealList = List<String>.from(appealList);
          _originalPerson = List<String>.from(_selectedPerson);
          _originalSpecialty = List<String>.from(_selectedSpecialty);
        }
      }

      debugPrint('✅ 단계별 저장 완료');
    } catch (e) {
      debugPrint('❌ 단계별 저장 오류: $e');
    }
  }

  // 이전 스텝으로 이동
  void _previousStep() async {
    // 소분류 선택 중이면 대분류로 이동 (체크 해제)
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // 소분류 초성 필터 초기화
      });
      return;
    }

    if (stepIndex > 0) {
      setState(() {
        stepIndex--;
      });

      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } else {
      if (widget.isEditMode) {
        // 수정 모드면 프로필로 이동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString(
              'corp_career_input_progress_$corpId', 'corp_3_2');
          debugPrint('📍 진행 상태 되돌림: corp_3_2');
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => CorpCareerInputTarget2(),
            ),
          );
        }
      }
    }
  }

  // 하단 버튼
  Widget _buildBottomButton() {
    final isLastStep = stepIndex == 4;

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
                  onPressed: _isSaving ? null : _previousStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    (stepIndex > 0 ||
                            (stepIndex == 0 && selectedMainLocation != null))
                        ? "이전"
                        : "뒤로",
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
                  onPressed: _isSaving || !_isNextButtonEnabled
                      ? null
                      : (isLastStep
                          ? () async {
                              if (_isSaving) return;
                              setState(() {
                                _isSaving = true;
                              });

                              await saveCorpKeywordData();

                              // ✅ 경력 입력 진행 상태 저장 (수정 모드가 아닐 때만)
                              if (!widget.isEditMode) {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_4_2');
                                  debugPrint('📍 진행 상태 저장: corp_4_2');
                                }
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                if (widget.isEditMode) {
                                  // 수정 모드면 프로필로 이동
                                  Navigator.of(context).pop(true);
                                } else {
                                  // 체크포인트 팝업 표시
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  final corpId = prefs.getString('corpId');

                                  showCheckPointPopupWithButtons(
                                    context,
                                    userId: corpId ?? '',
                                    title: '매칭에 큰! 도움이 되는 추가 정보를 입력하시겠어요?',
                                    yesButtonText: '네!',
                                    onNoTap: () async {
                                      // 아니요 버튼: 진행 상태 삭제 후 홈으로 이동
                                      final prefs =
                                          await SharedPreferences.getInstance();
                                      final corpId = prefs.getString('corpId');
                                      if (corpId != null && corpId.isNotEmpty) {
                                        await prefs.remove(
                                            'corp_career_input_progress_$corpId');
                                        debugPrint(
                                            '🗑️ [완료] 기업 경력 입력 진행 상태 삭제');
                                      }

                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (_) => MatchCardAllListCorp(
                                            title: "데일리",
                                            corpId: corpId ?? '',
                                          ),
                                        ),
                                      );
                                    },
                                    onYesTap: () {
                                      // 네! 버튼: 다음 페이지로 이동
                                      Navigator.of(context)
                                          .push(_createCardRoute());
                                    },
                                  );
                                }
                              }
                            }
                          : _nextStep),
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
                          child: Lottie.asset(
                            'assets/lottie/loading_ui.json',
                            fit: BoxFit.contain,
                          ),
                        )
                      : Text(
                          isLastStep ? "저장" : "다음",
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
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;
    final double navHeight =
        dynamicTopPadding + 50.h; // dynamicTopPadding + title area

    // 하단 버튼 높이 계산 (SafeArea 포함)
    final double bottomButtonHeight =
        52.h + 32.r + media.viewPadding.bottom; // 버튼 높이 + padding + SafeArea

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 상단 콘텐츠 영역 (하단 버튼 높이만큼 bottom padding 추가)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomButtonHeight),
              child: Column(
                children: [
                  SizedBox(height: navHeight),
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
                            "근무지 위치·지원자 경험·MBTI·성격 정보",
                            style: TextStyle(
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          SizedBox(height: 12.h),
                          _buildStepContent(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 그라데이션 오버레이 (스크롤 시에만 표시)
          if (_isScrolled)
            Positioned(
              top: navHeight,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFEAB349).withOpacity(0.15),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 네비게이션 바 (최상단에 덮어씌우기)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '기업 정보 등록',
              isScrolled: false, // 내부 그라데이션 비활성화 (별도 그라데이션 오버레이 사용)
              onBack: null, // 헤더의 뒤로 버튼 제거
              currentStep: 8,
              totalSteps: 9,
            ),
          ),

          // 하단 버튼 (고정)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomButton(),
          ),
        ],
      ),
    );
  }

  Route _createCardRoute() {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const corpCareerbasicState(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // 왼쪽에서 오른쪽으로 슬라이드
        final offsetAnimation = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ));

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }
}

// 체크마크 그리기 Painter
class CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  CheckmarkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final width = size.width;
    final height = size.height;

    final checkPath = Path();
    checkPath.moveTo(width * 0.2, height * 0.5);
    checkPath.lineTo(width * 0.45, height * 0.75);
    checkPath.lineTo(width * 0.8, height * 0.25);

    final metrics = checkPath.computeMetrics().first;
    final totalLength = metrics.length;
    final animatedLength = totalLength * progress;

    final animatedPath = Path();
    final extractPath = metrics.extractPath(0, animatedLength);
    animatedPath.addPath(extractPath, Offset.zero);

    canvas.drawPath(animatedPath, paint);
  }

  @override
  bool shouldRepaint(CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
