import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '0_upload_shape.dart'; // UserCareerImage
import '2_input_career.dart'; // UserCareerInput
import '3_select_job_category.dart'; // UserCareerInputJob
import '99_check_point.dart'; // showCheckPointPopupWithButtons
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class UserEducationInput extends StatefulWidget {
  final String userId;
  final bool isEditMode;
  final Map<String, dynamic>? existingData;
  final bool fileUploadOnly; // 파일 업로드 전용 모드
  final int? fileUploadStep; // 파일 업로드 스텝 (4: 졸업 증명서)
  final int? initialStep; // 초기 스텝 설정
  final int? popupType; // ✅ 팝업 타입 (1: 이미지, 2: 소개, 3: 필수)

  const UserEducationInput({
    Key? key,
    required this.userId,
    this.isEditMode = false,
    this.existingData,
    this.fileUploadOnly = false,
    this.fileUploadStep,
    this.initialStep,
    this.popupType, // ✅ 팝업 타입 추가
  }) : super(key: key);

  @override
  UserEducationInputState createState() => UserEducationInputState();
}

class UserEducationInputState extends State<UserEducationInput> with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex = 0; // 0: 최종학력, 1: 상태, 2: 학교명, 3: 기간, 4: 졸업증명서
  int currentEducationIndex = 0; // 현재 입력 중인 학력 항목 인덱스

  // 입력 필드
  String? selectedLevel; // 최종학력
  String? selectedState; // 상태
  final TextEditingController schoolNameController = TextEditingController();
  final FocusNode schoolNameFocusNode = FocusNode();
  DateTimeRange? selectedDateRange; // 기간
  DateTime? selectedStartDate; // 단일 날짜 선택용

  List<int> widgetGroupKeys = [];
  List<Map<String, dynamic>> taxFiles = [];
  List<Map<String, dynamic>> uploadedFiles = [];

  void _handleUpload(Map<String, dynamic> info) {
    setState(() {
      uploadedFiles.removeWhere((f) => f['fileType'] == info['fileType']);
      uploadedFiles.add(info);
    });
  }

  int currentKey = 0;
  int groupCount = 0;
  final int groupLimit = 2;

  // 학력 상태 리스트
  List<Map<String, String?>> educationData = [];

  // 서버 URL
  final String serverUrl = "${AppConfig.apiBaseUrl}/user_career_input1"; // TODO: 프로덕션 배포 시 변경 필요

  bool _isSaving = false;
  bool _isEducationFileSavedToDB = false; // 졸업증명서 DB 저장 여부 플래그
  bool _isOcrProcessing = false; // OCR 검증 진행 중 여부

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;
  
  // 체크포인트 팝업 상태
  int _checkPointStep = 0; // 0: 경력, 1: 자격증, 2: 포트폴리오

  // 체크박스 애니메이션 컨트롤러
  final Map<String, AnimationController> _checkAnimationControllers = {};
  
  // 졸업 증명서 이미지 애니메이션
  AnimationController? _certificateImageAnimationController;
  Animation<double>? _certificateScaleAnimation;
  Animation<double>? _certificateRotationAnimation;
  bool _hasCertificateAnimated = false; // 1회만 실행

  @override
  void initState() {
    super.initState();

    // fileUploadOnly 모드일 때 지정된 스텝으로 이동
    if (widget.fileUploadOnly && widget.fileUploadStep != null) {
      stepIndex = widget.fileUploadStep!;
    }
    // initialStep이 지정되어 있으면 해당 스텝으로 이동
    else if (widget.initialStep != null) {
      stepIndex = widget.initialStep!;
    }

    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());
    
    // 졸업 증명서 이미지 애니메이션 컨트롤러 초기화
    final certificateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _certificateImageAnimationController = certificateController;
    
    // Scale 애니메이션: 1.0 -> 2.0 -> 1.0
    _certificateScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 2.0).chain(
        CurveTween(curve: Curves.easeOut),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 2.0, end: 1.0).chain(
        CurveTween(curve: Curves.easeIn),
      ), weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(certificateController);
    
    // Rotation 애니메이션: 0 -> -15도 -> 15도 -> 0 (갸우뚱)
    _certificateRotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15), // -15도 (라디안)
      TweenSequenceItem(tween: Tween(begin: -0.26, end: 0.26).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.15), // 15도
      TweenSequenceItem(tween: Tween(begin: 0.26, end: 0.0).chain(
        CurveTween(curve: Curves.easeInOut),
      ), weight: 0.3), // 0도로 복귀
    ]).animate(certificateController);

    // 학력 입력란이 하나도 없으면 기본 그룹 1개 자동 추가
    if (widgetGroupKeys.isEmpty) {
      widgetGroupKeys.add(currentKey++);
      educationData.add({
        'level': null,
        'state': null,
        'schoolName': null,
        'duration': null,
      });
      groupCount++;
    }

    // 수정 모드일 때 기존 데이터 로드
    if (widget.isEditMode && widget.existingData != null) {
      _loadExistingData();
    }

    // ✅ 항상 DB에서 데이터 조회 (수정 모드/일반 모드 상관없이)
    _loadDataFromDB();

    // DB에서 졸업증명서 불러오기
    _loadEducationFileFromDB();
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
    schoolNameController.dispose();
    schoolNameFocusNode.dispose();
    _certificateImageAnimationController?.dispose();
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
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

  /// 수정 모드일 때 기존 데이터 로드
  void _loadExistingData() {
    if (widget.existingData == null) return;
    
    setState(() {
      // 기존 데이터 파싱
      final level = widget.existingData!['level'];
      final state = widget.existingData!['state'];
      final schoolName = widget.existingData!['school_name'];
      final duration = widget.existingData!['duration'];
      
      // educationData 초기화 및 기존 데이터 추가
      widgetGroupKeys.clear();
      educationData.clear();
      groupCount = 0;
      
      if (level != null || state != null || schoolName != null || duration != null) {
      widgetGroupKeys.add(currentKey++);
      educationData.add({
          'level': _convertToDisplayString(level),
          'state': _convertToDisplayString(state),
          'schoolName': schoolName?.toString() ?? '',
          'duration': duration?.toString() ?? '',
        });
        groupCount++;
        
        // 현재 입력 필드에 값 설정
        selectedLevel = _convertToDisplayString(level);
        selectedState = _convertToDisplayString(state);
        schoolNameController.text = schoolName?.toString() ?? '';
        
        // duration 파싱
        if (duration != null && duration.toString().isNotEmpty) {
          final durationStr = duration.toString();
          if (durationStr.contains('~')) {
            final parts = durationStr.split('~');
            if (parts.length == 2) {
              try {
                final startStr = parts[0].trim();
                final endStr = parts[1].trim();
                final start = DateTime.parse(startStr);
                final end = DateTime.parse(endStr);
                selectedDateRange = DateTimeRange(start: start, end: end);
                selectedStartDate = start;
              } catch (e) {
                // 날짜 파싱 오류 처리
              }
            }
          }
        }
      }
    });
  }
  
  /// 리스트 or JSON배열 → 콤마로 join
  String _convertToDisplayString(dynamic value) {
    if (value == null) return '';
    if (value is List) {
      return value.join(", ");
    }
    if (value is String) {
      if (value.trim().startsWith('[') && value.trim().endsWith(']')) {
        try {
          final parsed = jsonDecode(value);
          if (parsed is List) {
            return parsed.join(", ");
          }
        } catch (e) {
          // 파싱 실패 → 원본 그대로
        }
      }
      return value;
    }
    return value.toString();
  }

  /// 캐시에서 데이터 복원
  /// DB에서 학력 데이터 조회
  Future<void> _loadDataFromDB() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;
        setState(() {
          if (data['educationData'] != null) {
            educationData = List<Map<String, String?>>.from(
                (data['educationData'] as List)
                    .map((item) => Map<String, String?>.from(item)));
            widgetGroupKeys.clear();
            for (int i = 0; i < educationData.length; i++) {
              widgetGroupKeys.add(currentKey++);
            }
            groupCount = educationData.length;

            if (educationData.isNotEmpty && currentEducationIndex < educationData.length) {
              final currentData = educationData[currentEducationIndex];
              selectedLevel = currentData['level'];
              selectedState = currentData['state'];
              schoolNameController.text = currentData['schoolName'] ?? '';

              if (currentData['duration'] != null && currentData['duration']!.isNotEmpty) {
                final parts = currentData['duration']!.split(' ~ ');
                if (parts.length == 2) {
                  try {
                    final start = DateTime.parse(parts[0]);
                    final end = DateTime.parse(parts[1]);
                    selectedDateRange = DateTimeRange(start: start, end: end);
                    selectedStartDate = start;
                  } catch (e) {
                    // 날짜 파싱 오류 처리
                  }
                }
              }
            }
          }
        });
        return;
      } catch (e) {
        // 수정 모드 데이터 로드 실패 처리
      }
    }

    // DB에서 학력 데이터 조회
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input1/getEducation/$userId'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['ok'] == true && json['data'] != null) {
          final List<dynamic> dataList = json['data'];

          if (mounted && dataList.isNotEmpty) {
            setState(() {
              educationData = dataList.map((item) {
                return {
                  'level': item['level'] as String?,
                  'state': item['state'] as String?,
                  'schoolName': item['schoolName'] as String?,
                  'duration': item['duration'] as String?,
                };
              }).toList();

              widgetGroupKeys.clear();
              for (int i = 0; i < educationData.length; i++) {
                widgetGroupKeys.add(currentKey++);
              }
              groupCount = educationData.length;

              if (educationData.isNotEmpty && currentEducationIndex < educationData.length) {
                final currentData = educationData[currentEducationIndex];
                selectedLevel = currentData['level'];
                selectedState = currentData['state'];
                schoolNameController.text = currentData['schoolName'] ?? '';

                if (currentData['duration'] != null && currentData['duration']!.isNotEmpty) {
                  final parts = currentData['duration']!.split(' ~ ');
                  if (parts.length == 2) {
                    try {
                      final start = DateTime.parse(parts[0]);
                      final end = DateTime.parse(parts[1]);
                      selectedDateRange = DateTimeRange(start: start, end: end);
                      selectedStartDate = start;
                    } catch (e) {
                      // 날짜 파싱 오류 처리
                    }
                  }
                }

                // ✅ 필수 필드 중 하나라도 비어있으면 stepIndex를 0으로 설정
                final hasLevel = currentData['level']?.isNotEmpty == true;
                final hasState = currentData['state']?.isNotEmpty == true;
                final hasSchoolName = currentData['schoolName']?.isNotEmpty == true;
                final hasDuration = currentData['duration']?.isNotEmpty == true;

                if (!hasLevel || !hasState || !hasSchoolName || !hasDuration) {
                  stepIndex = 0;
                }
              }
            });
          } else if (mounted && dataList.isEmpty) {
            // ✅ DB에 데이터가 없으면 stepIndex를 0으로 설정
            setState(() {
              stepIndex = 0;
            });
          }
        }
      }
    } catch (e) {
      // DB 조회 오류 처리
    }

    // 진행 상태는 유지 (리로드 시 마지막 페이지로 이동)
    if (widget.initialStep == null && !widget.isEditMode && !widget.fileUploadOnly) {
      final progressState = prefs.getString('school_input_progress_$userId');

      if (progressState == 'school_4') {
        setState(() {
          stepIndex = 4;
        });
      }
    }
  }

  /// 캐시 저장 함수 제거됨 - DB에 즉시 저장하는 방식으로 변경

  /// 각 단계에서 현재 데이터를 DB에 부분 저장 (UPSERT 방식)
  Future<void> _saveCurrentStepData() async {
    String userId = widget.userId.trim();

    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';
    }

    if (userId.isEmpty) {
      return;
    }

    // 현재 educationData에서 저장할 데이터 추출
    final currentData = educationData.isNotEmpty ? educationData[currentEducationIndex] : <String, String?>{};

    final payload = {
      'userId': userId,
      'level': currentData['level'],
      'state': currentData['state'],
      'schoolName': currentData['schoolName'],
      'duration': currentData['duration'],
    };

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/saveEducationStep'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
    } catch (e) {
      // 학력 단계별 저장 오류 처리
    }
  }

  // _saveData() 함수: 학력, 경력, 이미지 데이터를 순차적으로 저장한 후 다음 페이지로 이동
  Future<void> _saveData() async {
    String userId = widget.userId.trim();

    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';
    }

    if (userId.isEmpty) {
      throw Exception('로그인 정보가 없어 학력을 저장할 수 없습니다.');
    }

    // 현재 입력 중인 데이터를 educationData에 저장

    final validEduList = getEducationList();

    try {
      if (validEduList.isNotEmpty) {
        // 수정 모드면 수정 API 호출, 아니면 저장 API 호출
        final url = widget.isEditMode
            ? Uri.parse('${AppConfig.apiBaseUrl}/update_user/$userId')
            : Uri.parse('$serverUrl/saveEducation');

        final body = widget.isEditMode
            ? jsonEncode({
                'educationList': validEduList,
              })
            : jsonEncode({
                'userId': userId,
                'educationList': validEduList,
              });

        final eduResponse = await http.post(
          url,
          headers: const {'Content-Type': 'application/json'},
          body: body,
        );

        if (eduResponse.statusCode != 200) {
          final errorBody = eduResponse.body;
          throw Exception('학력 저장 실패: ${eduResponse.statusCode} - $errorBody');
        }
      }
    } catch (e) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("저장 오류"),
          content: Text("데이터 저장 중 오류가 발생했습니다.\n${e.toString()}"),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("확인")),
          ],
        ),
      );
    }
  }

  // 외부에서 호출할 수 있는 public 메서드
  Future<void> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다. 다시 시도해주세요.")),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  List<Map<String, String?>> getEducationList() {
    return educationData
        .where((edu) =>
            edu['level']?.isNotEmpty == true &&
            edu['state']?.isNotEmpty == true &&
            edu['schoolName']?.isNotEmpty == true &&
            edu['duration']?.isNotEmpty == true)
        .toList();
  }

  List<String> _getStateItems(String? level) {
    switch (level) {
      case "중학교":
      case "고등학교":
        return ["졸업", "졸업 예정", "자퇴", "검정고시"];
      case "대학교":
      case "대학원":
        return ["졸업", "졸업 예정", "자퇴", "휴학"];
      default:
        return ["졸업", "졸업 예정", "자퇴", "휴학"];
    }
  }

  // 체크박스 위젯 (애니메이션 포함)
  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    // 애니메이션 컨트롤러 가져오기 또는 생성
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
          border: isSelected ? Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ) : null,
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
        return _buildLevelStep();
      case 1:
        return _buildStateStep();
      case 2:
        return _buildSchoolNameStep();
      case 3:
        return _buildDateStep();
      case 4:
        return _buildCertificateStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 최종학력 선택
  Widget _buildLevelStep() {
    final levels = ["중학교", "고등학교", "대학교", "대학원"];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '최종 학력을 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        ...levels.map((level) => _buildCheckboxItem(
              label: level,
              isSelected: selectedLevel == level,
              onTap: () {
      setState(() {
                  selectedLevel = level;
                  // educationData에 즉시 저장
                  if (educationData.isEmpty) {
                    educationData.add({});
                  }
                  educationData[currentEducationIndex]['level'] = level;
                });
              },
            )),
      ],
    );
  }

  // 스텝 1: 상태 선택
  Widget _buildStateStep() {
    final states = _getStateItems(selectedLevel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '현재 어떤 상태인가요?',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        ...states.map((state) => _buildCheckboxItem(
              label: state,
              isSelected: selectedState == state,
              onTap: () {
            setState(() {
                  selectedState = state;
                  // educationData에 즉시 저장
                  if (educationData.isEmpty) {
                    educationData.add({});
                  }
                  educationData[currentEducationIndex]['state'] = state;
                });
              },
            )),
      ],
    );
  }

  // 스텝 2: 학교명 입력
  Widget _buildSchoolNameStep() {
    // 스텝이 변경될 때 포커스 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (stepIndex == 2 && mounted) {
        schoolNameFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '학교명을 입력해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        TextField(
          controller: schoolNameController,
          focusNode: schoolNameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: const InputDecoration(
            labelText: '학교명',
            hintText: '학교명을 입력해주세요',
          ),
          textInputAction: TextInputAction.done,
          onChanged: (value) {
            setState(() {
              // educationData에 즉시 저장
              if (educationData.isEmpty) {
                educationData.add({});
              }
              educationData[currentEducationIndex]['schoolName'] = value.trim();
            });
          },
          onSubmitted: (_) {
            if (schoolNameController.text.trim().isNotEmpty) {
              setState(() {
                stepIndex++;
              });
              // 다음 스텝으로 이동 시 포커스 해제
              schoolNameFocusNode.unfocus();
            }
          },
        ),
      ],
    );
  }

  // 스텝 3: 기간 선택
  Widget _buildDateStep() {
    final firstDay = DateTime(1950, 1, 1);
    final lastDay = DateTime.now().add(const Duration(days: 365));
    final currentDate = selectedStartDate ?? DateTime.now();
    
    // focusedDay가 firstDay와 lastDay 사이에 있도록 제한
    final safeFocusedDay = currentDate.isBefore(firstDay)
        ? firstDay
        : (currentDate.isAfter(lastDay) ? lastDay : currentDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '졸업 날짜를 선택해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),

        SizedBox(height: 100.h),
        // 커스텀 헤더: 년도/월 클릭 가능
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 왼쪽 화살표
              IconButton(
                icon: Icon(Icons.chevron_left, color: Colors.black),
                onPressed: () {
                  final prevMonth = DateTime(currentDate.year, currentDate.month - 1);
                  if (prevMonth.isAfter(firstDay) || isSameDay(prevMonth, firstDay)) {
            setState(() {
                      selectedStartDate = prevMonth;
                    });
                  }
                },
              ),
              // 년도/월 (클릭 가능)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => _showYearPicker(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        '${currentDate.year}년',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showMonthPicker(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        '${currentDate.month}월',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // 오른쪽 화살표
              IconButton(
                icon: Icon(Icons.chevron_right, color: Colors.black),
                onPressed: () {
                  final nextMonth = DateTime(currentDate.year, currentDate.month + 1);
                  if (nextMonth.isBefore(lastDay) || isSameDay(nextMonth, lastDay)) {
            setState(() {
                      selectedStartDate = nextMonth;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        TableCalendar(
          locale: 'ko_KR',
          firstDay: firstDay,
          lastDay: lastDay,
          focusedDay: safeFocusedDay,
          selectedDayPredicate: (day) =>
              selectedStartDate != null && isSameDay(selectedStartDate!, day),
          calendarFormat: CalendarFormat.month,
          onDaySelected: (selected, focused) {
              setState(() {
              selectedStartDate = selected;
              selectedDateRange = DateTimeRange(start: selected, end: selected);
              // educationData에 즉시 저장
              if (educationData.isEmpty) {
                educationData.add({});
              }
              final date = DateFormat('yyyy-MM-dd').format(selected);
              educationData[currentEducationIndex]['duration'] = '$date ~ $date';
            });
          },
          onPageChanged: (focused) {
            setState(() {
              selectedStartDate = focused;
            });
          },
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: false,
            leftChevronVisible: false, // 커스텀 헤더 사용
            rightChevronVisible: false, // 커스텀 헤더 사용
            titleTextStyle: TextStyle(
              fontSize: 0.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
            ),
          ),
          daysOfWeekVisible: false, // 요일 표기 제거
          calendarStyle: CalendarStyle(
            outsideDaysVisible: false,
            weekendTextStyle: TextStyle(
              color: Colors.red[400],
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            defaultTextStyle: TextStyle(
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            selectedDecoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  // 년도 선택 팝업
  Future<void> _showYearPicker() async {
    final currentYear = (selectedStartDate ?? DateTime.now()).year;
    final firstDay = DateTime(1950, 1, 1);
    final lastDay = DateTime.now().add(const Duration(days: 365));
    // 현재 년도부터 과거 순서로 리스트 생성 (현재 년도가 가장 상단)
    final years = List.generate(
      lastDay.year - firstDay.year + 1,
      (i) => lastDay.year - i,
    );
    
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _YearMonthPicker(
        title: '년도 선택',
        items: years.map((y) => '$y년').toList(),
        selectedIndex: years.contains(currentYear) ? years.indexOf(currentYear) : 0,
        values: years,
        onSelected: (index) {
          // 값만 반환, Navigator.pop은 확인 버튼에서 처리
          return years[index];
        },
      ),
    );

    if (selected != null && mounted) {
      final currentDate = selectedStartDate ?? DateTime.now();
      final firstDay = DateTime(1950, 1, 1);
      final lastDay = DateTime.now().add(const Duration(days: 365));
      
      // 선택한 년도로 날짜 생성, firstDay와 lastDay 사이로 제한
      final newDate = DateTime(selected, currentDate.month, currentDate.day);
      final safeDate = newDate.isBefore(firstDay)
          ? DateTime(selected, 1, 1)
          : (newDate.isAfter(lastDay) ? lastDay : newDate);
      
              setState(() {
        selectedStartDate = safeDate;
        selectedDateRange = DateTimeRange(
          start: selectedStartDate!,
          end: selectedStartDate!,
        );
      });
    }
  }

  // 월 선택 팝업
  Future<void> _showMonthPicker() async {
    final currentMonth = (selectedStartDate ?? DateTime.now()).month;
    final months = List.generate(12, (i) => i + 1);
    
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _YearMonthPicker(
        title: '월 선택',
        items: months.map((m) => '$m월').toList(),
        selectedIndex: currentMonth - 1,
        values: months,
        onSelected: (index) {
          // 값만 반환, Navigator.pop은 확인 버튼에서 처리
          return months[index];
        },
      ),
    );

    if (selected != null && mounted) {
      final currentDate = selectedStartDate ?? DateTime.now();
      setState(() {
        selectedStartDate = DateTime(currentDate.year, selected, currentDate.day);
        selectedDateRange = DateTimeRange(
          start: selectedStartDate!,
          end: selectedStartDate!,
        );
      });
    }
  }

  // 스텝 4: 졸업 증명서 첨부
  Widget _buildCertificateStep() {
    // 스텝 진입 시 애니메이션 실행 (1회만)
    if (!_hasCertificateAnimated && _certificateFile == null && _certificateImageAnimationController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasCertificateAnimated && _certificateFile == null && _certificateImageAnimationController != null) {
          _hasCertificateAnimated = true;
          _certificateImageAnimationController!.forward();
        }
      });
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '학력을 인증하고 뱃지를 얻어봐요!\n증명서가 없어도 다음 단계로 진행할 수 있습니다.',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        _buildCertificateUploadFrame(),
        SizedBox(height: 24.h),
      ],
    );
  }

  // 졸업 증명서 파일
  File? _certificateFile;
  String? _certificateFileName;
  String? _certificateFileUrl; // DB에서 불러온 파일 URL
  int? _certificateFileId; // DB 파일 ID

  // 졸업 증명서 업로드 프레임 (UploadShortForm과 동일한 디자인)
  Widget _buildCertificateUploadFrame() {
    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickCertificateFile,
            child: Container(
              width: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              height: (MediaQuery.of(context).size.width * 0.85).clamp(300.0, 480.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEAB349).withOpacity(0.35),
                    blurRadius: 32,
                    spreadRadius: 0,
                    offset: Offset.zero,
                  ),
                ],
              ),
              child: (_certificateFile != null || _certificateFileName != null)
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 80.sp,
                              color: const Color(0xFFEAB349),
                            ),
                            SizedBox(height: 8.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _certificateFileName ?? '파일',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFFEAB349),
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _certificateImageAnimationController != null && _certificateScaleAnimation != null && _certificateRotationAnimation != null
                            ? AnimatedBuilder(
                                animation: _certificateImageAnimationController!,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _certificateScaleAnimation!.value,
                                    child: Transform.rotate(
                                      angle: _certificateRotationAnimation!.value,
                                      child: Image.asset(
                                        'assets/icon_img/input/graduation.png',
                                        width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/icon_img/input/graduation.png',
                                width: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                height: (MediaQuery.of(context).size.width * 0.85 * 0.4).clamp(120.0, 192.0),
                                fit: BoxFit.contain,
                              ),
                        SizedBox(height: 16.h),
                        Text(
                          "졸업 증명서 업로드하기",
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          "pdf, jpg, jpeg, png 파일만 업로드 가능",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_certificateFile != null || _certificateFileName != null)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: GestureDetector(
                onTap: () async {
                  // DB에 저장된 파일이면 서버에서 삭제
                  if (_certificateFileId != null) {
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final userId = prefs.getString('userId') ?? widget.userId;

                      final response = await http.delete(
                        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input1/deleteFile/$userId/education'),
                      );

                      if (response.statusCode == 200) {
                        // 졸업증명서 삭제 성공
                      }
                    } catch (e) {
                      // 졸업증명서 삭제 오류 처리
                    }
                  }

                  setState(() {
                    _certificateFile = null;
                    _certificateFileName = null;
                    _certificateFileUrl = null;
                    _certificateFileId = null;
                    _isEducationFileSavedToDB = false;
                    uploadedFiles.removeWhere((f) => f['fileType'] == 'education');
                  });
                },
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // DB에서 졸업증명서 불러오기
  Future<void> _loadEducationFileFromDB() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/user_career_input1/getFiles/$userId/education'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final files = data['files'] as List<dynamic>;

        if (files.isNotEmpty) {
          final file = files[0]; // 졸업증명서는 1개만
          setState(() {
            _certificateFileName = file['original_name'];
            _certificateFileUrl = file['file_url']; // compressed 또는 original URL
            _certificateFileId = file['id'];
            _isEducationFileSavedToDB = true; // 이미 DB에 저장됨
          });
        }
      }
    } catch (e) {
      // 졸업증명서 조회 오류 처리
    }
  }

  // 졸업 증명서를 서버에 업로드
  Future<void> _uploadCertificateToServer() async {
    if (_certificateFile == null) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null) {
      throw Exception('로그인이 필요합니다.');
    }

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConfig.apiBaseUrl}/user_career_input4/uploadFiles'),
    );

    request.fields['userId'] = userId;
    request.fields['fileType'] = 'education';
    request.files.add(await http.MultipartFile.fromPath(
      'file',
      _certificateFile!.path,
    ));

    // 타임아웃 설정 (30초)
    var response = await request.send().timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        throw TimeoutException('업로드 타임아웃');
      },
    );

    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final result = jsonDecode(responseBody);
    } else {
      throw Exception('파일 업로드 실패: $responseBody');
    }
  }

  // 졸업 증명서 파일 선택 (OCR 검증 포함)
  Future<void> _pickCertificateFile() async {
    try {
      // 이미지 선택
      final ImagePicker picker = ImagePicker();
      final XFile? pickedImage = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedImage != null) {
        final file = File(pickedImage.path);
        final fileSize = await file.length();

        if (fileSize > 200 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('파일 크기는 200MB 이하여야 합니다.')),
            );
          }
          return;
        }

        // OCR 검증 시작
        setState(() {
          _isOcrProcessing = true;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("문서 검증 중입니다...")),
          );
        }

        final isValid = await _analyzeDocumentType(pickedImage.path, "졸업증명서");

        setState(() {
          _isOcrProcessing = false;
        });

        if (isValid) {
          setState(() {
            _certificateFile = file;
            _certificateFileName = pickedImage.path.split('/').last;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("[졸업증명서] 문서가 확인되었습니다.")),
            );
          }
          // 파일 업로드는 저장 시에만 수행 (UserCareerUploadFile의 uploadFilesToServer에서 처리)
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("선택한 파일은 '졸업증명서' 문서가 아닙니다.")),
            );
          }
        }
      }
    } catch (e) {
      setState(() {
        _isOcrProcessing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('파일 선택 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  // OCR 검증 함수 (00_ocr_image.dart의 로직 사용)
  Future<bool> _analyzeDocumentType(String filePath, String requiredDocType) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return false;
      }

      final fileBytes = await file.readAsBytes();
      final fileName = filePath.split('/').last;

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.apiBaseUrl}/checkDocumentType'),
      );

      request.fields['requiredDocType'] = requiredDocType;

      final mimeType = fileName.toLowerCase().endsWith('.pdf')
          ? 'application/pdf'
          : fileName.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg';

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
        contentType: MediaType.parse(mimeType),
      ));

      final response = await request.send().timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw TimeoutException('OCR 검증 타임아웃 (60초 초과)');
        },
      );

      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final result = jsonDecode(responseBody);
        final isValid = result['isValid'] as bool;

        return isValid;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }


  // ✅ 팝업 모드에서 필요한 정보만 입력했는지 체크
  bool get _hasPopupRequiredData {
    if (widget.popupType == 3) {
      // 팝업3: 필수 정보 누락 - education 정보 필요 (최소한 최종학력)
      return selectedLevel != null && selectedLevel!.isNotEmpty;
    }
    return false;
  }

  // ✅ 팝업 모드에서 완료 버튼 표시 여부
  bool get _shouldShowCompleteButton {
    return widget.popupType == 3 && stepIndex == 0 && _hasPopupRequiredData;
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return true; // 미선택 시에도 건너뛰기 가능하도록 변경
      case 1:
        return selectedState != null;
      case 2:
        return schoolNameController.text.trim().isNotEmpty;
      case 3:
        return selectedStartDate != null;
      case 4:
        return !_isOcrProcessing; // OCR 검증 중에는 버튼 비활성화
      default:
        return false;
    }
  }

  // 최종학력 건너뛰기 시 경력 확인 팝업 표시
  void _showCareerCheckPopup() {
    showCheckPointPopupWithButtons(
      context,
      userId: widget.userId,
      onNoTap: () {
        // "아니요!" 선택 시 직종 선택 페이지로 이동
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const UserCareerInputJob(),
          ),
        );
      },
      onYesTap: () async {
        // "네! 경력이 있어요!" 선택 시 경력 입력 페이지로 이동
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? widget.userId;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: userId,
              initialStep: 0,
            ),
          ),
        );
      },
      yesButtonText: "네! 경력이 있어요!",
      title: "과거에 일했던 이력이 있으실까요?",
    );
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    if (!_isNextButtonEnabled) return;

    // ✅ 팝업 모드일 때는 stepIndex를 증가시키지 않음 (완료 버튼 유지)
    if (widget.popupType == 3 && stepIndex == 0 && _hasPopupRequiredData) {
      // 팝업 모드에서 필요한 정보가 입력되었으면 완료 버튼이 표시되므로 여기서는 아무것도 하지 않음
      return;
    }

    // stepIndex 0 (최종학력)에서 미선택 시 건너뛰기 팝업 표시
    if (stepIndex == 0 && selectedLevel == null) {
      showMatchingScoreWarningPopup(
        context,
        message: "매칭 점수에 영향을 줄 수 있어요!\n그래도 건너뛸까요?",
        subMessage: "최종학력은 추후 MY 페이지에서 추가할 수 있습니다.",
        onSkip: () {
          _showCareerCheckPopup();
        },
        onCancel: () {
          // 취소 시 아무 동작 안함
        },
      );
      return;
    }

    // 데이터는 이미 각 입력 시 educationData에 저장되어 있음

    // ✅ 각 단계에서 DB에 저장
    await _saveCurrentStepData();

    // 수정 모드에서 스텝 3(기간)에서 저장 후 profile_user.dart로 돌아가기
    if (widget.isEditMode && stepIndex == 3) {
      try {
        await _saveData(); // 학력 데이터 전체 저장
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('학력 정보가 저장되었습니다.')),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('저장 중 오류가 발생했습니다: $e')),
          );
        }
      }
      return;
    }

    if (stepIndex < 4) {
      // 현재 스텝에서 포커스 해제
      if (stepIndex == 2) {
        schoolNameFocusNode.unfocus();
      }

      setState(() {
        stepIndex++;
      });

      // 진행 상태 저장 (졸업증명서 업로드 페이지)
      if (stepIndex == 4) {
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? widget.userId;
        if (userId.isNotEmpty) {
          await prefs.setString('school_input_progress_$userId', 'school_4');
        }
      }

      // 스크롤 초기화
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }

      // 학교명 입력 스텝으로 이동 시 포커스 설정
      if (stepIndex == 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            schoolNameFocusNode.requestFocus();
          }
        });
      }
    }
  }

  // 이전 스텝으로 이동 또는 이전 페이지로 이동
  void _previousStep() async {
    // fileUploadOnly 모드일 때는 profile_user.dart로 이동
    if (widget.fileUploadOnly) {
      if (mounted) {
        Navigator.pop(context);
      }
      return;
    }
    
    if (stepIndex > 0) {
      setState(() {
        stepIndex--;
      });
      
      // 스크롤 초기화
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } else {
      // 수정 모드이고 첫 번째 스텝이면 profile_user.dart로 이동
      if (widget.isEditMode) {
        if (mounted) {
          Navigator.pop(context, true);
        }
        return;
      }
      
      // 첫 번째 스텝에서 뒤로 버튼을 누르면 이전 페이지로 이동
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_0');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerImage(
              userId: userId,
              initialStep: CareerInputStep.shortform, // 숏폼 업로드 스텝으로 이동
            ),
          ),
        );
      }
    }
  }

  // 생략 가능 여부 확인
  bool get _canSkipCurrentStep {
    return stepIndex == 0 && selectedLevel == null;
  }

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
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
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 말풍선 (다음 버튼 위에 표시)
                  if (_canSkipCurrentStep)
                    Positioned(
                      top: -38.h,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(color: Colors.black, width: 1),
                              ),
                              child: Text(
                                '생략하기가 가능해요!',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            // 말풍선 꼬리 (삼각형)
                            CustomPaint(
                              size: Size(12.w, 8.h),
                              painter: BubbleTailPainter(fillColor: Colors.white, strokeColor: Colors.black),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // 다음 버튼
                  SizedBox(
                    height: 52.h,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving || !_isNextButtonEnabled || _isOcrProcessing
                          ? null
                          : (_shouldShowCompleteButton || isLastStep
                              ? () async {
                              // 졸업증명서 DB 저장 (중복 방지)
                          if (!_isEducationFileSavedToDB && _certificateFile != null) {
                            setState(() {
                              _isSaving = true;
                            });

                            try {
                              await _uploadCertificateToServer();

                              setState(() {
                                _isEducationFileSavedToDB = true;
                                _isSaving = false;
                              });

                              // 업로드 완료 후 잠시 대기 (서버 처리 시간 확보)
                              await Future.delayed(const Duration(milliseconds: 500));
                            } catch (e) {
                              setState(() {
                                _isSaving = false;
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('파일 업로드 중 오류가 발생했습니다: $e')),
                                );
                              }
                              return; // 업로드 실패 시 진행 안 함
                            }
                          }

                          await saveDataToServer();

                          // fileUploadOnly 모드이면 profile_user.dart로 이동
                          if (widget.fileUploadOnly) {
                            if (mounted) {
                              Navigator.pop(context, true);
                            }
                            return;
                          }

                          // 수정 모드이면 profile_user.dart로 이동
                          if (widget.isEditMode) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('학력 정보가 성공적으로 수정되었습니다.'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.pop(context, true);
                            }
                            return;
                          }

                          // ✅ 팝업 모드일 때는 데일리 페이지로 돌아감 (education 정보만 필요하므로)
                          if (widget.popupType == 3) {
                            if (mounted) {
                              // 팝업에서 이동한 경우 데일리 페이지로 돌아감
                              Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/match_card_all_list');
                            }
                            return;
                          }

                          final prefs = await SharedPreferences.getInstance();
                          final userId = prefs.getString('userId') ?? widget.userId;

                          // 경력 캐시가 있는지 확인 (올바른 캐시 키 사용)
                          final careerCacheKey = 'career_input_cache_${userId}_page1_2';
                          final careerCacheJson = prefs.getString(careerCacheKey);

                          bool hasCareerData = false;
                          if (careerCacheJson != null && careerCacheJson.isNotEmpty) {
                            try {
                              final careerData = jsonDecode(careerCacheJson) as Map<String, dynamic>;
                              final careers = careerData['careers'] as List?;
                              hasCareerData = careers != null && careers.isNotEmpty;
                            } catch (e) {
                              // 경력 캐시 파싱 실패 처리
                            }
                          }

                          // 캐시에 없으면 DB에서 경력 데이터 확인
                          if (!hasCareerData && userId.isNotEmpty) {
                            try {
                              final response = await http.get(
                                Uri.parse('$serverUrl/check_career/$userId'),
                              );

                              if (response.statusCode == 200) {
                                final data = jsonDecode(response.body);
                                hasCareerData = data['hasCareer'] == true;
                              }
                            } catch (e) {
                              // DB 경력 확인 예외 처리
                            }
                          }

                          if (userId.isNotEmpty) {
                            await prefs.setString(
                                'career_input_progress_$userId', 'career_2');
                          }

                          if (mounted) {
                            // 경력 데이터가 있으면 경력 확인 페이지(stepIndex=3)로 이동
                            if (hasCareerData) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => UserCareerInput(
                                    userId: userId,
                                    initialStep: 3, // 경력 확인 페이지로 이동
                                  ),
                                ),
                              );
                            } else {
                              // 경력 데이터가 없으면 체크포인트 팝업 표시
                              setState(() {
                                _checkPointStep = 0;
                              });
                              _showCheckPointPopupWithButtons();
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
                    backgroundColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.disabled)) {
                        return Colors.grey.shade700;
                      }
                      return const Color(0xFFEAB349);
                    }),
                  ),
                      child: Text(
                        _shouldShowCompleteButton
                            ? "완료"
                            : (isLastStep
                                ? "저장"
                                : (_canSkipCurrentStep ? "생략하기" : "다음")),
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }

  // 체크포인트 스텝별 데이터
  Map<String, dynamic> _getCheckPointStepData(int step) {
    final steps = [
      {
        'title': '과거에 일했던 이력이 있으실까요?',
        'items': [
          {'text': '아니요!', 'hasCareer': false},
          {'text': '네! 경력이 있어요!', 'hasCareer': true},
        ],
      },
      {
        'title': '자랑하고 싶은 자격증 정보가 있나요?',
        'items': [
          {'text': '아니요!', 'hasCertificate': false},
          {'text': '네! 자격증이 있어요!', 'hasCertificate': true},
        ],
      },
      {
        'title': '준비된 포트폴리오 자료가 있나요?',
        'items': [
          {'text': '아니요!', 'hasPortfolio': false},
          {'text': '네! 포트폴리오가 있어요!', 'hasPortfolio': true},
        ],
      },
    ];
    return steps[step];
  }

  // 체크포인트 "아니요!" 버튼 핸들러
  void _handleCheckPointNo() {
    if (_checkPointStep < 2) {
      // 다음 스텝으로 이동
      setState(() {
        _checkPointStep++;
      });
      // 다음 팝업 표시 (딤드는 Dialog의 barrierColor로 자동 처리됨)
      Future.delayed(Duration(milliseconds: 100), () {
        if (mounted) {
          _showCheckPointPopupWithButtons();
        }
      });
    } else {
      // 마지막 스텝에서 "아니요!" 선택 시 이동
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const UserCareerInputJob(),
        ),
      );
    }
  }

  // 체크포인트 "네! xxx" 버튼 핸들러
  void _handleCheckPointYes(Map<String, dynamic> stepData) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;

    if (_checkPointStep == 0) {
      // 경력 추가 스텝으로 이동
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: userId,
              initialStep: 0,
            ),
          ),
        );
      }
    } else if (_checkPointStep == 1) {
      // 자격증 업로드 스텝으로 이동
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: userId,
              initialStep: 1,
            ),
          ),
        );
      }
    } else if (_checkPointStep == 2) {
      // 포트폴리오 업로드 스텝으로 이동
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserCareerInput(
              userId: userId,
              initialStep: 2,
            ),
          ),
        );
      }
    }
  }

  // 체크포인트 팝업 표시 (하단 버튼 포함)
  void _showCheckPointPopupWithButtons() {
    // 수정 모드일 때는 팝업을 표시하지 않음
    if (widget.isEditMode) {
      return;
    }
    
    final stepData = _getCheckPointStepData(_checkPointStep);
    final yesButtonText = stepData['items'][1]['text'] as String;
    final title = stepData['title'] as String;
    
    showCheckPointPopupWithButtons(
      context,
      userId: widget.userId,
      onNoTap: _handleCheckPointNo,
      onYesTap: () => _handleCheckPointYes(stepData),
      yesButtonText: yesButtonText,
      title: title,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double navBottomPadding = 16.h;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(80.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
          currentStep: 2,
          totalSteps: 8,
        ),
      ),
      body: Stack(
        children: [
          Column(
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
                        "채용에 도움이 되는 정보를 입력해주세요!",
                    style: TextStyle(
                          fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                      SizedBox(height: 12.h),
                      _buildStepContent(),
                    ],
                  ),
                ),
              ),
              _buildBottomButton(),
            ],
          ),
          // ✅ 화면 중앙 로딩 오버레이
          if (_isSaving || _isOcrProcessing)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 120.w,
                      height: 120.h,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      _isOcrProcessing ? '문서 검증 중...' : '저장 중...',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'NotoSansKR',
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// 말풍선 꼬리 그리기 Painter
class BubbleTailPainter extends CustomPainter {
  final Color fillColor;
  final Color strokeColor;

