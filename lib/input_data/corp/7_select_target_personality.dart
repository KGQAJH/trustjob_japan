import 'package:flutter/material.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import '5_select_job_opening_info.dart'; // ??전 ??이지
import '6_select_target_type.dart';
import '8_select_target_additional_data_etc.dart'; // ??음 ??이지
import '../../input_data/user/99_check_point.dart'; // 체크??인????업
import '../../maching_card/corp/match_card_all_list_corp.dart'; // ????면
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart'; // ?? Lottie ??니메이??
import 'package:trustjob/config/app_config.dart'; // ????경 ??정 import

class CorpCareerInputKeyWord extends StatefulWidget {
  final bool isEditMode; // ??정 모드 ????
  final Map<String, dynamic>? existingData; // 기존 ??이??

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
  // ??텝 관??
  int stepIndex =
      0; // 0: 근무지 ??치, 1: MBTI, 2: ??격, 3: ??떤 ??재??채용??고 ??나??, 4: 지??자????떤 부분에 ???? ??수??주고 ??나??

  // 근무지 ??치 관??
  List<String> selectedLocations = []; // ??택??근무지 ??치 목록
  String? selectedMainLocation; // ??택????분류
  String? selectedLocationInitial; // ??택??초성 ??터 (근무지 ??치 ??분류)
  String? selectedSubLocationInitial; // ??택??초성 ??터 (근무지 ??치 ??분??

  List<String> jobExperience = []; // ??직??관??경험 (??업??서 ??정)
  List<String> appealList = []; // ??필 ??워??
  List<String> selectedMbtiList = []; // ??택??MBTI 조합 리스??(최?? 3??
  List<String> _selectedPerson = []; // ??떤 ??재??채용??고 ??나?? (최?? 3??
  List<String> _selectedSpecialty = []; // 지??자????떤 부분에 ???? ??수??주고 ??나?? (최?? 3??
  bool _isSaving = false;

  // 중복 ????방??????한 ??본 ??이??????
  List<String> _originalLocations = [];
  List<String> _originalJobExperience = [];
  List<String> _originalMbtiList = [];
  List<String> _originalAppealList = [];
  List<String> _originalPerson = [];
  List<String> _originalSpecialty = [];

  // ??이??변?????? ??인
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

