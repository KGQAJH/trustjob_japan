import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '3_select_job_category.dart';
import '1_input_school.dart';
import '99_check_point.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../components/top_navigation_bar_nomal_form.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션

class UserCareerInput extends StatefulWidget {
  final String userId;
  final int? initialStep; // 초기 스텝 설정
  final bool isEditMode;
  final Map<String, dynamic>? existingData;
  final bool fileUploadOnly; // 파일 업로드 전용 모드

  const UserCareerInput({
    Key? key,
    required this.userId,
    this.initialStep,
    this.isEditMode = false,
    this.existingData,
    this.fileUploadOnly = false,
  }) : super(key: key);

  @override
  UserCareerInputState createState() => UserCareerInputState();
}

class UserCareerInputState extends State<UserCareerInput>
    with TickerProviderStateMixin {
  // 스텝 관리
  int stepIndex =
      0; // 0: 회사명, 1: 근무기간, 2: 담당업무, 3: 입력 내용 확인, 4: 자격증 업로드, 5: 포트폴리오 업로드

  // 외부에서 스텝 인덱스 설정 가능하도록
  void setStepIndex(int index) {
    if (mounted) {
      setState(() {
        stepIndex = index;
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

  // 입력 필드
  final TextEditingController companyNameController = TextEditingController();
  final FocusNode companyNameFocusNode = FocusNode();
  final TextEditingController taskController = TextEditingController();
  final FocusNode taskFocusNode = FocusNode();
  DateTimeRange? selectedDateRange; // 근무기간
  DateTime? selectedStartDate; // 시작 날짜
  DateTime? selectedEndDate; // 종료 날짜
  String dateSelectionMode = 'start'; // 'start' 또는 'end'
  bool isCurrentlyWorking = false; // 재직 중 여부
  DateTime _focusedDay = DateTime.now(); // 캘린더 포커스 날짜

  int careerCount = 0;
  final int careerLimit = 3;
  List<Map<String, String>> careers = [];
  List<Map<String, dynamic>> uploadedFiles = [];

  // 자격증 파일
  List<File> _certificateFiles = [];
  List<String> _certificateFileNames = [];
  List<String> _certificateFilePaths = []; // 파일 경로 저장용

  // 포트폴리오 파일
  List<File> _portfolioFiles = [];
  List<String> _portfolioFileNames = [];
  List<String> _portfolioFilePaths = []; // 파일 경로 저장용

  // 서버 URL
  final String serverUrl = "https://api.itlab.io.kr/user_career_input1";

  bool _isSaving = false;
  bool _isOcrProcessing = false; // OCR 검증 진행 중 여부

  final ScrollController _verticalScrollController = ScrollController();
  bool _isScrolled = false;

  // 체크포인트 팝업 상태
  int _checkPointStep = 0; // 0: 자격증, 1: 포트폴리오

  // DB 저장 여부 플래그
  bool _isCareerSavedToDB = false;

  // 자격증 이미지 애니메이션
  AnimationController? _certificateImageAnimationController;
  Animation<double>? _certificateScaleAnimation;
  Animation<double>? _certificateRotationAnimation;
  bool _hasCertificateAnimated = false;

  // 포트폴리오 이미지 애니메이션
  AnimationController? _portfolioImageAnimationController;
  Animation<double>? _portfolioScaleAnimation;
  Animation<double>? _portfolioRotationAnimation;
  bool _hasPortfolioAnimated = false;

  @override
  void initState() {
    super.initState();
    // 초기 스텝 설정
    if (widget.initialStep != null) {
      stepIndex = widget.initialStep!;
    }

    _verticalScrollController.addListener(_handleScrollChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScrollChange());

    // 자격증 이미지 애니메이션 컨트롤러 초기화
    final certificateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _certificateImageAnimationController = certificateController;

    _certificateScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 2.0).chain(
            CurveTween(curve: Curves.easeOut),
          ),
          weight: 0.3),
      TweenSequenceItem(
          tween: Tween(begin: 2.0, end: 1.0).chain(
            CurveTween(curve: Curves.easeIn),
          ),
          weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(certificateController);

    _certificateRotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: -0.26).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.15),
      TweenSequenceItem(
          tween: Tween(begin: -0.26, end: 0.26).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.15),
      TweenSequenceItem(
          tween: Tween(begin: 0.26, end: 0.0).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.3),
    ]).animate(certificateController);

    // 포트폴리오 이미지 애니메이션 컨트롤러 초기화
    final portfolioController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _portfolioImageAnimationController = portfolioController;

    _portfolioScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 2.0).chain(
            CurveTween(curve: Curves.easeOut),
          ),
          weight: 0.3),
      TweenSequenceItem(
          tween: Tween(begin: 2.0, end: 1.0).chain(
            CurveTween(curve: Curves.easeIn),
          ),
          weight: 0.3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 0.4),
    ]).animate(portfolioController);

    _portfolioRotationAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.0), weight: 0.4),
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: -0.26).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.15),
      TweenSequenceItem(
          tween: Tween(begin: -0.26, end: 0.26).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.15),
      TweenSequenceItem(
          tween: Tween(begin: 0.26, end: 0.0).chain(
            CurveTween(curve: Curves.easeInOut),
          ),
          weight: 0.3),
    ]).animate(portfolioController);

    // 🗑️ 개발/테스트 모드: 캐시 완전 초기화 (필요 시에만 주석 해제)
    // 주의: 이 옵션을 활성화하면 입력 중이던 데이터가 모두 사라집니다!
    // _clearAllCache().then((_) {
    //   _loadCachedData();
    //   _loadFilesFromDB();
    // });

    _loadCachedData();
    _loadFilesFromDB();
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
    companyNameController.dispose();
    companyNameFocusNode.dispose();
    taskController.dispose();
    taskFocusNode.dispose();
    _certificateImageAnimationController?.dispose();
    _portfolioImageAnimationController?.dispose();
    super.dispose();
  }

  // 경력 제거 및 DB에서 즉시 삭제
  Future<void> _removeCareerFromDB(int index) async {
    if (index < 0 || index >= careers.length) return;

    final careerToRemove = careers[index];

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      debugPrint('🗑️ 경력 삭제 시작: ${careerToRemove['company']}');

      // 현재 경력 리스트에서 해당 경력 제거
      setState(() {
        careers.removeAt(index);
        _isCareerSavedToDB = false; // DB 재저장 필요
      });

      // DB에 업데이트된 경력 리스트 저장 (해당 경력 제외)
      final requestBody = {
        'userId': userId,
        'careerList': careers
            .map((c) => {
                  'company': c['company'],
                  'task': c['task'],
                  'duration': c['duration'],
                })
            .toList(),
      };

      final response = await http.post(
        Uri.parse('$serverUrl/career'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ 경력 삭제 성공 (DB 업데이트 완료)');
        setState(() {
          _isCareerSavedToDB = true;
        });
        await _saveCachedData();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('경력이 삭제되었습니다.')),
          );
        }
      } else {
        debugPrint('⚠️ 경력 삭제 실패: ${response.statusCode}');
        // 실패 시 다시 추가
        setState(() {
          careers.insert(index, careerToRemove);
        });
      }
    } catch (e) {
      debugPrint('❌ 경력 삭제 오류: $e');
      // 오류 시 다시 추가
      setState(() {
        careers.insert(index, careerToRemove);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('경력 삭제 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  // DB에서 자격증, 포트폴리오 불러오기
  Future<void> _loadFilesFromDB() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      debugPrint('📥 DB에서 파일 조회 시작 - userId: $userId');

      // 자격증 불러오기
      final certResponse = await http.get(
        Uri.parse(
            'https://api.itlab.io.kr/user_career_input1/getFiles/$userId/certificate'),
      );

      if (certResponse.statusCode == 200) {
        final certData = jsonDecode(certResponse.body);
        final certFiles = certData['files'] as List<dynamic>;

        debugPrint('✅ 자격증 조회 성공: ${certFiles.length}개');

        for (var file in certFiles) {
          if (mounted) {
            setState(() {
              _certificateFileNames.add(file['original_name']);
              _certificateFilePaths.add(file['file_url']); // URL을 경로로 사용
            });
          }
        }
      }

      // 포트폴리오 불러오기
      final portfolioResponse = await http.get(
        Uri.parse(
            'https://api.itlab.io.kr/user_career_input1/getFiles/$userId/portfolio'),
      );

      if (portfolioResponse.statusCode == 200) {
        final portfolioData = jsonDecode(portfolioResponse.body);
        final portfolioFiles = portfolioData['files'] as List<dynamic>;

        debugPrint('✅ 포트폴리오 조회 성공: ${portfolioFiles.length}개');

        for (var file in portfolioFiles) {
          if (mounted) {
            setState(() {
              _portfolioFileNames.add(file['original_name']);
              _portfolioFilePaths.add(file['file_url']);
            });
          }
        }
      }
    } catch (e) {
      debugPrint('❌ 파일 조회 오류: $e');
    }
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

  /// 캐시에서 데이터 복원
  Future<void> _loadCachedData() async {
    // 수정 모드이고 existingData가 있으면 우선 사용
    if (widget.isEditMode && widget.existingData != null) {
      try {
        final data = widget.existingData!;

        // 수정 모드에서는 서버에서 전체 경력 리스트를 가져와서 수정 중인 경력을 제외한 나머지를 유지
        try {
          final prefs = await SharedPreferences.getInstance();
          final userId = prefs.getString('userId') ?? widget.userId;

          if (userId.isNotEmpty) {
            final url =
                Uri.parse('https://api.itlab.io.kr/InquireUser/$userId');
            final response = await http.get(url);

            if (response.statusCode == 200) {
              final jsonResult = jsonDecode(response.body);
              if (jsonResult['success'] == true) {
                final serverData = jsonResult['data'];
                final serverCareerList = serverData['user_career'] ?? [];

                // 서버의 전체 경력 리스트를 careers에 로드
                // 수정 중인 경력은 제외 (나중에 업데이트된 버전으로 교체)
                final existingCompany = data['company']?.toString() ?? '';
                final existingTask = data['task']?.toString() ?? '';
                final existingDuration = data['duration']?.toString() ?? '';

                setState(() {
                  careers.clear();
                  for (var career in serverCareerList) {
                    // 수정 중인 경력과 일치하지 않는 경력만 추가
                    if (career['company']?.toString() != existingCompany ||
                        career['task']?.toString() != existingTask ||
                        career['duration']?.toString() != existingDuration) {
                      careers.add({
                        'company': career['company']?.toString() ?? "",
                        'task': career['task']?.toString() ?? "",
                        'duration': career['duration']?.toString() ?? "",
                      });
                    }
                  }
                  careerCount = careers.length;
                });
              }
            }
          }
        } catch (e) {
          debugPrint('⚠️ 서버에서 경력 리스트 가져오기 실패: $e');
          // 실패 시 기존 로직 사용
          setState(() {
            careers.clear();
            careerCount = 0;
          });
        }

        setState(() {
          // 현재 입력 필드에 값 설정
          companyNameController.text = data['company']?.toString() ?? '';
          taskController.text = data['task']?.toString() ?? '';

          // duration 파싱
          if (data['duration'] != null &&
              data['duration'].toString().isNotEmpty) {
            final durationStr = data['duration'].toString();
            if (durationStr.contains('재직 중')) {
              isCurrentlyWorking = true;
              final parts = durationStr.split(' ~ ');
              if (parts.isNotEmpty) {
                try {
                  final start = DateTime.parse(parts[0]);
                  selectedStartDate = start;
                  selectedEndDate = null;
                  selectedDateRange =
                      DateTimeRange(start: start, end: DateTime.now());
                  dateSelectionMode = 'start';
                } catch (e) {
                  debugPrint('날짜 파싱 오류: $e');
                }
              }
            } else {
              final parts = durationStr.split(' ~ ');
              if (parts.length == 2) {
                try {
                  final start = DateTime.parse(parts[0]);
                  final end = DateTime.parse(parts[1]);
                  selectedStartDate = start;
                  selectedEndDate = end;
                  selectedDateRange = DateTimeRange(start: start, end: end);
                  dateSelectionMode = 'start';
                } catch (e) {
                  debugPrint('날짜 파싱 오류: $e');
                }
              }
            }
          }

          stepIndex = 0; // 첫 번째 스텝으로
        });
        debugPrint(
            '📥 수정 모드 데이터 로드 완료: company=${data['company']}, task=${data['task']}, duration=${data['duration']}');
        return;
      } catch (e) {
        debugPrint('⚠️ 수정 모드 데이터 로드 실패: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    final cachedJson = prefs.getString(cacheKey);

    if (cachedJson != null) {
      try {
        final data = jsonDecode(cachedJson) as Map<String, dynamic>;
        setState(() {
          careers.clear();
          List<dynamic> careerList = data['careers'] ?? [];
          for (var career in careerList) {
            careers.add({
              'company': career['company'] ?? "",
              'task': career['task'] ?? "",
              'duration': career['duration'] ?? "",
            });
          }
          careerCount = careers.length;
          uploadedFiles =
              List<Map<String, dynamic>>.from(data['uploadedFiles'] ?? []);

          // 현재 입력 중인 데이터 복원
          if (data['currentCompany'] != null) {
            companyNameController.text = data['currentCompany'] ?? '';
          }
          if (data['currentTask'] != null) {
            taskController.text = data['currentTask'] ?? '';
          }
          if (data['currentDuration'] != null &&
              data['currentDuration'].toString().isNotEmpty) {
            final durationStr = data['currentDuration'].toString();
            if (durationStr.contains('재직 중')) {
              isCurrentlyWorking = true;
              final parts = durationStr.split(' ~ ');
              if (parts.isNotEmpty) {
                try {
                  final start = DateTime.parse(parts[0]);
                  selectedStartDate = start;
                  selectedEndDate = null;
                  selectedDateRange =
                      DateTimeRange(start: start, end: DateTime.now());
                  dateSelectionMode = 'start';
                } catch (e) {
                  debugPrint('날짜 파싱 오류: $e');
                }
              }
            } else {
              final parts = durationStr.split(' ~ ');
              if (parts.length == 2) {
                try {
                  final start = DateTime.parse(parts[0]);
                  final end = DateTime.parse(parts[1]);
                  selectedStartDate = start;
                  selectedEndDate = end;
                  selectedDateRange = DateTimeRange(start: start, end: end);
                  dateSelectionMode = 'start';
                } catch (e) {
                  debugPrint('날짜 파싱 오류: $e');
                }
              }
            }
          }

          // 자격증, 포트폴리오 파일명 및 경로 복원 (중복 방지를 위해 Set 사용)
          if (data['certificateFileNames'] != null) {
            final uniqueNames = List<String>.from(data['certificateFileNames'] ?? []).toSet().toList();
            _certificateFileNames = uniqueNames;
          } else {
            _certificateFileNames = [];
          }

          if (data['certificateFilePaths'] != null) {
            final uniquePaths = List<String>.from(data['certificateFilePaths'] ?? []).toSet().toList();
            _certificateFilePaths = uniquePaths;
            // 파일 경로로부터 File 객체 재생성
            _certificateFiles =
                _certificateFilePaths.map((path) => File(path)).toList();
          } else {
            _certificateFilePaths = [];
            _certificateFiles = [];
          }

          if (data['portfolioFileNames'] != null) {
            final uniqueNames = List<String>.from(data['portfolioFileNames'] ?? []).toSet().toList();
            _portfolioFileNames = uniqueNames;
          } else {
            _portfolioFileNames = [];
          }

          if (data['portfolioFilePaths'] != null) {
            final uniquePaths = List<String>.from(data['portfolioFilePaths'] ?? []).toSet().toList();
            _portfolioFilePaths = uniquePaths;
            // 파일 경로로부터 File 객체 재생성
            _portfolioFiles =
                _portfolioFilePaths.map((path) => File(path)).toList();
          } else {
            _portfolioFilePaths = [];
            _portfolioFiles = [];
          }

          // DB 저장 여부 플래그 복원
          if (data['isCareerSavedToDB'] != null) {
            _isCareerSavedToDB = data['isCareerSavedToDB'] == true;
          }

          // initialStep이 설정되지 않았을 때, 캐시에서 경력 데이터 확인
          if (widget.initialStep == null) {
            // 현재 입력 중인 경력이 있으면 careers 리스트에 추가
            final company = companyNameController.text.trim();
            final task = taskController.text.trim();
            if (company.isNotEmpty &&
                task.isNotEmpty &&
                selectedDateRange != null) {
              String duration;
              if (isCurrentlyWorking) {
                duration =
                    "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
              } else {
                duration =
                    "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
              }
              // 중복 체크: 동일한 경력이 이미 careers에 있는지 확인
              bool isDuplicate = careers.any((c) =>
                  c['company'] == company &&
                  c['task'] == task &&
                  c['duration'] == duration);
              if (!isDuplicate && careers.length < careerLimit) {
                careers.add({
                  'company': company,
                  'task': task,
                  'duration': duration,
                });
                careerCount++;
                // 입력 필드 초기화
                companyNameController.clear();
                taskController.clear();
                selectedDateRange = null;
                selectedStartDate = null;
                selectedEndDate = null;
                dateSelectionMode = 'start';
                isCurrentlyWorking = false;
                debugPrint('✅ 캐시에서 현재 입력 중인 경력을 careers 리스트에 추가: $company');
              }
            }

            // careers 리스트에 경력이 있으면 경력 확인 페이지로 이동
            if (careers.isNotEmpty) {
              stepIndex = 3; // 경력 확인 페이지
              debugPrint('📍 캐시에 경력 사항이 있어 경력 확인 페이지(stepIndex=3)로 이동, careers.length=${careers.length}');
            }
          }
        });

        debugPrint(
            '📥 캐시 복원 완료 (page1_2): $cacheKey, careers.length=${careers.length}, isCareerSavedToDB=$_isCareerSavedToDB');
      } catch (e) {
        debugPrint('⚠️ 캐시 복원 실패: $e');
      }
    }

    // DB에서 실제 파일 존재 여부 확인 (certificate, portfolio, education)
    try {
      // 자격증 파일 확인
      final checkCertResponse = await http.get(
        Uri.parse('$serverUrl/checkFile/$userId/certificate'),
      );
      debugPrint('🔍 [자격증 DB 확인] 응답 코드: ${checkCertResponse.statusCode}');
      if (checkCertResponse.statusCode == 200) {
        final certData = jsonDecode(checkCertResponse.body);
        debugPrint('🔍 [자격증 DB 확인] exists: ${certData['exists']}, _certificateFileNames.isEmpty: ${_certificateFileNames.isEmpty}, _certificateFiles.length: ${_certificateFiles.length}');

        if (certData['exists'] == true && _certificateFileNames.isEmpty) {
          // DB에는 있는데 캐시에 없으면 DB에서 파일명 가져오기
          final filesResponse = await http.get(
            Uri.parse('$serverUrl/getFiles/$userId/certificate'),
          );
          if (filesResponse.statusCode == 200) {
            final filesData = jsonDecode(filesResponse.body);
            if (filesData['files'] != null) {
              setState(() {
                _certificateFileNames = List<String>.from(filesData['files']
                    .map((f) => f['file_url']?.split('/').last ?? '')
                    .where((s) => s.isNotEmpty));
              });
              debugPrint('📥 DB에서 자격증 파일명 복원: $_certificateFileNames');
              _saveCachedData(); // 캐시에 저장
            }
          }
        } else if (certData['exists'] == false) {
          // DB에 없으면 캐시 삭제 (조건 간소화)
          debugPrint('🗑️ DB에 자격증 파일 없음 - 캐시 삭제 전: FileNames=${_certificateFileNames.length}, FilePaths=${_certificateFilePaths.length}, Files=${_certificateFiles.length}');
          setState(() {
            _certificateFileNames.clear();
            _certificateFilePaths.clear();
            _certificateFiles.clear();
          });
          debugPrint('🗑️ DB에 자격증 파일 없음 - 캐시 삭제 후: FileNames=${_certificateFileNames.length}, FilePaths=${_certificateFilePaths.length}, Files=${_certificateFiles.length}');
          _saveCachedData();
        }
      }

      // 포트폴리오 파일 확인
      final checkPortResponse = await http.get(
        Uri.parse('$serverUrl/checkFile/$userId/portfolio'),
      );
      if (checkPortResponse.statusCode == 200) {
        final portData = jsonDecode(checkPortResponse.body);
        if (portData['exists'] == true && _portfolioFileNames.isEmpty) {
          // DB에는 있는데 캐시에 없으면 DB에서 파일명 가져오기
          final filesResponse = await http.get(
            Uri.parse('$serverUrl/getFiles/$userId/portfolio'),
          );
          if (filesResponse.statusCode == 200) {
            final filesData = jsonDecode(filesResponse.body);
            if (filesData['files'] != null) {
              setState(() {
                _portfolioFileNames = List<String>.from(filesData['files']
                    .map((f) => f['file_url']?.split('/').last ?? '')
                    .where((s) => s.isNotEmpty));
              });
              debugPrint('📥 DB에서 포트폴리오 파일명 복원: $_portfolioFileNames');
              _saveCachedData(); // 캐시에 저장
            }
          }
        } else if (portData['exists'] == false && _portfolioFileNames.isNotEmpty) {
          // DB에는 없는데 캐시에 있으면 캐시 삭제
          setState(() {
            _portfolioFileNames.clear();
            _portfolioFilePaths.clear();
            _portfolioFiles.clear();
          });
          debugPrint('🗑️ DB에 포트폴리오 파일 없음 - 캐시 삭제');
          _saveCachedData();
        }
      }

      // 졸업증명서 파일 확인
      final checkEduResponse = await http.get(
        Uri.parse('$serverUrl/checkFile/$userId/education'),
      );
      if (checkEduResponse.statusCode == 200) {
        final eduData = jsonDecode(checkEduResponse.body);
        if (eduData['exists'] == true) {
          debugPrint('📥 DB에 졸업증명서 파일이 존재합니다.');
          // 필요시 추가 처리 (현재는 확인만)
        }
      }
    } catch (e) {
      debugPrint('⚠️ DB 파일 확인 실패: $e');
    }

    // 진행 상태 복원 (자격증/포트폴리오 업로드 페이지)
    if (widget.initialStep == null && !widget.isEditMode) {
      final progressState = prefs.getString('career_input_progress_$userId');
      debugPrint('📍 저장된 진행 상태: $progressState');

      if (progressState == 'career_4') {
        // 자격증 업로드 페이지로 복원
        setState(() {
          stepIndex = 4;
        });
        debugPrint('📍 진행 상태 복원: career_4 (자격증 업로드 페이지)');
      } else if (progressState == 'career_5') {
        // 포트폴리오 업로드 페이지로 복원
        setState(() {
          stepIndex = 5;
        });
        debugPrint('📍 진행 상태 복원: career_5 (포트폴리오 업로드 페이지)');
      }
    }
  }

  /// 캐시에 데이터 저장
  Future<void> _saveCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    if (userId.isEmpty) return;

    final cacheKey = 'career_input_cache_${userId}_page1_2';
    String? durationStr;
    if (selectedDateRange != null) {
      if (isCurrentlyWorking) {
        durationStr =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
      } else {
        durationStr =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
      }
    }

    final data = {
      'careers': careers,
      'uploadedFiles': uploadedFiles,
      'currentCompany': companyNameController.text.trim(),
      'currentTask': taskController.text.trim(),
      'currentDuration': durationStr,
      'certificateFileNames': _certificateFileNames,
      'certificateFilePaths': _certificateFilePaths,
      'portfolioFileNames': _portfolioFileNames,
      'portfolioFilePaths': _portfolioFilePaths,
      'isCareerSavedToDB': _isCareerSavedToDB,
    };

    await prefs.setString(cacheKey, jsonEncode(data));
    debugPrint('💾 캐시 저장 완료 (page1_2): $cacheKey');
  }

  /// careers 리스트만 DB에 저장 (경력 확인 페이지에서 사용)
  Future<void> _saveCareersToDB() async {
    print('💾 [_saveCareersToDB] 시작');

    String userId = widget.userId.trim();
    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';
    }
    if (userId.isEmpty) {
      throw Exception("로그인 정보가 없습니다.");
    }

    print('💾 [_saveCareersToDB] userId: $userId');

    // careers 리스트 복사
    List<Map<String, dynamic>> allCareers = List.from(careers);

    // 현재 입력 중인 경력이 있으면 추가
    String company = companyNameController.text.trim();
    String task = taskController.text.trim();
    String? duration;
    if (selectedDateRange != null) {
      if (isCurrentlyWorking) {
        duration = "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
      } else {
        duration = "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
      }
    }

    // 현재 입력 중인 경력이 유효하고 리스트에 없으면 추가
    if (company.isNotEmpty && task.isNotEmpty && duration != null) {
      final isAlreadyInList = allCareers.any((c) =>
          c['company'] == company &&
          c['task'] == task &&
          c['duration'] == duration);

      if (!isAlreadyInList) {
        allCareers.add({
          'company': company,
          'task': task,
          'duration': duration,
        });
        print('💾 [_saveCareersToDB] 현재 입력 중인 경력 추가: $company');
      }
    }

    // 최종 경력 리스트 생성
    final careerList = allCareers
        .where((c) =>
            c['company']?.toString().isNotEmpty == true &&
            c['task']?.toString().isNotEmpty == true &&
            c['duration']?.toString().isNotEmpty == true)
        .map((c) => {
              'company': c['company'],
              'task': c['task'],
              'duration': c['duration'],
            })
        .toList();

    print('📤 [_saveCareersToDB] 경력 DB 저장 요청:');
    print('  - userId: $userId');
    print('  - careerList 개수: ${careerList.length}');
    print('  - careerList 내용: ${jsonEncode(careerList)}');
    print('  - 현재 입력 중인 경력: company=$company, task=$task, duration=$duration');

    try {
      final requestBody = {
        'userId': userId,
        'careerList': careerList,
      };

      print('📤 [_saveCareersToDB] 서버 요청 본문: ${jsonEncode(requestBody)}');

      final careerResponse = await http.post(
        Uri.parse('$serverUrl/career'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      print('📥 [_saveCareersToDB] 서버 응답: statusCode=${careerResponse.statusCode}, body=${careerResponse.body}');

      if (careerResponse.statusCode != 200) {
        final responseBody = careerResponse.body;
        print('❌ [_saveCareersToDB] 경력 저장 실패: ${careerResponse.statusCode} - $responseBody');
        throw Exception('경력 저장 실패: ${careerResponse.statusCode}');
      }

      debugPrint('✅ 경력 DB 저장 성공: ${careerList.length}개');
    } catch (e) {
      debugPrint('경력 DB 저장 실패: $e');
      rethrow;
    }
  }

  Future<void> _saveData() async {
    String userId = widget.userId.trim();
    if (userId.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      userId = prefs.getString('userId') ?? '';
    }
    if (userId.isEmpty) {
      throw Exception("로그인 정보가 없습니다.");
    }

    // 현재 입력 중인 경력도 포함하여 저장
    List<Map<String, String>> allCareers = List.from(careers);

    // 현재 입력 중인 경력 정보 가져오기
    final company = companyNameController.text.trim();
    final task = taskController.text.trim();
    String? duration;

    if (selectedDateRange != null) {
      if (isCurrentlyWorking) {
        duration =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
      } else {
        duration =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
      }
    }

    // 현재 입력 중인 경력이 유효하면 추가
    if (company.isNotEmpty && task.isNotEmpty && duration != null) {
      if (widget.isEditMode) {
        // 수정 모드: 기존 경력과 동일한지 확인하여 대체
        final existingData = widget.existingData;
        if (existingData != null) {
          final existingCompany = existingData['company']?.toString() ?? '';
          final existingTask = existingData['task']?.toString() ?? '';
          final existingDuration = existingData['duration']?.toString() ?? '';

          // 기존 경력 제거 (수정 중인 경력과 일치하는 것)
          allCareers.removeWhere((c) =>
              c['company'] == existingCompany &&
              c['task'] == existingTask &&
              c['duration'] == existingDuration);
        }
        // 수정된 경력 추가
        allCareers.add({
          'company': company,
          'task': task,
          'duration': duration,
        });
      } else {
        // 신규 등록 모드: 현재 입력 중인 경력이 careers 리스트에 이미 있는지 확인
        final isAlreadyInList = allCareers.any((c) =>
            c['company'] == company &&
            c['task'] == task &&
            c['duration'] == duration);

        // 리스트에 없으면 추가
        if (!isAlreadyInList) {
          allCareers.add({
            'company': company,
            'task': task,
            'duration': duration,
          });
        }
      }
    }

    final careerList = allCareers
        .where((c) =>
            c['company']?.toString().isNotEmpty == true &&
            c['task']?.toString().isNotEmpty == true &&
            c['duration']?.toString().isNotEmpty == true)
        .map((c) => {
              'company': c['company'],
              'task': c['task'],
              'duration': c['duration'],
            })
        .toList();

    debugPrint('📤 경력 저장 요청:');
    debugPrint('  - userId: $userId');
    debugPrint('  - careerList 개수: ${careerList.length}');
    debugPrint('  - careerList 내용: ${jsonEncode(careerList)}');
    debugPrint(
        '  - 현재 입력 중인 경력: company=$company, task=$task, duration=$duration');
    debugPrint('  - careers 리스트 개수: ${careers.length}');
    debugPrint('  - allCareers 개수: ${allCareers.length}');

    try {
      // 빈 배열이어도 저장 (삭제 처리)
      final requestBody = {
        'userId': userId,
        'careerList': careerList,
      };

      debugPrint('📤 서버 요청 본문: ${jsonEncode(requestBody)}');

      final careerResponse = await http.post(
        Uri.parse('$serverUrl/career'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      debugPrint(
          '📥 서버 응답: statusCode=${careerResponse.statusCode}, body=${careerResponse.body}');

      if (careerResponse.statusCode != 200) {
        final responseBody = careerResponse.body;
        debugPrint('❌ 경력 저장 실패: ${careerResponse.statusCode} - $responseBody');
        throw Exception('경력 저장 실패: ${careerResponse.statusCode}');
      }

      debugPrint('✅ 경력 저장 성공: ${careerList.length}개');
    } catch (e) {
      debugPrint('저장 실패: $e');
      if (mounted) {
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
      rethrow; // 상위에서 처리할 수 있도록 예외 재발생
    }
  }

  Future<bool> saveDataToServer() async {
    setState(() {
      _isSaving = true;
    });
    try {
      await _saveData();
      // 자격증 및 포트폴리오 파일 업로드
      await _uploadCertificateFiles();
      await _uploadPortfolioFiles();

      // 🗑️ DB 저장 성공 후 캐시 제거 (학력 입력과 동일하게 캐시 유지)
      // await _clearAllCache();
      // debugPrint('✅ DB 저장 완료 후 캐시 제거됨');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("저장이 완료되었습니다.")),
        );
      }
      return true; // 저장 성공
    } catch (e) {
      debugPrint('저장 실패: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("데이터 저장 중 오류가 발생했습니다: $e")),
        );
      }
      return false; // 저장 실패
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  // 현재 입력 중인 경력을 careers 리스트에 추가
  void _saveCurrentCareer() {
    print('📝 [_saveCurrentCareer] 호출됨');

    final company = companyNameController.text.trim();
    final task = taskController.text.trim();
    String? duration;

    print('📝 [_saveCurrentCareer] company: "$company", task: "$task"');

    if (selectedDateRange != null) {
      if (isCurrentlyWorking) {
        duration =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
      } else {
        duration =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
      }
    }

    print('📝 [_saveCurrentCareer] duration: $duration, careers.length: ${careers.length}');

    if (company.isNotEmpty && task.isNotEmpty && duration != null) {
      print('✅ [_saveCurrentCareer] 유효성 검사 통과');

      // 중복 체크: 동일한 경력이 이미 careers에 있는지 확인
      bool isDuplicate = careers.any((c) =>
          c['company'] == company &&
          c['task'] == task &&
          c['duration'] == duration);

      print('📝 [_saveCurrentCareer] isDuplicate: $isDuplicate, careers.length: ${careers.length}, careerLimit: $careerLimit');

      // 3개 제한 체크
      if (!isDuplicate && careers.length < careerLimit) {
        print('✅ [_saveCurrentCareer] 중복 아님 & 3개 미만 - 추가 진행');

        setState(() {
          careers.add({
            'company': company,
            'task': task,
            'duration': duration!,
          });
          careerCount++;
          // 입력 필드 초기화
          companyNameController.clear();
          taskController.clear();
          selectedDateRange = null;
          selectedStartDate = null;
          selectedEndDate = null;
          dateSelectionMode = 'start';
          isCurrentlyWorking = false;
        });

        print('✅ [_saveCurrentCareer] setState 완료 - careers.length: ${careers.length}');
        _saveCachedData();
        debugPrint('✅ 경력 추가: $company, 현재 경력 수: ${careers.length}');
      } else if (isDuplicate) {
        debugPrint('⚠️ 중복된 경력은 추가하지 않습니다: $company');
      } else if (careers.length >= careerLimit) {
        debugPrint('⚠️ 경력은 최대 $careerLimit개까지만 추가할 수 있습니다');
      }
    }
  }

  // 스텝별 컨텐츠 빌드
  Widget _buildStepContent() {
    switch (stepIndex) {
      case 0:
        return _buildCompanyNameStep();
      case 1:
        return _buildDateStep();
      case 2:
        return _buildTaskStep();
      case 3:
        return _buildCareerReviewStep();
      case 4:
        return _buildCertificateStep();
      case 5:
        return _buildPortfolioStep();
      default:
        return const SizedBox.shrink();
    }
  }

  // 스텝 0: 회사명 입력
  Widget _buildCompanyNameStep() {
    // 스텝이 변경될 때 포커스 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (stepIndex == 0 && mounted) {
        companyNameFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '회사명을 입력해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        TextField(
          controller: companyNameController,
          focusNode: companyNameFocusNode,
          autofocus: true,
          style: TextStyle(fontSize: 20.sp, fontFamily: 'NotoSansKR'),
          decoration: InputDecoration(
            labelText: '회사명',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontFamily: 'NotoSansKR',
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
          ),
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
            _saveCachedData();
          },
          onSubmitted: (_) {
            if (companyNameController.text.trim().isNotEmpty) {
              setState(() {
                stepIndex++;
              });
              companyNameFocusNode.unfocus();
            }
          },
        ),
      ],
    );
  }

  // 스텝 1: 근무기간 선택
  Widget _buildDateStep() {
    final firstDay = DateTime(1950, 1, 1);
    final lastDay = DateTime.now().add(const Duration(days: 365));

    // focusedDay가 firstDay와 lastDay 사이에 있도록 제한
    final safeFocusedDay = _focusedDay.isBefore(firstDay)
        ? firstDay
        : (_focusedDay.isAfter(lastDay) ? lastDay : _focusedDay);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '근무 기간을 선택해주세요!',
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
                  final prevMonth =
                      DateTime(_focusedDay.year, _focusedDay.month - 1);
                  if (prevMonth.isAfter(firstDay) ||
                      isSameDay(prevMonth, firstDay)) {
                    setState(() {
                      _focusedDay = prevMonth;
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
                        '${_focusedDay.year}년',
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
                        '${_focusedDay.month}월',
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
                  final nextMonth =
                      DateTime(_focusedDay.year, _focusedDay.month + 1);
                  if (nextMonth.isBefore(lastDay) ||
                      isSameDay(nextMonth, lastDay)) {
                    setState(() {
                      _focusedDay = nextMonth;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        // 시작 날짜 ~ 종료 날짜 표시 (년/월 헤더 바로 아래)
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    dateSelectionMode = 'start';
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: dateSelectionMode == 'start'
                        ? Colors.grey.shade200
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    selectedStartDate != null
                        ? DateFormat('yyyy-MM-dd').format(selectedStartDate!)
                        : '시작 날짜',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: dateSelectionMode == 'start'
                          ? Colors.black
                          : Colors.grey,
                    ),
                  ),
                ),
              ),
              Text(
                ' ~ ',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (selectedStartDate != null) {
                    setState(() {
                      dateSelectionMode = 'end';
                    });
                  }
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: dateSelectionMode == 'end'
                        ? Colors.grey.shade200
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    isCurrentlyWorking
                        ? '재직 중'
                        : (selectedEndDate != null
                            ? DateFormat('yyyy-MM-dd').format(selectedEndDate!)
                            : '종료 날짜'),
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: dateSelectionMode == 'end'
                          ? Colors.black
                          : Colors.grey,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        TableCalendar(
          locale: 'ko_KR',
          firstDay: firstDay,
          lastDay: lastDay,
          focusedDay: safeFocusedDay,
          selectedDayPredicate: (day) {
            if (dateSelectionMode == 'start') {
              return selectedStartDate != null &&
                  isSameDay(selectedStartDate!, day);
            } else {
              return selectedEndDate != null &&
                  isSameDay(selectedEndDate!, day);
            }
          },
          rangeStartDay: selectedStartDate,
          rangeEndDay: isCurrentlyWorking ? null : selectedEndDate,
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.monday,
          onDaySelected: (selected, focused) {
            if (dateSelectionMode == 'start') {
              // 시작 날짜 선택 시 재직중 팝업 표시
              setState(() {
                selectedStartDate = selected;
              });
              // 체크포인트 팝업 표시
              showCheckPointPopupWithButtons(
                context,
                userId: widget.userId,
                onNoTap: () {
                  // "아니요"를 누르면 팝업이 닫히고 재직 중이 아님, 종료 날짜 선택 모드로 전환
                  setState(() {
                    isCurrentlyWorking = false;
                    dateSelectionMode = 'end';
                    selectedDateRange = DateTimeRange(
                        start: selectedStartDate!, end: selectedStartDate!);
                    selectedEndDate = selectedStartDate;
                  });
                  _saveCachedData();
                },
                onYesTap: () {
                  // "네! 재직중입니다."를 누르면 재직 중으로 설정
                  setState(() {
                    isCurrentlyWorking = true;
                    if (selectedStartDate != null) {
                      selectedDateRange = DateTimeRange(
                          start: selectedStartDate!, end: DateTime.now());
                      selectedEndDate = null;
                    }
                  });
                  _saveCachedData();
                },
                yesButtonText: "네! 재직중입니다.",
                title: '현재 재직중이신가요?',
              );
            } else {
              // 종료 날짜 선택
              setState(() {
                if (selectedStartDate != null &&
                    selected.isAfter(selectedStartDate!)) {
                  selectedEndDate = selected;
                  selectedDateRange =
                      DateTimeRange(start: selectedStartDate!, end: selected);
                } else if (selectedStartDate != null &&
                    selected.isBefore(selectedStartDate!)) {
                  // 종료 날짜가 시작 날짜보다 이전이면 시작 날짜로 변경
                  selectedEndDate = selectedStartDate;
                  selectedStartDate = selected;
                  selectedDateRange =
                      DateTimeRange(start: selected, end: selectedEndDate!);
                }
              });
              _saveCachedData();
            }
          },
          onPageChanged: (focused) {
            // 페이지 변경 시 focusedDay 업데이트
            setState(() {
              _focusedDay = focused;
            });
          },
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: false,
            leftChevronVisible: false,
            rightChevronVisible: false,
            titleTextStyle: TextStyle(
              fontSize: 0.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
            ),
          ),
          daysOfWeekVisible: false,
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
            rangeStartDecoration: BoxDecoration(
              color: Colors.blue.shade300,
              shape: BoxShape.circle,
            ),
            rangeEndDecoration: BoxDecoration(
              color: Colors.blue.shade300,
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

  // 스텝 3: 입력 내용 확인
  Widget _buildCareerReviewStep() {
    String durationText;
    if (selectedDateRange != null) {
      if (isCurrentlyWorking) {
        durationText =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ 재직 중";
      } else {
        durationText =
            "${DateFormat('yyyy-MM-dd').format(selectedDateRange!.start)} ~ ${DateFormat('yyyy-MM-dd').format(selectedDateRange!.end)}";
      }
    } else {
      durationText = "기간 미입력";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '입력하신 내용을 확인해주세요!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 20.h),
        // 이미 저장된 경력들 표시
        ...careers.asMap().entries.map((entry) {
          final index = entry.key;
          final career = entry.value;
          return Column(
            children: [
              Stack(
                children: [
                  Container(
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 회사명
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(10.w),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEAB349),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.business,
                                  color: Colors.white, size: 22.sp),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '회사명',
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    career['company'] ?? '',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      color: Colors.black54,
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20.h),
                        // 근무기간
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(10.w),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEAB349),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.access_time,
                                  color: Colors.white, size: 22.sp),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '근무기간',
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    career['duration'] ?? '',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      color: Colors.black54,
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20.h),
                        // 담당업무
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.all(10.w),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEAB349),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.flag,
                                  color: Colors.white, size: 22.sp),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '담당업무',
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      fontFamily: 'NotoSansKR',
                                    ),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    career['task'] ?? '',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      color: Colors.black54,
                                      fontFamily: 'NotoSansKR',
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
                  // 삭제 버튼
                  Positioned(
                    top: 12.h,
                    right: 12.w,
                    child: GestureDetector(
                      onTap: () => _removeCareerFromDB(index),
                      child: Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: Colors.red.shade400,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                          size: 20.sp,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
            ],
          );
        }),
        // 현재 입력 중인 경력 카드 (경력이 3개 미만이고 입력된 값이 있을 때만 표시)
        if (careers.length < careerLimit &&
            (companyNameController.text.trim().isNotEmpty ||
                selectedDateRange != null ||
                taskController.text.trim().isNotEmpty))
          Stack(
            children: [
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 회사명
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAB349),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.business,
                              color: Colors.white, size: 22.sp),
                        ),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '회사명',
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                  fontFamily: 'NotoSansKR',
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                companyNameController.text.trim().isNotEmpty
                                    ? companyNameController.text.trim()
                                    : '회사명 미입력',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  color:
                                      companyNameController.text.trim().isNotEmpty
                                          ? Colors.black54
                                          : Colors.grey[400],
                                  fontFamily: 'NotoSansKR',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    // 근무기간
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAB349),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.access_time,
                              color: Colors.white, size: 22.sp),
                        ),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '근무기간',
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                  fontFamily: 'NotoSansKR',
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                durationText,
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  color: selectedDateRange != null
                                      ? Colors.black54
                                      : Colors.grey[400],
                                  fontFamily: 'NotoSansKR',
                                ),
                              ),
                            ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                // 담당업무
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEAB349),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.flag, color: Colors.white, size: 22.sp),
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '담당업무',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              fontFamily: 'NotoSansKR',
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            taskController.text.trim().isNotEmpty
                                ? taskController.text.trim()
                                : '담당업무 미입력',
                            style: TextStyle(
                              fontSize: 16.sp,
                              color: taskController.text.trim().isNotEmpty
                                  ? Colors.black54
                                  : Colors.grey[400],
                              fontFamily: 'NotoSansKR',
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
          // 삭제 버튼
          Positioned(
            top: 12.h,
            right: 12.w,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  // 현재 입력 중인 경력 정보 초기화
                  companyNameController.clear();
                  taskController.clear();
                  selectedDateRange = null;
                  isCurrentlyWorking = false;
                  // 경력 확인 페이지에 그대로 유지 (stepIndex 변경하지 않음)
                });
                _saveCachedData();
              },
              child: Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: Colors.red.shade400,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: Colors.white,
                  size: 20.sp,
                ),
              ),
            ),
          ),
        ],
      ),
        SizedBox(height: 30.h),
        // 다른 경력 추가하기 버튼 (최대 3개까지)
        // 현재 입력 중인 경력까지 포함하여 3개 미만일 때만 표시
        if (careers.length < careerLimit &&
            !(careers.length == careerLimit - 1 &&
                (companyNameController.text.trim().isNotEmpty ||
                    selectedDateRange != null ||
                    taskController.text.trim().isNotEmpty)))
          Center(
            child: GestureDetector(
              onTap: () {
                // 현재 경력을 저장하고 새 경력 입력 시작
                _saveCurrentCareer();
                setState(() {
                  stepIndex = 0; // 회사명 입력으로 돌아가기
                });
                if (_verticalScrollController.hasClients) {
                  _verticalScrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  );
                }
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8.r),
                  border:
                      Border.all(color: const Color(0xFFEAB349), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add,
                        color: const Color(0xFFEAB349), size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      '추가 경력 사항 입력',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFEAB349),
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // 스텝 2: 담당업무 입력
  Widget _buildTaskStep() {
    // 스텝이 변경될 때 포커스 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (stepIndex == 2 && mounted) {
        taskFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '담당 업무를 입력해주세요! (최대 100자)',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        TextField(
          controller: taskController,
          focusNode: taskFocusNode,
          autofocus: true,
          maxLength: 100,
          minLines: 1,
          maxLines: 5,
          style: TextStyle(fontSize: 16.sp, fontFamily: 'NotoSansKR'),
          decoration: InputDecoration(
            labelText: '담당업무',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontFamily: 'NotoSansKR',
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 1.0),
            ),
            counterStyle: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey,
              fontFamily: 'NotoSansKR',
            ),
          ),
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
            _saveCachedData();
          },
          onSubmitted: (_) {
            if (taskController.text.trim().isNotEmpty) {
              taskFocusNode.unfocus();
            }
          },
        ),
      ],
    );
  }

  // 년도 선택 팝업
  Future<void> _showYearPicker() async {
    final currentYear = (selectedStartDate ?? DateTime.now()).year;
    final firstDay = DateTime(1950, 1, 1);
    final lastDay = DateTime.now().add(const Duration(days: 365));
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
        selectedIndex:
            years.contains(currentYear) ? years.indexOf(currentYear) : 0,
        values: years,
        onSelected: (index) => years[index],
      ),
    );

    if (selected != null && mounted) {
      final currentDate = _focusedDay;
      final newDate = DateTime(selected, currentDate.month, currentDate.day);
      final safeDate = newDate.isBefore(firstDay)
          ? DateTime(selected, 1, 1)
          : (newDate.isAfter(lastDay) ? lastDay : newDate);

      setState(() {
        _focusedDay = safeDate;
      });
    }
  }

  // 월 선택 팝업
  Future<void> _showMonthPicker() async {
    final currentMonth = _focusedDay.month;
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
        onSelected: (index) => months[index],
      ),
    );

    if (selected != null && mounted) {
      final currentDate = _focusedDay;
      setState(() {
        _focusedDay = DateTime(currentDate.year, selected, currentDate.day);
      });
    }
  }

  // 종료일 선택 팝업
  Future<void> _showEndDatePicker() async {
    if (selectedStartDate == null) return;

    final firstDay = selectedStartDate!;
    final lastDay = DateTime.now().add(const Duration(days: 365));
    final currentEndDate = selectedDateRange?.end ?? selectedStartDate!;

    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('종료일 선택', style: TextStyle(fontFamily: 'NotoSansKR')),
        content: Container(
          height: 300.h,
          child: TableCalendar(
            locale: 'ko_KR',
            firstDay: firstDay,
            lastDay: lastDay,
            focusedDay: currentEndDate,
            selectedDayPredicate: (day) => isSameDay(currentEndDate, day),
            calendarFormat: CalendarFormat.month,
            onDaySelected: (selected, focused) {
              Navigator.pop(context, selected);
            },
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              selectedDecoration: BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );

    if (selected != null && mounted && selectedStartDate != null) {
      setState(() {
        selectedDateRange =
            DateTimeRange(start: selectedStartDate!, end: selected);
      });
      _saveCachedData();
    }
  }

  // 스텝 3: 자격증 업로드
  Widget _buildCertificateStep() {
    // 스텝 진입 시 애니메이션 실행 (1회만)
    if (!_hasCertificateAnimated && _certificateFiles.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_hasCertificateAnimated &&
            _certificateFiles.isEmpty &&
            _certificateImageAnimationController != null) {
          _hasCertificateAnimated = true;
          _certificateImageAnimationController!.forward();
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '자격증을 인증하고 뱃지를 얻어봐요!\n자격증이 없어도 다음 단계로 진행할 수 있습니다.',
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

  // 스텝 4: 포트폴리오 업로드
  Widget _buildPortfolioStep() {
    // 스텝 진입 시 애니메이션 실행 (1회만)
    if (!_hasPortfolioAnimated && _portfolioFiles.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !_hasPortfolioAnimated &&
            _portfolioFiles.isEmpty &&
            _portfolioImageAnimationController != null) {
          _hasPortfolioAnimated = true;
          _portfolioImageAnimationController!.forward();
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '포트폴리오를 업로드해봐요!\n포트폴리오가 없어도 다음 단계로 진행할 수 있습니다.',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.grey,
            fontFamily: 'NotoSansKR',
          ),
        ),
        SizedBox(height: 100.h),
        _buildPortfolioUploadFrame(),
        SizedBox(height: 24.h),
      ],
    );
  }

  // 자격증 업로드 프레임
  Widget _buildCertificateUploadFrame() {
    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickCertificateFile,
            child: Container(
              width: (MediaQuery.of(context).size.width * 0.85)
                  .clamp(300.0, 480.0),
              height: (MediaQuery.of(context).size.width * 0.85)
                  .clamp(300.0, 480.0),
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
              child: _certificateFileNames.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description,
                              size: 80.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 8.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _certificateFileNames.isNotEmpty
                                    ? _certificateFileNames.first
                                    : '파일',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.grey[600],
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
                        _certificateImageAnimationController != null &&
                                _certificateScaleAnimation != null &&
                                _certificateRotationAnimation != null
                            ? AnimatedBuilder(
                                animation:
                                    _certificateImageAnimationController!,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _certificateScaleAnimation!.value,
                                    child: Transform.rotate(
                                      angle:
                                          _certificateRotationAnimation!.value,
                                      child: Image.asset(
                                        'assets/icon_img/input/license.png',
                                        width:
                                            (MediaQuery.of(context).size.width *
                                                    0.85 *
                                                    0.4)
                                                .clamp(120.0, 192.0),
                                        height:
                                            (MediaQuery.of(context).size.width *
                                                    0.85 *
                                                    0.4)
                                                .clamp(120.0, 192.0),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/icon_img/input/license.png',
                                width: (MediaQuery.of(context).size.width *
                                        0.85 *
                                        0.4)
                                    .clamp(120.0, 192.0),
                                height: (MediaQuery.of(context).size.width *
                                        0.85 *
                                        0.4)
                                    .clamp(120.0, 192.0),
                                fit: BoxFit.contain,
                              ),
                        SizedBox(height: 16.h),
                        Text(
                          "자격증 업로드하기",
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
          if (_certificateFileNames.isNotEmpty)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: GestureDetector(
                onTap: () async {
                  // DB에서 삭제
                  final prefs = await SharedPreferences.getInstance();
                  final userId = prefs.getString('userId') ?? widget.userId;

                  try {
                    final deleteResponse = await http.delete(
                      Uri.parse('$serverUrl/deleteFile/$userId/certificate'),
                    );

                    if (deleteResponse.statusCode == 200) {
                      setState(() {
                        _certificateFiles.clear();
                        _certificateFileNames.clear();
                        _certificateFilePaths.clear();
                      });
                      _saveCachedData();
                      debugPrint('✅ 자격증 파일 DB에서 삭제 완료');

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('자격증이 삭제되었습니다.')),
                        );
                      }
                    } else {
                      debugPrint('⚠️ 자격증 삭제 실패: ${deleteResponse.statusCode}');
                    }
                  } catch (e) {
                    debugPrint('❌ 자격증 삭제 오류: $e');
                  }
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

  // 포트폴리오 업로드 프레임
  Widget _buildPortfolioUploadFrame() {
    return Center(
      child: Stack(
        children: [
          GestureDetector(
            onTap: _pickPortfolioFile,
            child: Container(
              width: (MediaQuery.of(context).size.width * 0.85)
                  .clamp(300.0, 480.0),
              height: (MediaQuery.of(context).size.width * 0.85)
                  .clamp(300.0, 480.0),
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
              child: _portfolioFileNames.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description,
                              size: 80.sp,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 8.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _portfolioFileNames.isNotEmpty
                                    ? _portfolioFileNames.first
                                    : '파일',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: 'NotoSansKR',
                                  color: Colors.grey[600],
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
                        _portfolioImageAnimationController != null &&
                                _portfolioScaleAnimation != null &&
                                _portfolioRotationAnimation != null
                            ? AnimatedBuilder(
                                animation: _portfolioImageAnimationController!,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _portfolioScaleAnimation!.value,
                                    child: Transform.rotate(
                                      angle: _portfolioRotationAnimation!.value,
                                      child: Image.asset(
                                        'assets/icon_img/input/portfolio.png',
                                        width:
                                            (MediaQuery.of(context).size.width *
                                                    0.85 *
                                                    0.4)
                                                .clamp(120.0, 192.0),
                                        height:
                                            (MediaQuery.of(context).size.width *
                                                    0.85 *
                                                    0.4)
                                                .clamp(120.0, 192.0),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Image.asset(
                                'assets/icon_img/input/portfolio.png',
                                width: (MediaQuery.of(context).size.width *
                                        0.85 *
                                        0.4)
                                    .clamp(120.0, 192.0),
                                height: (MediaQuery.of(context).size.width *
                                        0.85 *
                                        0.4)
                                    .clamp(120.0, 192.0),
                                fit: BoxFit.contain,
                              ),
                        SizedBox(height: 16.h),
                        Text(
                          "포트폴리오 업로드하기",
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
          if (_portfolioFileNames.isNotEmpty)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: GestureDetector(
                onTap: () async {
                  // DB에서 삭제
                  final prefs = await SharedPreferences.getInstance();
                  final userId = prefs.getString('userId') ?? widget.userId;

                  try {
                    final deleteResponse = await http.delete(
                      Uri.parse('$serverUrl/deleteFile/$userId/portfolio'),
                    );

                    if (deleteResponse.statusCode == 200) {
                      setState(() {
                        _portfolioFiles.clear();
                        _portfolioFileNames.clear();
                        _portfolioFilePaths.clear();
                      });
                      _saveCachedData();
                      debugPrint('✅ 포트폴리오 파일 DB에서 삭제 완료');

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('포트폴리오가 삭제되었습니다.')),
                        );
                      }
                    } else {
                      debugPrint('⚠️ 포트폴리오 삭제 실패: ${deleteResponse.statusCode}');
                    }
                  } catch (e) {
                    debugPrint('❌ 포트폴리오 삭제 오류: $e');
                  }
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

  // 자격증 파일 선택 (OCR 검증 포함)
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

        final isValid = await _analyzeDocumentType(pickedImage.path, "자격증");

        setState(() {
          _isOcrProcessing = false;
        });

        if (isValid) {
          setState(() {
            _certificateFiles.clear();
            _certificateFileNames.clear();
            _certificateFilePaths.clear();
            _certificateFiles.add(file);
            _certificateFileNames.add(pickedImage.path.split('/').last);
            _certificateFilePaths.add(pickedImage.path);
          });

          // 캐시 저장
          _saveCachedData();

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("[자격증] 문서가 확인되었습니다.")),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("선택한 파일은 '자격증' 문서가 아닙니다.")),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('파일 선택 오류: $e');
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
  Future<bool> _analyzeDocumentType(
      String filePath, String requiredDocType) async {
    try {
      debugPrint("[INFO] OCR 검증 시작: $requiredDocType - $filePath");

      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint("[ERROR] 파일이 존재하지 않습니다: $filePath");
        return false;
      }

      final fileBytes = await file.readAsBytes();
      final fileName = filePath.split('/').last;

      debugPrint("[INFO] 파일 크기: ${fileBytes.length} bytes");

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.itlab.io.kr/checkDocumentType'),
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

      debugPrint("[INFO] OCR API 요청 전송 중...");

      final response = await request.send().timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw TimeoutException('OCR 검증 타임아웃 (60초 초과)');
        },
      );

      final responseBody = await response.stream.bytesToString();
      debugPrint("[INFO] OCR 응답 상태: ${response.statusCode}");
      debugPrint("[INFO] OCR 응답 내용: $responseBody");

      if (response.statusCode == 200) {
        final result = jsonDecode(responseBody);
        final isValid = result['isValid'] as bool;
        debugPrint("[INFO] OCR 검증 결과: $isValid");

        if (result.containsKey('extractedText')) {
          debugPrint("[DEBUG] 추출된 텍스트: ${result['extractedText']}");
        }

        return isValid;
      } else {
        debugPrint("[ERROR] OCR 서버 오류 (${response.statusCode}): $responseBody");
        return false;
      }
    } catch (e) {
      debugPrint("[ERROR] OCR 검증 중 에러 발생: $e");
      return false;
    }
  }

  // 포트폴리오 파일 선택
  Future<void> _pickPortfolioFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();

        if (fileSize > 200 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('파일 크기는 200MB 이하여야 합니다.')),
            );
          }
          return;
        }

        setState(() {
          _portfolioFiles.clear();
          _portfolioFileNames.clear();
          _portfolioFilePaths.clear();
          _portfolioFiles.add(file);
          _portfolioFileNames.add(result.files.single.name);
          _portfolioFilePaths.add(file.path);
        });

        // 캐시 저장
        _saveCachedData();

        // 포트폴리오는 OCR 검증 없이 바로 추가 (저장 시 업로드)
      }
    } catch (e) {
      debugPrint('파일 선택 오류: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('파일 선택 중 오류가 발생했습니다.')),
        );
      }
    }
  }

  // 자격증 파일 삭제
  Future<void> _removeCertificateFile(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;

    // DB에서 삭제
    final deleteResponse = await http.delete(
      Uri.parse('$serverUrl/deleteFile/$userId/certificate'),
    );

    if (deleteResponse.statusCode == 200) {
      setState(() {
        if (index < _certificateFiles.length) {
          _certificateFiles.removeAt(index);
        }
        if (index < _certificateFileNames.length) {
          _certificateFileNames.removeAt(index);
        }
        if (index < _certificateFilePaths.length) {
          _certificateFilePaths.removeAt(index);
        }
      });
      _saveCachedData();
      debugPrint('✅ 자격증 파일 삭제 완료');
    }
  }

  // 포트폴리오 파일 삭제
  Future<void> _removePortfolioFile(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;

    // DB에서 삭제
    final deleteResponse = await http.delete(
      Uri.parse('$serverUrl/deleteFile/$userId/portfolio'),
    );

    if (deleteResponse.statusCode == 200) {
      setState(() {
        if (index < _portfolioFiles.length) {
          _portfolioFiles.removeAt(index);
        }
        if (index < _portfolioFileNames.length) {
          _portfolioFileNames.removeAt(index);
        }
        if (index < _portfolioFilePaths.length) {
          _portfolioFilePaths.removeAt(index);
        }
      });
      _saveCachedData();
      debugPrint('✅ 포트폴리오 파일 삭제 완료');
    }
  }

  // 자격증 파일 업로드 (저장 시에만 호출)
  Future<void> _uploadCertificateFile(File file) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      if (userId.isEmpty) {
        throw Exception('사용자 정보를 찾을 수 없습니다');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.itlab.io.kr/user_career_input4/uploadFiles'),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = 'certificate';

      final filename = file.path.split('/').last;
      final ext = filename.toLowerCase();

      String contentType;
      if (ext.endsWith('.pdf')) {
        contentType = 'application/pdf';
      } else if (ext.endsWith('.png')) {
        contentType = 'image/png';
      } else {
        contentType = 'image/jpeg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: filename,
          contentType: MediaType.parse(contentType),
        ),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final resp = await http.Response.fromStream(response);
        final json = jsonDecode(resp.body);
        debugPrint('✅ 자격증 파일 업로드 성공: ${json['fileId']}');
      } else {
        throw Exception('파일 업로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('파일 업로드 오류: $e');
      rethrow;
    }
  }

  // 포트폴리오 파일 업로드 (저장 시에만 호출)
  Future<void> _uploadPortfolioFile(File file) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;

      if (userId.isEmpty) {
        throw Exception('사용자 정보를 찾을 수 없습니다');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.itlab.io.kr/user_career_input4/uploadFiles'),
      );

      request.fields['userId'] = userId;
      request.fields['fileType'] = 'portfolio';

      final filename = file.path.split('/').last;
      final ext = filename.toLowerCase();

      String contentType;
      if (ext.endsWith('.pdf')) {
        contentType = 'application/pdf';
      } else if (ext.endsWith('.png')) {
        contentType = 'image/png';
      } else {
        contentType = 'image/jpeg';
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: filename,
          contentType: MediaType.parse(contentType),
        ),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final resp = await http.Response.fromStream(response);
        final json = jsonDecode(resp.body);
        debugPrint('✅ 포트폴리오 파일 업로드 성공: ${json['fileId']}');
      } else {
        throw Exception('파일 업로드 실패: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('파일 업로드 오류: $e');
      rethrow;
    }
  }

  // 자격증 파일들 일괄 업로드
  Future<void> _uploadCertificateFiles() async {
    if (_certificateFiles.isEmpty) return;

    // DB에 이미 파일이 있는지 확인
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    final checkResponse = await http.get(
      Uri.parse('$serverUrl/checkFile/$userId/certificate'),
    );

    if (checkResponse.statusCode == 200) {
      final checkData = jsonDecode(checkResponse.body);
      if (checkData['exists'] == true) {
        debugPrint('✅ 자격증 파일이 이미 존재합니다. 업로드 생략');
        return;
      }
    }

    for (var file in _certificateFiles) {
      await _uploadCertificateFile(file);
    }
  }

  // 포트폴리오 파일들 일괄 업로드
  Future<void> _uploadPortfolioFiles() async {
    if (_portfolioFiles.isEmpty) return;

    // DB에 이미 파일이 있는지 확인
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? widget.userId;
    final checkResponse = await http.get(
      Uri.parse('$serverUrl/checkFile/$userId/portfolio'),
    );

    if (checkResponse.statusCode == 200) {
      final checkData = jsonDecode(checkResponse.body);
      if (checkData['exists'] == true) {
        debugPrint('✅ 포트폴리오 파일이 이미 존재합니다. 업로드 생략');
        return;
      }
    }

    for (var file in _portfolioFiles) {
      await _uploadPortfolioFile(file);
    }
  }

  // 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (stepIndex) {
      case 0:
        return companyNameController.text.trim().isNotEmpty;
      case 1:
        return selectedStartDate != null &&
            (isCurrentlyWorking || selectedEndDate != null);
      case 2:
        return taskController.text.trim().isNotEmpty;
      case 3:
        return true; // 입력 내용 확인은 항상 다음으로 진행 가능
      case 4:
        return true; // 자격증은 선택사항
      case 5:
        return true; // 포트폴리오는 선택사항
      default:
        return false;
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() async {
    print('🔵 [_nextStep] 호출됨 - stepIndex: $stepIndex, _isNextButtonEnabled: $_isNextButtonEnabled');

    if (!_isNextButtonEnabled) {
      print('❌ [_nextStep] 다음 버튼 비활성화 상태 - 리턴');
      return;
    }

    // 현재 스텝의 데이터 저장
    _saveCachedData();
    print('💾 [_nextStep] 캐시 저장 완료');

    if (stepIndex < 5) {
      // 현재 스텝에서 포커스 해제
      if (stepIndex == 0) {
        companyNameFocusNode.unfocus();
      } else if (stepIndex == 2) {
        taskFocusNode.unfocus();
      }

      // setState를 통해 stepIndex 증가 및 UI 강제 업데이트
      setState(() {
        // stepIndex == 2 (담당업무 입력)에서 3 (경력 확인)으로 넘어갈 때
        // 현재 입력 중인 경력을 careers 리스트에 추가 (DB 저장은 경력 확인 페이지에서 '다음' 클릭 시)
        if (stepIndex == 2) {
          print('✅ [_nextStep] stepIndex == 2 조건 충족 - 경력 리스트에 추가 (현재 stepIndex: $stepIndex)');
          _saveCurrentCareer();
          print('📝 [_nextStep] _saveCurrentCareer() 호출 완료 - careers.length: ${careers.length}');
        }

        stepIndex++;
        print('🔄 [_nextStep] setState 완료 - 새로운 stepIndex: $stepIndex, careers.length: ${careers.length}');
      });

      // 스크롤 초기화
      if (_verticalScrollController.hasClients) {
        _verticalScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }

      // 다음 스텝으로 이동 시 포커스 설정
      if (stepIndex == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            companyNameFocusNode.requestFocus();
          }
        });
      } else if (stepIndex == 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            taskFocusNode.requestFocus();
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

    // stepIndex가 3(경력 확인 페이지)이면 학력 입력 페이지로 이동
    if (stepIndex == 3) {
      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_1');
        debugPrint('📍 진행 상태 되돌림: career_1 (학력 입력)');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserEducationInput(
              userId: userId,
              initialStep: 4, // 졸업증명서 페이지로 이동
            ),
          ),
        );
      }
      return;
    }

    if (stepIndex > 0) {
      // 현재 스텝에서 포커스 해제
      if (stepIndex == 0) {
        companyNameFocusNode.unfocus();
      } else if (stepIndex == 2) {
        taskFocusNode.unfocus();
      }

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

      // 이전 스텝으로 이동 시 포커스 설정
      if (stepIndex == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            companyNameFocusNode.requestFocus();
          }
        });
      } else if (stepIndex == 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            taskFocusNode.requestFocus();
          }
        });
      }
    } else {
      // 수정 모드이고 첫 번째 스텝이면 profile_user.dart로 이동
      if (widget.isEditMode) {
        if (mounted) {
          Navigator.pop(context, true);
        }
        return;
      }

      await _saveCachedData();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? widget.userId;
      if (userId.isNotEmpty) {
        await prefs.setString('career_input_progress_$userId', 'career_1');
        debugPrint('📍 진행 상태 되돌림: career_1 (학력 입력)');
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => UserEducationInput(userId: userId),
          ),
        );
      }
    }
  }

  Widget _buildBottomButton() {
    // fileUploadOnly 모드일 때는 stepIndex가 4 또는 5일 때 마지막 스텝
    final isLastStep = widget.fileUploadOnly
        ? (stepIndex == 4 || stepIndex == 5)
        : (stepIndex == 5);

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
                  onPressed: _isSaving || !_isNextButtonEnabled || _isOcrProcessing
                      ? null
                      : (isLastStep
                          ? () async {
                              final success = await saveDataToServer();

                              // 저장 성공 시에만 화면 이동
                              if (!success) {
                                return; // 저장 실패 시 화면 이동 안 함
                              }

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
                                  Navigator.pop(context, true);
                                }
                                return;
                              }

                              final prefs =
                                  await SharedPreferences.getInstance();
                              final userId =
                                  prefs.getString('userId') ?? widget.userId;
                              if (userId.isNotEmpty) {
                                await prefs.setString(
                                    'career_input_progress_$userId',
                                    'career_2_2');
                                debugPrint('📍 진행 상태 저장: career_2_2');
                              }

                              if (mounted) {
                                // 포트폴리오 업로드 후 바로 다음 페이지로 이동
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const UserCareerInputJob(),
                                  ),
                                );
                              }
                            }
                          : (stepIndex == 4
                              ? () async {
                                  // 자격증 페이지에서 '저장' 버튼 클릭 시 DB에 저장
                                  print('🔵 [자격증 페이지] 저장 버튼 클릭');

                                  setState(() {
                                    _isSaving = true;
                                  });

                                  try {
                                    // 자격증 파일 업로드
                                    await _uploadCertificateFiles();
                                    print('✅ [자격증 페이지] 자격증 DB 저장 완료');

                                    setState(() {
                                      _isSaving = false;
                                    });

                                    // 수정 모드이면 팝업 없이 다음 스텝으로 이동
                                    if (widget.isEditMode) {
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
                                      return;
                                    }

                                    // 신규 등록 모드일 때는 체크포인트 팝업 표시
                                    setState(() {
                                      _checkPointStep = 1; // 포트폴리오 팝업
                                    });
                                    _showCheckPointPopupWithButtons();
                                  } catch (e) {
                                    print('❌ [자격증 페이지] 자격증 DB 저장 실패: $e');

                                    setState(() {
                                      _isSaving = false;
                                    });

                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text("저장 중 오류가 발생했습니다: $e")),
                                      );
                                    }
                                  }
                                }
                              : (stepIndex == 2
                              ? () {
                                  // 담당업무 입력 후 입력 내용 확인 스텝으로 이동
                                  setState(() {
                                    stepIndex++;
                                  });
                                  if (_verticalScrollController.hasClients) {
                                    _verticalScrollController.animateTo(
                                      0,
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                }
                              : (stepIndex == 3
                                  ? () async {
                                      print('🔵 [경력 확인 페이지] 다음 버튼 클릭');

                                      // 경력 확인 페이지에서 '다음' 클릭 시 항상 DB에 저장
                                      print('✅ [경력 확인 페이지] DB 저장 시작 - careers.length: ${careers.length}');

                                      setState(() {
                                        _isSaving = true;
                                      });

                                      try {
                                        // DB에 저장
                                        await _saveCareersToDB();

                                        setState(() {
                                          _isCareerSavedToDB = true;
                                          _isSaving = false;
                                        });

                                        print('✅ [경력 확인 페이지] 경력 DB 저장 완료');
                                      } catch (e) {
                                        print('❌ [경력 확인 페이지] 경력 DB 저장 실패: $e');

                                        setState(() {
                                          _isSaving = false;
                                        });

                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    "저장 중 오류가 발생했습니다: $e")),
                                          );
                                        }
                                        return; // 저장 실패 시 진행 안 함
                                      }

                                      // 수정 모드이면 체크포인트 팝업 없이 다음 스텝으로 이동
                                      if (widget.isEditMode) {
                                        setState(() {
                                          stepIndex++;
                                        });
                                        if (_verticalScrollController
                                            .hasClients) {
                                          _verticalScrollController.animateTo(
                                            0,
                                            duration: const Duration(
                                                milliseconds: 300),
                                            curve: Curves.easeOut,
                                          );
                                        }
                                        return;
                                      }

                                      // 신규 등록 모드일 때만 체크포인트 팝업 표시
                                      setState(() {
                                        _checkPointStep = 0;
                                      });
                                      _showCheckPointPopupWithButtons();
                                    }
                                  : _nextStep)))),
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
                      : _isOcrProcessing
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 16.w,
                                  height: 16.h,
                                  child: Lottie.asset(
                                    'assets/lottie/loading_ui.json',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  "문서 검증 중...",
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'NotoSansKR',
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              (isLastStep ||
                                      stepIndex == 4 ||
                                      (widget.fileUploadOnly &&
                                          (stepIndex == 4 || stepIndex == 5)))
                                  ? "저장"
                                  : "다음",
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

  // 체크포인트 스텝별 데이터
  Map<String, dynamic> _getCheckPointStepData(int step) {
    // 자격증 캐시/파일 확인 - 파일명 또는 실제 파일이 있으면 true
    final hasCachedCertificate = _certificateFileNames.isNotEmpty || _certificateFiles.isNotEmpty;
    // 포트폴리오 캐시/파일 확인 - 파일명 또는 실제 파일이 있으면 true
    final hasCachedPortfolio = _portfolioFileNames.isNotEmpty || _portfolioFiles.isNotEmpty;

    debugPrint('🔍 [체크포인트] step=$step');
    debugPrint('   - _certificateFileNames: $_certificateFileNames (isEmpty: ${_certificateFileNames.isEmpty})');
    debugPrint('   - _certificateFiles: ${_certificateFiles.length}개 (isEmpty: ${_certificateFiles.isEmpty})');
    debugPrint('   - hasCachedCertificate: $hasCachedCertificate');
    debugPrint('   - _portfolioFileNames: $_portfolioFileNames (isEmpty: ${_portfolioFileNames.isEmpty})');
    debugPrint('   - _portfolioFiles: ${_portfolioFiles.length}개 (isEmpty: ${_portfolioFiles.isEmpty})');
    debugPrint('   - hasCachedPortfolio: $hasCachedPortfolio');

    final steps = [
      {
        'title': hasCachedCertificate
            ? '이미 등록하신 자격증 정보가 있으시네요!'
            : '자랑하고 싶은 자격증 정보가 있나요?',
        'items': hasCachedCertificate
            ? [
                {'text': '수정 안해요!', 'hasCertificate': false},
                {'text': '자격증을 수정해요', 'hasCertificate': true},
              ]
            : [
                {'text': '아니요!', 'hasCertificate': false},
                {'text': '자격증이 있어요!', 'hasCertificate': true},
              ],
      },
      {
        'title':
            hasCachedPortfolio ? '이미 등록하신 포트폴리오가 있으시네요!' : '준비된 포트폴리오 자료가 있나요?',
        'items': hasCachedPortfolio
            ? [
                {'text': '수정 안해요!', 'hasPortfolio': false},
                {'text': '포트폴리오를 수정해요', 'hasPortfolio': true},
              ]
            : [
                {'text': '아니요!', 'hasPortfolio': false},
                {'text': '포트폴리오가 있어요!', 'hasPortfolio': true},
              ],
      },
    ];
    return steps[step];
  }

  // 체크포인트 "아니요!" 버튼 핸들러
  void _handleCheckPointNo() {
    if (_checkPointStep < 1) {
      // 다음 스텝으로 이동
      setState(() {
        _checkPointStep++;
      });
      // 다음 팝업 표시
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
    if (_checkPointStep == 0) {
      // 자격증 업로드 스텝으로 이동
      if (mounted) {
        setState(() {
          stepIndex = 4; // 자격증 업로드 스텝
        });

        // 진행 상태 저장
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? widget.userId;
        if (userId.isNotEmpty) {
          await prefs.setString('career_input_progress_$userId', 'career_4');
          debugPrint('📍 진행 상태 저장: career_4 (자격증 업로드)');
        }

        if (_verticalScrollController.hasClients) {
          _verticalScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } else if (_checkPointStep == 1) {
      // 포트폴리오 업로드 스텝으로 이동
      if (mounted) {
        setState(() {
          stepIndex = 5; // 포트폴리오 업로드 스텝
        });
        // 진행 상태 저장
        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId') ?? widget.userId;
        if (userId.isNotEmpty) {
          await prefs.setString('career_input_progress_$userId', 'career_5');
          debugPrint('📍 진행 상태 저장: career_5 (포트폴리오 업로드)');
        }
        if (_verticalScrollController.hasClients) {
          _verticalScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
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
      onYesTap: () {
        _handleCheckPointYes(stepData);
      },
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
        preferredSize: Size.fromHeight(60.0 + navBottomPadding),
        child: TopNavigationBarNomalForm(
          title: '프로필 정보',
          isScrolled: _isScrolled,
          bottomPadding: navBottomPadding,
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
                          fontFamily: 'NotoSansKR',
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
        ],
      ),
    );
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

class _YearMonthPickerState extends State<_YearMonthPicker>
    with TickerProviderStateMixin {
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
          border: isSelected
              ? Border.all(
                  color: Colors.grey.shade300,
                  width: 1,
                )
              : null,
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