  BubbleTailPainter({required this.fillColor, required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width / 2, size.height);
    path.lineTo(size.width, 0);
    path.close();

    // 배경 채우기
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // 외곽선 그리기 (아래쪽 두 변만)
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final strokePath = Path();
    strokePath.moveTo(0, 0);
    strokePath.lineTo(size.width / 2, size.height);
    strokePath.lineTo(size.width, 0);
    canvas.drawPath(strokePath, strokePaint);
  }

  @override
  bool shouldRepaint(BubbleTailPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor || oldDelegate.strokeColor != strokeColor;
  }
}

// 체크마크 그리기 Painter (볼펜으로 그리는 듯한 애니메이션)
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

    // 체크마크 경로
    final checkPath = Path();
    checkPath.moveTo(width * 0.2, height * 0.5);
    checkPath.lineTo(width * 0.45, height * 0.75);
    checkPath.lineTo(width * 0.8, height * 0.25);

    // 경로를 따라 애니메이션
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

// 년도/월 선택 팝업 위젯
class _YearMonthPicker extends StatefulWidget {
  final String title;
  final List<String> items;
  final int selectedIndex;
  final List<int> values; // 실제 값들 (년도 또는 월)
  final Function(int) onSelected; // index를 받아서 값을 반환

  const _YearMonthPicker({
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.values,
    required this.onSelected,
  });