  // MBTI ??택 ??태 (??컬럼별로 0 ??는 1) - ??재 ??택 중인 MBTI
  int _mbtiEnergy = 0; // 0: E, 1: I
  int _mbtiPerception = 0; // 0: S, 1: N
  int _mbtiJudgment = 0; // 0: T, 1: F
  int _mbtiPlanning = 0; // 0: J, 1: P

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크박스 ??니메이??컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};

  // 근무지 ??치 ??이??(3_select_target_info.dart??서 가??옴)
  final Map<String, List<String>> locationData = {
    '강원??: [
      '강릉??,
      '춘천??,
      '철원??,
      '??천??,
      '??성??,
      '??창??,
      '??주??,
      '??천??,
      '??구??,
      '??초??,
      '??제??,
      '??양??,
      '??해??,
      '??월??,
      '??백??,
      '??척??,
      '??선??
    ],
    '경기??: [
      '고양??,
      '??양주시',
      '부천시',
      '??남??(분당/??교)',
      '??원??,
      '??흥??,
      '??산??,
      '??양??,
      '??인??,
      '??정부??,
      '??택??,
      '??남??,
      '??성??,
      '구리??,
      '광명??,
      '군포??,
      '김??시',
      '과천??,
      '??성??,
      '??주??,
      '??왕??,
      '??주??,
      '??산??,
      '??천??,
      '??주??,
      '??천??,
      '광주??경기)',
      '??평??,
      '가??군',
      '??두천시',
      '??천??
    ],
    '경상??도': [
      '김??시',
      '진주??,
      '창원??,
      '??영??,
      '??천??,
      '거제??,
      '밀??시',
      '??산??,
      '??령??,
      '??천??,
      '??안??,
      '창녕??,
      '고성??,
      '??해??,
      '??동??,
      '??청??,
      '??양??,
      '거창??
    ],
    '경상북도': [
      '경산??,
      '구????,
      '??항??,
      '경주??,
      '김천시',
      '??동??,
      '??주??,
      '??천??,
      '??주??,
      '문경??,
      '??성??,
      '??????,
      '??양??,
      '??덕??,
      '??????,
      '고령??,
      '??주??,
      '칠곡??,
      '??천??,
      '봉화??,
      '??진??,
      '??릉??
    ],
    '광주광역??: ['??구', '북구', '??구', '광산??, '??구'],
    '??구광????': ['??구', '??서??, '??성??, '중구', '??성??, '북구', '??구', '??구'],
    '????광????': ['??구', '??성??, '중구', '??구', '????구'],
    '부??광????': [
      '??구',
      '북구',
      '금정??,
      '??운????,
      '??구',
      '??래??,
      '부??진??,
      '??구',
      '??도??,
      '??제??,
      '??상??,
      '??하??,
      '중구',
      '기장??
    ],
    '??울??별??: [
      '강남??,
      '강동??,
      '강북??,
      '강서??,
      '관??구',
      '광진??,
      '구로??,
      '금천??,
      '??원??,
      '??봉??,
      '????문구',
      '??작??,
      '마포??,
      '????문구',
      '??초??,
      '??동??,
      '??북??,
      '??파??,
      '??천??,
      '??등??구',
      '??산??,
      '????구',
      '종로??,
      '중구',
      '중랑??
    ],
    '??종??별??치??: ['??체'],
    '??산광역??: ['??구', '중구', '??구', '북구', '??주??],
    '??천광역??: ['??동??, '부??구', '계양??, '미추????, '??구', '??구', '강화??, '??진??, '??수??],
    '??라??도': [
      '목포??,
      '??천??,
      '??수??,
      '??주??,
      '광양??,
      '??양??,
      '곡성??,
      '구????,
      '고흥??,
      '보성??,
      '??순??,
      '??흥??,
      '강진??,
      '??남??,
      '??암??,
      '무안??,
      '??평??,
      '??광??,
      '??성??,
      '??도??,
      '진도??,
      '??안??
    ],
    '??라북도': [
      '??주??,
      '군산??,
      '??산??,
      '??읍??,
      '??원??,
      '김??시',
      '??주??,
      '진안??,
      '무주??,
      '??수??,
      '??실??,
      '??창??,
      '고창??,
      '부??군'
    ],
    '??주??별??치??: ['??????시', '??주??],
    '충청??도': [
      '공주??,
      '보령??,
      '??산??,
      '??산??,
      '??산??,
      '계룡??,
      '??진??,
      '금산??,
      '부??군',
      '??천??,
      '??????,
      '??성??,
      '??산??,
      '??안??
    ],
    '충청북도': [
      '??????,
      '충주??,
      '??천??,
      '보????,
      '??천??,
      '??동??,
      '증평??,
      '진천??,
      '괴산??,
      '??성??,
      '??양??
    ],
  };

  // ??격 ??워????션
  final List<String> _appealOptions = [
    '차분??,
    '쿨한',
    '??실??인',
    '??중??,
    '??냥??,
    '??상??,
    '꼼꼼??,
    '??스??는',
    '창의??인',
    '??도??,
    '??정??인',
    '??천??인',
    '리더??,
    '??머??는',
    '귀??운',
    '조용??,
    '??뢰??인',
    '??교??인',
    '??실??,
    '??긋??,
    '??리??인',
    '??치??,
    '??고??인'
  ];

  // ??떤 ??재??채용??고 ??나?? ??션
  final List<String> _personOptions = [
    '??실??고 책임????는 ??람',
    '??스????무??찾아????는 ??극??인 ??람',
    '변??에 빠르????응??는 ??연????람',
    '??통????활??고 ??업??좋아??는 ??람',
    '꼼꼼??고 ??테??에 강한 ??람',
    '고객 중심 ??고??가????람',
    '긍정??이??문제 ??결??즐기????람',
    '목표????해 집요??게 추진??는 ??람',
    '규칙????로??스????지??는 ??람',
    '창의??인 ??이??어????안??는 ??람',
    '??장 ????가 강한 ??람',
    '????분위기?? 좋게 만드????람',
  ];

  // 지??자????떤 부분에 ???? ??수??주고 ??나?? ??션
  final List<String> _specialtyOptions = [
    "커????????션",
    "문제 ??결 ??력",
    "????크/??업",
    "빠른 ??습 ??력",
    "리더??,
    "??간 관??,
    "멀??태??킹",
    "문서 ??성",
    "??레??테??션/발표",
    "??비??마인??,
    "??국????력",
    "??이??분석",
    "??자??????용",
    "SNS·콘텐????작",
    "마????감각",
    "??상·??일????킬",
    "창의??인 ??이??어",
    "분석????고",
    "??계 ??석",
    "??트??스 관??,
    "긍정 마인??,
    "글로벌 ??해",
  ];

  // MBTI ??명 ??(개별 ??니??
  final Map<String, String> _mbtiDescriptions = {
    'E': '??향??,
    'I': '??향??,
    'S': '감각??,
    'N': '직????,
    'T': '??고??,
    'F': '감정??,
    'J': '??단??체계??',
    'P': '??식????통??',
  };

  // MBTI 조합 ??명 ??(??재 미사?? ??후 ??장 가??
  // ignore: unused_field
  final Map<String, String> _mbtiCombinationDescriptions = {
    'INTJ': '목표????해 조용????략????계??는 ??벽주의 ??략가',
    'INTP': '??기??으????상????????는 ??리????구??,
    'ENTJ': '??율????과????해 ??직이????고난 리더??지????',
    'ENTP': '??론????이??어????상????흔??는 발명가????신가',
    'INFJ': '깊?? ??찰????람????해??는 조용????담가',
    'INFP': '마음??가치에 충실??며 ??뜻??을 ??하????상주의??,
    'ENFJ': '????을 ??끄????뜻??고 karisma ??는 조화중재??,
    'ENFP': '??정??창의??으??주????밝히????너지 ????????험가',
    'ISTJ': '책임??강하??체계??으????직이????실주의 관리자',
    'ISFJ': '??심??고 ??신??으??주????챙기????호??,
    'ESTJ': '규율??조직??중요??하????실??리더??관리자',
    'ESFJ': '배려?? ??합??중시??는 ??뜻??조화주의??,
    'ISTP': '문제 ??결 중심??로 조용????직이????전????인',
    'ISFP': '??유???? ??화??며 감성??인 ??티??트',
    'ESTP': '??간 ??단????동??이 ??어??모험가????업가',
    'ESFP': '??람????에????너지??발산??는 천생 ??터??이??,
  };

  // MBTI ???? ??름 ??
  final Map<String, String> _mbtiKoreanNames = {
    'INTJ': '??티??,
    'INTP': '??팁',
    'ENTJ': '??티??,
    'ENTP': '??팁',
    'INFJ': '??프??,
    'INFP': '??프??,
    'ENFJ': '??프??,
    'ENFP': '??프??,
    'ISTJ': '??티??,
    'ISFJ': '??프??,
    'ESTJ': '??티??,
    'ESFJ': '??프??,
    'ISTP': '??티??,
    'ISFP': '??프??,
    'ESTP': '??티??,
    'ESFP': '??프??,
  };

  // ??재 ??택 중인 MBTI 조합 ??성 (문자??로)
  String get currentMbtiString {
    final energy = _mbtiEnergy == 0 ? 'E' : 'I';
    final perception = _mbtiPerception == 0 ? 'S' : 'N';
    final judgment = _mbtiJudgment == 0 ? 'T' : 'F';
    final planning = _mbtiPlanning == 0 ? 'J' : 'P';
    return energy + perception + judgment + planning;
  }

  // ??버 ??송??MBTI 리스??(백엔???? 배열????표??구분??문자??로 변??
  List<String> get mbtiList {
    return selectedMbtiList; // ["INTJ", "ENFP"] -> 백엔??에??"INTJ,ENFP"??변??
  }

  void setData(Map<String, dynamic> keywordData) {
    setState(() {
      selectedLocations = parseList(keywordData['locations'] ?? []);

      // job_experience 처리: String ??는 List 모두 처리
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
          // 리스????태??????된 경우 (??MBTI가 4??문자 배열)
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
          // 문자????태??????된 경우
          if (savedMbti.length == 4) {
            selectedMbtiList = [savedMbti];
          }
        }
      }

      // appeal_status 처리: String ??는 List 모두 처리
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
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _verticalScrollController.addListener(_handleScrollChange);

    // ??정 모드??기존 ??이??로드, ??니??DB??서 복원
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

  /// DB??서 ??이??복원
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

              // ??본 ??이??????(중복 ????방????
              _originalLocations = List<String>.from(selectedLocations);
              _originalJobExperience = List<String>.from(jobExperience);
              _originalMbtiList = List<String>.from(selectedMbtiList);
              _originalAppealList = List<String>.from(appealList);
              _originalPerson = List<String>.from(_selectedPerson);
              _originalSpecialty = List<String>.from(_selectedSpecialty);
            });
          }
        }
      }
    } catch (e) {
    }
  }

  /// ??버????이????송
  Future<void> saveCorpKeywordData() async {
    // ??이???? 변경되지 ??았??면 ??????킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("로그??이 ??요??니??")),
      );
      return;
    }

    final Map<String, dynamic> payload = {'corpId': corpId};

    if (selectedLocations.isNotEmpty)
      payload['locations'] = selectedLocations.join(',');
    if (jobExperience.isNotEmpty) payload['job_experience'] = jobExperience;
    if (mbtiList.isNotEmpty) payload['mbti'] = mbtiList;
    if (appealList.isNotEmpty) payload['appeal_status'] = appealList;
    // self_intro3??백엔??에??csvOrNull??거치지 ??으므??JSON 배열 문자??로 ????됨
    // ????????른 ??드??과 ??????을 ??해 ??표??구분??문자??로 ??송
    if (_selectedPerson.isNotEmpty)
      payload['self_intro3'] = _selectedPerson.join(',');
    if (_selectedSpecialty.isNotEmpty)
      payload['specialty'] = _selectedSpecialty;
    try {
      // 근무지 ??치??별도 API??????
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("??워????보가 ????되??습??다.")),
        );

        // ??????공 ????본 ??이????데??트
        _originalLocations = List<String>.from(selectedLocations);
        _originalJobExperience = List<String>.from(jobExperience);
        _originalMbtiList = List<String>.from(selectedMbtiList);
        _originalAppealList = List<String>.from(appealList);
        _originalPerson = List<String>.from(_selectedPerson);
        _originalSpecialty = List<String>.from(_selectedSpecialty);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("????에 ??패??습??다.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("??버??????결????패??습??다.")),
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

  // 체크박스 ??젯 (??니메이????함)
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

  // ??텝??컨텐??빌드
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

  // ???? 초성 추출 ??수
  String getInitialConsonant(String text) {
    if (text.isEmpty) return '';
    final firstChar = text[0];
    final code = firstChar.codeUnitAt(0);

    // ???? ??니코드 범위: AC00(가) ~ D7A3(??
    if (code >= 0xAC00 && code <= 0xD7A3) {
      final initialIndex = (code - 0xAC00) ~/ (21 * 28);
      const initials = [
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??,
        '??
      ];
      return initials[initialIndex];
    }
    return '';
  }

  // 초성 ??터 버튼 ??젯
  Widget _buildInitialFilter({
    required List<String> items,
    required String? selectedInitial,
    required Function(String?) onInitialSelected,
  }) {
    // ??제??존재??는 초성??추출
    final Set<String> availableInitials = {};
    for (final item in items) {
      final initial = getInitialConsonant(item);
      if (initial.isNotEmpty) {
        availableInitials.add(initial);
      }
    }

    // 초성????렬 (?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ????서)
    const initialOrder = [
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??,
      '??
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
        // ??체 버튼
        GestureDetector(
          onTap: () => onInitialSelected(null),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              '??체',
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
        // 초성 버튼??(??제??존재??는 초성????시)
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

  // ??텝 0: 근무지 ??치 ??택
  Widget _buildLocationStep() {
    // ??분류 목록 (?? ?? ????서)
    final sortedMainLocations = locationData.keys.toList()..sort();

    // 초성 ??터 ??용
    final filteredMainLocations = selectedLocationInitial == null
        ? sortedMainLocations
        : sortedMainLocations.where((location) {
            return getInitialConsonant(location) == selectedLocationInitial;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '근무지 ??치????택??주??요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // ??택????치 목록 ??시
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

        // ??분류 ??택
        Text(
          selectedMainLocation != null
              ? '$selectedMainLocation > ??분????택'
              : '??분류',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8.h),

        // 초성 ??터 (??분류 ??택 중이 ??닐 ??만 ??시)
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

        // ??분????택
        if (selectedMainLocation != null) ...[
          SizedBox(height: 8.h),
          // ??분??초성 ??터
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
          // 초성 ??터 ??용????분??목록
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
                    // ??택 ??제
                    selectedLocations.clear();
                  } else {
                    // 기존 ??택 ??거 ????로 ??택 (??일 ??택)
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

  // MBTI 컬럼 ??젯 빌드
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

  // MBTI 조합 ??레????젯 (???? ??기)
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

  // ??텝 1: MBTI ??택
  Widget _buildMbtiStep() {
    final currentMbti = currentMbtiString;
    final canAdd =
        selectedMbtiList.length < 3 && !selectedMbtiList.contains(currentMbti);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MBTI????택??주??요! (최?? 3??',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),

        // ??택??MBTI 조합 ??레??들 (???? ??기)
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

        // MBTI 컨트????레??
        Row(
          children: [
            _buildMbtiColumn(
              title: '??너지 방향',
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
              title: '??식',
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
              title: '??단',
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
              title: '계획??,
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

        // 추?? 버튼 (MBTI 컨트????레??밑에 배치)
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
                          const SnackBar(content: Text('최?? 3개까지 추?? 가??합??다.')),
                        );
                      } else if (selectedMbtiList.contains(currentMbti)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('???? 추????MBTI??니??')),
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
              '추??',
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

  // ??텝 2: ??격 ??택
  Widget _buildAppealStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '??격 ??워???? ??택??주??요! (최?? 3??',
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
                      const SnackBar(content: Text('최?? 3개까지 ??택 가??합??다.')),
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

  // ??텝 3: ??떤 ??재??채용??고 ??나??
  Widget _buildPersonStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '??떤 ??재??채용??고 ??나?? (최?? 3??',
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
                      const SnackBar(content: Text('최?? 3개까지 ??택 가??합??다.')),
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

  // ??텝 4: 지??자????떤 부분에 ???? ??수??주고 ??나??
  Widget _buildSpecialtyStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '지??자????떤 부분에 ???? ??수??주고 ??나?? (최?? 3??',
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
                      const SnackBar(content: Text('최?? 3개까지 ??택 가??합??다.')),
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

  // ??음 버튼 ??성??????
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        // 근무지 ??치: 1개만 ??택??어 ??으????성??
        return selectedLocations.length == 1;
      case 1:
        return selectedMbtiList.isNotEmpty; // 최소 1????상 ??택??어????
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

  // ??음 ??텝??로 ??동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ??????계??서 DB??????
    await _saveCurrentStepData();

    // ??분????택 중이????분류 초기??하????음 ??텝??로
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // ??분??초성 ??터 초기??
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

  /// ????계??서 ??재 ??이???? DB??부??????
  Future<void> _saveCurrentStepData() async {
    // ??이???? 변경되지 ??았??면 ??????킵
    if (!_hasDataChanged) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final corpId = prefs.getString('corpId');

    if (corpId == null || corpId.isEmpty) {
      return;
    }

    try {
      final Map<String, dynamic> payload = {'corpId': corpId};

      // locations (근무지 ??치)
      if (selectedLocations.isNotEmpty) {
        payload['locations'] = selectedLocations;
      }
      // mbti
      if (selectedMbtiList.isNotEmpty) {
        payload['mbti'] = selectedMbtiList;
      }
      // appeal_status (??격 ??워??
      if (appealList.isNotEmpty) {
        payload['appeal_status'] = appealList;
      }
      // self_intro3 (??재??
      if (_selectedPerson.isNotEmpty) {
        payload['self_intro3'] = _selectedPerson;
      }
      // specialty (???? 가??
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
        // ??????공 ????본 ??이????데??트
        if (res.statusCode == 200) {
          _originalLocations = List<String>.from(selectedLocations);
          _originalJobExperience = List<String>.from(jobExperience);
          _originalMbtiList = List<String>.from(selectedMbtiList);
          _originalAppealList = List<String>.from(appealList);
          _originalPerson = List<String>.from(_selectedPerson);
          _originalSpecialty = List<String>.from(_selectedSpecialty);
        }
      }
    } catch (e) {
    }
  }

  // ??전 ??텝??로 ??동
  void _previousStep() async {
    // ??분????택 중이????분류????동 (체크 ??제)
    if (stepIndex == 0 && selectedMainLocation != null) {
      setState(() {
        selectedMainLocation = null;
        selectedSubLocationInitial = null; // ??분??초성 ??터 초기??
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
        // ??정 모드????로??로 ??동
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        final corpId = prefs.getString('corpId');
        if (corpId != null && corpId.isNotEmpty) {
          await prefs.setString(
              'corp_career_input_progress_$corpId', 'corp_3_2');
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

  // ??단 버튼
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
                        ? "??전"
                        : "??로",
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

                              // ??경력 ??력 진행 ??태 ????(??정 모드가 ??닐 ??만)
                              if (!widget.isEditMode) {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                final corpId = prefs.getString('corpId');
                                if (corpId != null && corpId.isNotEmpty) {
                                  await prefs.setString(
                                      'corp_career_input_progress_$corpId',
                                      'corp_4_2');
                                }
                              }

                              setState(() {
                                _isSaving = false;
                              });

                              if (mounted) {
                                if (widget.isEditMode) {
                                  // ??정 모드????로??로 ??동
                                  Navigator.of(context).pop(true);
                                } else {
                                  // 체크??인????업 ??시
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  final corpId = prefs.getString('corpId');

                                  showCheckPointPopupWithButtons(
                                    context,
                                    userId: corpId ?? '',
                                    title: '매칭???? ????????는 추?? ??보????력??시겠어??',
                                    yesButtonText: '??',
                                    onNoTap: () async {
                                      // ??니??버튼: 진행 ??태 ???? ????으????동
                                      final prefs =
                                          await SharedPreferences.getInstance();
                                      final corpId = prefs.getString('corpId');
                                      if (corpId != null && corpId.isNotEmpty) {
                                        await prefs.remove(
                                            'corp_career_input_progress_$corpId');
                                      }

                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (_) => MatchCardAllListCorp(
                                            title: "??일??,
                                            corpId: corpId ?? '',
                                          ),
                                        ),
                                      );
                                    },
                                    onYesTap: () {
                                      // ?? 버튼: ??음 ??이지????동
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
                          isLastStep ? "???? : "??음",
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

    // ??단 버튼 ??이 계산 (SafeArea ??함)
    final double bottomButtonHeight =
        52.h + 32.r + media.viewPadding.bottom; // 버튼 ??이 + padding + SafeArea

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ??단 콘텐????역 (??단 버튼 ??이만큼 bottom padding 추??)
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
                            "근무지 ??치·지??자 경험·MBTI·??격 ??보",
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

          // 그라??이????버??이 (??크????에????시)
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

          // ??비게이????(최상??에 ??????우??
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopNavigationBarNomalForm(
              title: '기업 ??보 ??록',
              isScrolled: false, // ???? 그라??이??비활??화 (별도 그라??이????버??이 ??용)
              onBack: null, // ??더????로 버튼 ??거
              currentStep: 8,
              totalSteps: 9,
            ),
          ),

          // ??단 버튼 (고정)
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
        // ??쪽??서 ??른쪽으????라??드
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

// 체크마크 그리??Painter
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