  @override
  State<_YearMonthPicker> createState() => _YearMonthPickerState();
}

class _YearMonthPickerState extends State<_YearMonthPicker> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  final Map<String, AnimationController> _checkAnimationControllers = {};

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  void dispose() {
    for (var controller in _checkAnimationControllers.values) {
      controller.dispose();
    }
    _checkAnimationControllers.clear();
    super.dispose();
  }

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
          border: isSelected ? Border.all(
            color: Colors.grey.shade300,
            width: 1,
          ) : null,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
        child: Row(
                      children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16.sp,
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

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 닫기 버튼
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: Icon(Icons.close, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(height: 4.h),
              // 제목
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 24.h),
              // 스크롤 가능한 리스트
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  itemCount: widget.items.length,
                  itemBuilder: (context, index) {
                    final isSelected = _selectedIndex == index;
                    return _buildCheckboxItem(
                      label: widget.items[index],
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                    );
                  },
                ),
              ),
              // 확인 버튼
              Padding(
                padding: EdgeInsets.all(16.r),
                child: SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: () {
                      // 선택된 인덱스로 값을 가져와서 팝업 닫기
                      final selectedValue = widget.onSelected(_selectedIndex);
                      Navigator.of(context).pop(selectedValue);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEAB349),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      '확인',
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
      ),
    );
  }
}
