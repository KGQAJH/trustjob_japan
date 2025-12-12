import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../components/top_navigation_bar_nomal_form.dart';
import 'dart:io';
import 'package:trustjob/config/app_config.dart'; // ✅ 환경 설정 import

class JobPostCreatePage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final String postMode; // '함께해요' or '도와드림' or '수정'
  final String? postId; // 수정 모드일 때 게시글 ID
  const JobPostCreatePage({
    super.key,
    required this.currentUserType,
    this.postMode = '함께해요', // 기본값: 함께해요
    this.postId, // 수정 모드일 때 전달
  });

  @override
  State<JobPostCreatePage> createState() => _JobPostCreatePageState();
}

class _JobPostCreatePageState extends State<JobPostCreatePage> {
  int _currentStep = 1;
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  // 폼 데이터
  String _workType = ''; // 'short_term', 'freelancer', 'errand'
  String _workStyle = ''; // '상관없음', '출근', '재택근무'
  String _workDays = ''; // '상관없음', '평일만', '주말 포함'
  DateTime? _startDate; // 출근 희망 날짜
  String _salaryType = ''; // '시급', '일급', '건당'
  File? _selectedImage; // 선택된 이미지
  bool _agreedToTerms = false; // 동의 체크
  String _userLocation = ''; // 사용자 위치 정보

  // 수정 모드에서 기존 이미지 정보 저장
  String? _existingImageUrl;
  String? _existingImageKey;

  // 스텝 3 상태 관리
  bool _workStyleExpanded = true; // 근무 형태 탭 박스 열림 상태
  bool _workDaysExpanded = false; // 근무 가능 요일 탭 박스 열림 상태
  bool _dateExpanded = false; // 출근 희망 날짜 탭 박스 열림 상태
  bool _salaryExpanded = false; // 급여 형태 탭 박스 열림 상태

  // 스크롤 컨트롤러 (스텝 3용)
  final ScrollController _step3ScrollController = ScrollController();

  // 스텝 7 상태 관리
  final ScrollController _imageScrollController = ScrollController();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _salaryFocusNode = FocusNode();
  final FocusNode _descriptionFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // currentUserType 확인 및 설정
    _checkCurrentUserType();

    // 위치 정보 가져오기 (약간의 지연 후 실행)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchUserLocation();

      // 수정 모드일 때 기존 게시글 데이터 로드
      if (widget.postMode == '수정' && widget.postId != null) {
        _loadPostData();
      }
    });

    // 포커스 리스너 추가
    _titleFocusNode.addListener(_onFocusChange);
    _salaryFocusNode.addListener(_onFocusChange);
    _descriptionFocusNode.addListener(_onFocusChange);
  }

  // currentUserType 확인 및 설정
  Future<void> _checkCurrentUserType() async {
    final prefs = await SharedPreferences.getInstance();
    final String? storedUserType = prefs.getString('currentUserType');

    if (storedUserType != null && storedUserType != widget.currentUserType) {
      print(
          '⚠️ currentUserType 불일치: widget=${widget.currentUserType}, stored=$storedUserType');
      // SharedPreferences의 값을 우선시
      if (mounted) {
        setState(() {
          // widget.currentUserType은 변경할 수 없으므로 로그만 출력
        });
      }
    }
  }

  // SharedPreferences에서 currentUserType 가져오기
  Future<String> _getCurrentUserType() async {
    final prefs = await SharedPreferences.getInstance();
    final String? storedUserType = prefs.getString('currentUserType');
    return storedUserType ?? widget.currentUserType;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _step3ScrollController.dispose();
    _imageScrollController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _salaryController.dispose();
    _titleFocusNode.dispose();
    _salaryFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled = _scrollController.position.pixels > 10;
    if (scrolled != _isScrolled) {
      setState(() => _isScrolled = scrolled);
    }
  }

  // 포커스 상태 변경 리스너
  void _onFocusChange() {
    setState(() {}); // 포커스 상태 변경 시 UI 업데이트
  }

  // 스텝 3 자동 스크롤 메서드들
  void _scrollToWorkDays() {
    if (_currentStep == 3) {
      _scrollController.animateTo(
        200.h, // 근무 가능 요일 영역으로 스크롤
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToDateSelection() {
    if (_currentStep == 3) {
      _scrollController.animateTo(
        400.h, // 출근 희망 날짜 영역으로 스크롤
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToSalarySelection() {
    if (_currentStep == 3) {
      // 키보드 높이를 고려한 스크롤 위치 계산
      final screenHeight = MediaQuery.of(context).size.height;

      // 급여 입력창이 화면 중앙에 오도록 스크롤
      final scrollPosition = (screenHeight * 0.8)
          .clamp(0.0, _scrollController.position.maxScrollExtent);

      _scrollController.animateTo(
        scrollPosition,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );

      // 급여 입력창에 포커스 (키보드가 올라온 후)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _salaryFocusNode.requestFocus();
      });
    }
  }

  // 키보드 고려 스크롤 조정
  void _adjustScrollForKeyboard() {
    // 키보드 높이를 고려한 스크롤 위치 계산
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    if (keyboardHeight > 0) {
      // 키보드가 올라왔을 때 입력창이 보이도록 스크롤
      double scrollPosition;

      switch (_currentStep) {
        case 2: // 제목 입력
          scrollPosition = (screenHeight * 0.3)
              .clamp(0.0, _scrollController.position.maxScrollExtent);
          break;
        case 3: // 급여 입력
          scrollPosition = (screenHeight * 0.6)
              .clamp(0.0, _scrollController.position.maxScrollExtent);
          break;
        case 5: // 설명 입력
          scrollPosition = (screenHeight * 0.4)
              .clamp(0.0, _scrollController.position.maxScrollExtent);
          break;
        default:
          scrollPosition = (screenHeight * 0.5)
              .clamp(0.0, _scrollController.position.maxScrollExtent);
      }

      _scrollController.animateTo(
        scrollPosition,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // 급여 입력 포맷팅 (숫자만 입력 가능, 자동 콤마 추가)
  void _formatSalaryInput(String value) {
    // 숫자만 추출
    String numbersOnly = value.replaceAll(RegExp(r'[^0-9]'), '');

    // 빈 문자열이면 그대로 설정
    if (numbersOnly.isEmpty) {
      _salaryController.text = '';
      _salaryController.selection = TextSelection.collapsed(offset: 0);
      return;
    }

    // 숫자를 정수로 변환
    int number = int.parse(numbersOnly);

    // 콤마 포맷팅
    String formatted = number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );

    // 텍스트 업데이트
    _salaryController.text = formatted;

    // 커서 위치를 끝으로 이동
    _salaryController.selection =
        TextSelection.collapsed(offset: formatted.length);
  }

  // 주소를 시/군/구까지만 추출 (job_post_list와 동일)
  String _extractLocalAddress(String fullAddress) {
    if (fullAddress.isEmpty) return '위치 정보 없음';

    // 시/군/구 추출 로직 (마지막에 오는 것을 찾음)
    final patterns = ['시 ', '군 ', '구 '];
    int lastIndex = -1;
    String lastPattern = '';

    for (var pattern in patterns) {
      final index = fullAddress.lastIndexOf(pattern);
      if (index != -1 && index > lastIndex) {
        lastIndex = index;
        lastPattern = pattern;
      }
    }

    if (lastIndex != -1) {
      // 공백 제거하고 반환
      return fullAddress.substring(0, lastIndex + lastPattern.trim().length);
    }

    return fullAddress;
  }

  // 사용자 위치 정보 가져오기 (my_info_page.dart 방식 참고)
  Future<void> _fetchUserLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final String? storedUserType = prefs.getString('currentUserType');
      final String userType = storedUserType ?? widget.currentUserType;

      print(
          '🔍 위치 정보 가져오기: userId=$userId, corpId=$corpId, currentUserType=$userType');

      if (userType == 'corp' && corpId.isNotEmpty) {
        // 기업 정보 조회
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/InquireCorp/$corpId'),
        );

        print('📍 Corp API 응답: ${response.statusCode}');

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body);
          // my_info_page.dart와 동일한 구조로 파싱
          final userData = json['data']?['users'];
          if (userData != null) {
            // address 필드 사용 (location_text보다 우선)
            final location = userData['address']?.toString() ??
                userData['location_text']?.toString() ??
                '';

            print('✅ Corp 위치 정보: $location');

            if (mounted) {
              setState(() {
                _userLocation = location;
              });
            }
          }
        }
      } else if (userType == 'user' && userId.isNotEmpty) {
        // 사용자 정보 조회
        final response = await http.get(
          Uri.parse('${AppConfig.apiBaseUrl}/InquireUser/$userId'),
        );

        print('📍 User API 응답: ${response.statusCode}');

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body);
          // my_info_page.dart와 동일한 구조로 파싱
          final userData = json['data']?['users'];
          if (userData != null) {
            // address 필드 사용 (location_text보다 우선)
            final location = userData['address']?.toString() ??
                userData['location_text']?.toString() ??
                '';

            print('✅ User 위치 정보: $location');

            if (mounted) {
              setState(() {
                _userLocation = location;
              });
            }
          }
        }
      }
    } catch (e) {
      print('❌ 사용자 위치 정보 가져오기 실패: $e');
    }
  }

  // 수정 모드일 때 기존 게시글 데이터 로드
  Future<void> _loadPostData() async {
    try {
      print('🔄 수정 모드: 게시글 데이터 로드 시작 - postId: ${widget.postId}');

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final String? storedUserType = prefs.getString('currentUserType');
      final String userType = storedUserType ?? widget.currentUserType;

      // API 호출하여 게시글 데이터 가져오기
      final url = Uri.parse(
          '${AppConfig.apiBaseUrl}/job_posts/${widget.postId}?user_id=${userType == 'user' ? userId : ''}&user_type=$userType&corp_id=${userType == 'corp' ? corpId : ''}');
      final response = await http.get(url);

      print('📡 게시글 조회 응답: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        print('✅ 게시글 데이터 로드 성공: $data');

        // 활성 지원자가 있는지 확인 (applyInfo가 존재하고 status가 'rejected'가 아닌 경우)
        final applyInfo = data['applyInfo'] as Map<String, dynamic>?;
        final applyStatus = applyInfo?['status']?.toString();

        if (applyInfo != null && applyInfo['id'] != null && applyStatus != 'rejected') {
          // 활성 지원자가 있는 경우 수정 불가
          print('⚠️ 지원자가 있는 게시글은 수정할 수 없습니다.');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('지원자가 있는 게시글은 수정할 수 없습니다.'),
                backgroundColor: Colors.red,
              ),
            );
            Navigator.of(context).pop(); // 수정 페이지 닫기
          }
          return;
        }

        if (mounted) {
          setState(() {
            // Step 1: 작업 유형
            _workType = data['type']?.toString() ?? '';

            // Step 2: 제목
            _titleController.text = data['title']?.toString() ?? '';

            // Step 3: 상세 정보
            _workStyle = data['work_style']?.toString() ?? '';
            _workDays = data['work_days']?.toString() ?? '';

            // 수정 모드에서는 모든 드롭다운을 자동으로 열어둠
            _workStyleExpanded = true;
            _workDaysExpanded = true;

            // 날짜 파싱
            final workDateFrom = data['work_date_from']?.toString();
            if (workDateFrom != null && workDateFrom.isNotEmpty) {
              try {
                _startDate = DateTime.parse(workDateFrom);
                _dateExpanded = true; // 날짜가 있으면 드롭다운 열기
              } catch (e) {
                print('⚠️ 날짜 파싱 실패: $e');
              }
            }

            // 급여 정보 (DB enum → 한글 변환)
            final payUnit = data['pay_unit']?.toString() ?? '';
            switch (payUnit) {
              case 'hour':
                _salaryType = '시급';
                break;
              case 'day':
                _salaryType = '일급';
                break;
              case 'task':
                _salaryType = '건당';
                break;
              default:
                _salaryType = '시급';
            }

            // 급여 금액 (콤마 포맷팅)
            final payAmount = data['pay_amount'];
            if (payAmount != null) {
              final amount = payAmount.toString().replaceAllMapped(
                    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                    (Match m) => '${m[1]},',
                  );
              _salaryController.text = amount;
              _salaryExpanded = true; // 급여가 있으면 드롭다운 열기
            }

            // Step 4: 이미지 정보 저장 (수정 시 기존 이미지 삭제를 위해)
            _existingImageUrl = data['image_url']?.toString();
            _existingImageKey = data['image_key']?.toString();
            if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) {
              print(
                  'ℹ️ 기존 이미지 저장: URL=$_existingImageUrl, Key=$_existingImageKey');
            }

            // Step 5: 설명
            _descriptionController.text = data['content']?.toString() ?? '';

            // Step 6: 동의는 수정 모드에서 자동으로 체크
            _agreedToTerms = true;

            print('✅ 모든 폼 데이터 로드 완료');
            print('  - 근무형태: $_workStyle');
            print('  - 근무요일: $_workDays');
            print('  - 날짜: $_startDate');
            print('  - 급여타입: $_salaryType');
            print('  - 급여금액: ${_salaryController.text}');
          });
        }
      } else {
        print('❌ 게시글 데이터 로드 실패: ${response.statusCode}');
        print('응답 내용: ${response.body}');
      }
    } catch (e) {
      print('❌ 게시글 데이터 로드 오류: $e');
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    setState(() {
      _currentStep++;
      _isScrolled = false; // 스크롤 상태 초기화
    });
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // 이전 스텝으로 이동
  void _previousStep() {
    if (_currentStep > 1) {
      setState(() {
        _currentStep--;
        _isScrolled = false; // 스크롤 상태 초기화
      });
    } else {
      Navigator.pop(context);
    }
  }

  // 현재 스텝에서 다음 버튼 활성화 여부
  bool get _isNextButtonEnabled {
    switch (_currentStep) {
      case 1:
        return _workType.isNotEmpty;
      case 2:
        return _titleController.text.trim().isNotEmpty;
      case 3:
        return _workStyle.isNotEmpty &&
            _workDays.isNotEmpty &&
            _startDate != null &&
            _salaryType.isNotEmpty &&
            _salaryController.text.trim().isNotEmpty;
      case 4:
        return true; // 사진은 선택사항
      case 5:
        return _descriptionController.text.trim().isNotEmpty;
      case 6:
        return _agreedToTerms;
      default:
        return true;
    }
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 본문
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: navHeight),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Padding(
                      padding: EdgeInsets.all(20.r),
                      child: _buildStepContent(),
                    ),
                  ),
                ),
                // 하단 다음 버튼
                _buildBottomButton(),
              ],
            ),
          ),

          // 스크롤 그라데이션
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

          // 상단 네비게이션
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FutureBuilder<String>(
              future: _getCurrentUserType(),
              builder: (context, snapshot) {
                final userType = snapshot.data ?? widget.currentUserType;
                // 수정 모드일 때는 "수정하기", 그 외에는 기존대로 표시
                final String title = widget.postMode == '수정'
                    ? '수정하기'
                    : (widget.postMode == '도와드림' ? '도와드림' : '함께 해요');
                return TopNavigationBarNomalForm(
                  title: title,
                  isScrolled: _isScrolled,
                  onBack: () => Navigator.of(context).pop(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 스텝별 컨텐츠
  Widget _buildStepContent() {
    switch (_currentStep) {
      case 1:
        return _buildStep1();
      case 2:
        return _buildStep2();
      case 3:
        return _buildStep3();
      case 4:
        return _buildStep4();
      case 5:
        return _buildStep5();
      case 6:
        return _buildStep6();
      default:
        return Center(
          child: Text(
            '스텝 $_currentStep (개발 중)',
            style: TextStyle(fontSize: 16.sp),
          ),
        );
    }
  }

  // 스텝 1: 작업 유형 선택
  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '무슨 종류의 일을 하고싶으신가요?',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        _buildWorkTypeCard(
          type: 'short_term',
          title: '단기 아르바이트',
          description: '짧게 아르바이트로 일하거나 모집 하고싶어요!',
          icon: 'assets/icon_img/gicjob/type_alba.png',
          borderColor: const Color(0xFFFF6B35),
          isSelected: _workType == 'short_term',
          onTap: () => setState(() => _workType = 'short_term'),
        ),
        SizedBox(height: 16.h),
        _buildWorkTypeCard(
          type: 'freelancer',
          title: '프로젝트',
          description: '장/단기 프로젝트를 진행하거나 해주실 분을 구해요!',
          icon: 'assets/icon_img/gicjob/type_project.png',
          borderColor: const Color(0xFF6DD075),
          isSelected: _workType == 'freelancer',
          onTap: () => setState(() => _workType = 'freelancer'),
        ),
        SizedBox(height: 16.h),
        _buildWorkTypeCard(
          type: 'errand',
          title: '심부름',
          description: '간단한 일을 맡기거나 하고싶어요!',
          icon: 'assets/icon_img/gicjob/type_one_time.png',
          borderColor: const Color(0xFF4A90E2),
          isSelected: _workType == 'errand',
          onTap: () => setState(() => _workType = 'errand'),
        ),
      ],
    );
  }

  // 스텝 2: 제목 입력
  Widget _buildStep2() {
    // 스텝 2 진입 시 키보드 자동 올라오기 및 포커싱
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentStep == 2) {
        _titleFocusNode.requestFocus();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '어떤 일을 하고싶은지 간략하게 적어주세요!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _titleFocusNode.hasFocus
                  ? Colors.black
                  : Colors.grey.shade300,
              width: _titleFocusNode.hasFocus ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: TextField(
            controller: _titleController,
            focusNode: _titleFocusNode,
            maxLines: 3,
            maxLength: 150,
            buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
            decoration: InputDecoration(
              hintText: '예: 카페 알바, 웹사이트 제작, 배달 등',
              hintStyle: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[500],
                fontFamily: 'NotoSansKR',
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.all(16.r),
            ),
            style: TextStyle(
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
            ),
            onChanged: (value) {
              setState(() {}); // 버튼 활성화 상태 업데이트
            },
            onTap: () {
              setState(() {}); // 포커스 상태 업데이트
              // 키보드가 올라올 때를 고려한 스크롤 조정
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _adjustScrollForKeyboard();
              });
            },
          ),
        ),
        SizedBox(height: 8.h),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${_titleController.text.length}/150',
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: 'NotoSansKR',
              color: _titleController.text.length >= 150
                  ? Colors.red
                  : Colors.grey.shade500,
            ),
          ),
        ),
      ],
    );
  }

  // 스텝 3: 제가 원하는건요..!
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '제가 원하는건요..!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),

        // 근무 형태 (페이지 진입 시 열려있음)
        _buildExpandableSection(
          title: '근무 형태',
          isExpanded: _workStyleExpanded,
          onToggle: () => setState(() {
            _workStyleExpanded = !_workStyleExpanded;
            if (!_workStyleExpanded && _workStyle.isNotEmpty) {
              _workDaysExpanded = true; // 근무형태 선택 시 다음 드롭박스 열림
            }
          }),
          child: _buildWorkStyleOptions(),
        ),

        SizedBox(height: 16.h),

        // 근무 가능 요일 (근무형태 선택 시 자동으로 열림)
        if (_workStyle.isNotEmpty)
          _buildExpandableSection(
            title: '근무 가능 요일',
            isExpanded: _workDaysExpanded,
            onToggle: () => setState(() {
              _workDaysExpanded = !_workDaysExpanded;
              if (!_workDaysExpanded && _workDays.isNotEmpty) {
                _dateExpanded = true; // 근무요일 선택 시 다음 드롭박스 열림
              }
            }),
            child: _buildWorkDaysOptions(),
          ),

        SizedBox(height: 16.h),

        // 출근 희망 날짜 (근무요일 선택 시 자동으로 열림)
        if (_workDays.isNotEmpty)
          _buildExpandableSection(
            title: _workType == 'short_term' ? '출근 희망 날짜' : '진행 가능 날짜',
            isExpanded: _dateExpanded,
            onToggle: () => setState(() => _dateExpanded = !_dateExpanded),
            child: _buildDateSelection(),
          ),

        SizedBox(height: 16.h),

        // 급여 형태 (날짜 선택 시 자동으로 열림)
        if (_startDate != null)
          _buildExpandableSection(
            title: '급여 형태',
            isExpanded: _salaryExpanded,
            onToggle: () => setState(() => _salaryExpanded = !_salaryExpanded),
            child: _buildSalarySelection(),
          ),

        // 키보드 고려 하단 여백
        SizedBox(height: 300.h),
      ],
    );
  }

  // 확장 가능한 섹션
  Widget _buildExpandableSection({
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          // 헤더
          GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: EdgeInsets.all(16.r),
              child: Row(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey[600],
                  ),
                ],
              ),
            ),
          ),
          // 내용
          if (isExpanded)
            Container(
              padding: EdgeInsets.fromLTRB(16.r, 0, 16.r, 16.r),
              child: child,
            ),
        ],
      ),
    );
  }

  // 근무 형태 옵션 (가로형태로 3개 배치)
  Widget _buildWorkStyleOptions() {
    final options = ['상관없음', '출근', '재택근무'];

    return Row(
      children: options.map((option) {
        final isSelected = _workStyle == option;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _workStyle = option;
                _workDaysExpanded = true; // 선택 시 다음 드롭박스 열림
              });
              // 근무 가능 요일로 스크롤
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _scrollToWorkDays();
              });
            },
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFEAB349) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: isSelected ? const Color(0xFFEAB349) : Colors.grey.shade300,
                ),
              ),
              child: Text(
                option,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: isSelected ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 근무 가능 요일 옵션 (가로형태로 3개 배치)
  Widget _buildWorkDaysOptions() {
    final options = ['상관없음', '평일만', '주말 포함'];

    return Row(
      children: options.map((option) {
        final isSelected = _workDays == option;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _workDays = option;
                _dateExpanded = true; // 선택 시 다음 드롭박스 열림
              });
              // 출근 희망 날짜로 스크롤
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _scrollToDateSelection();
              });
            },
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFEAB349) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: isSelected ? const Color(0xFFEAB349) : Colors.grey.shade300,
                ),
              ),
              child: Text(
                option,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'NotoSansKR',
                  color: isSelected ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 급여 형태 선택
  Widget _buildSalarySelection() {
    return Column(
      children: [
        // 급여 유형 선택 탭과 입력창을 한 줄로 배치
        Row(
          children: [
            // 급여 유형 선택 탭 (왼쪽)
            Expanded(
              flex: 3,
              child: Row(
                children: ['시급', '일급', '건당'].map((type) {
                  final isSelected = _salaryType == type;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _salaryType = type),
                      child: Container(
                        margin: EdgeInsets.symmetric(horizontal: 2.w),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        decoration: BoxDecoration(
                          color:
                              isSelected ? const Color(0xFFEAB349) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFEAB349)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Text(
                          type,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'NotoSansKR',
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            SizedBox(width: 12.w),

            // 금액 입력 필드 (오른쪽)
            Expanded(
              flex: 2,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _salaryFocusNode.hasFocus
                        ? const Color(0xFFEAB349)
                        : Colors.grey.shade300,
                    width: _salaryFocusNode.hasFocus ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: TextField(
                  controller: _salaryController,
                  focusNode: _salaryFocusNode,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right, // 우측 정렬
                  decoration: InputDecoration(
                    hintText: '금액 입력',
                    hintStyle: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey.shade400,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                    suffixText: '원',
                    suffixStyle: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey[600],
                    ),
                  ),
                  onChanged: (value) {
                    _formatSalaryInput(value);
                    setState(() {}); // 버튼 활성화 상태 업데이트
                  },
                  onTap: () {
                    setState(() {}); // 포커스 상태 업데이트
                    // 키보드가 올라올 때를 고려한 스크롤 조정
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _adjustScrollForKeyboard();
                    });
                  },
                ),
              ),
            ),
          ],
        ),

        // 시급 선택 시 최저시급 안내 메시지
        if (_salaryType == '시급') ...[
          SizedBox(height: 8.h),
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue.shade600,
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  '2025년 최저시급은 10,030원 입니다.',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: 'NotoSansKR',
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // 날짜 선택 (TableCalendar)
  Widget _buildDateSelection() {
    // 수정 모드에서 과거 날짜를 처리하기 위해 firstDay를 동적으로 설정
    final DateTime firstDay =
        _startDate != null && _startDate!.isBefore(DateTime.now())
            ? _startDate!
            : DateTime.now();

    return AbsorbPointer(
      absorbing: false,
      child: TableCalendar(
        locale: 'ko_KR',
        firstDay: firstDay,
        lastDay: DateTime.now().add(const Duration(days: 365)),
        focusedDay: _startDate ?? DateTime.now(),
        selectedDayPredicate: (day) =>
            _startDate != null && isSameDay(_startDate!, day),
        calendarFormat: CalendarFormat.month,
        onDaySelected: (selected, focused) {
          setState(() {
            _startDate = selected;
            _salaryExpanded = true; // 날짜 선택 시 급여 형태 자동으로 열림
          });
          // 급여 형태로 스크롤
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToSalarySelection();
          });
        },
        onPageChanged: (focused) {
          // 페이지 변경 시 처리 (필요시)
        },
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          leftChevronVisible: false, // 이전달 버튼 숨김
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          weekendTextStyle: TextStyle(
            color: Colors.red[400],
            fontSize: 14.sp,
            fontFamily: 'NotoSansKR',
          ),
          defaultTextStyle: TextStyle(
            fontSize: 14.sp,
            fontFamily: 'NotoSansKR',
          ),
          selectedDecoration: BoxDecoration(
            color: const Color(0xFFEAB349),
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  // 작업 유형 카드
  Widget _buildWorkTypeCard({
    required String type,
    required String title,
    required String description,
    required String icon,
    required Color borderColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? borderColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // 아이콘
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: borderColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Image.asset(
                  icon,
                  width: 100.w,
                  height: 80.w,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.work_outline,
                      size: 36.sp,
                      color: borderColor,
                    );
                  },
                ),
              ),
            ),
            SizedBox(width: 16.w),
            // 텍스트
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            // 체크 아이콘
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: borderColor,
                size: 24.sp,
              ),
          ],
        ),
      ),
    );
  }

  // 스텝 4: 사진 업로드
  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '일과 관련된 사진이 있으신가요?',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          '사진이 있으면 더 많은 분들이 관심을 가질 수 있어요!',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 32.h),

        // 사진 업로드 영역
        _buildImageUploadArea(),

        SizedBox(height: 16.h),

        // 선택된 사진 미리보기 (새 이미지 또는 기존 이미지)
        if (_selectedImage != null)
          _buildImagePreview()
        else if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
          _buildExistingImagePreview(),
      ],
    );
  }

  // 사진 업로드 영역
  Widget _buildImageUploadArea() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: double.infinity,
        height: 200.h,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: Colors.grey.shade300,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 48.sp,
              color: Colors.grey[400],
            ),
            SizedBox(height: 12.h),
            Text(
              '사진을 추가해주세요',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
                fontFamily: 'NotoSansKR',
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '갤러리에서 선택하거나 촬영하세요',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
                fontFamily: 'NotoSansKR',
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 이미지 선택 메서드
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      print('이미지 선택 오류: $e');
    }
  }

  // 스텝 5: 자세한 설명
  Widget _buildStep5() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '자세한 설명을 적어주세요!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          '업무 내용, 요구사항, 근무조건 등을 자세히 적어주세요',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 32.h),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _descriptionFocusNode.hasFocus
                  ? Colors.black
                  : Colors.grey.shade300,
              width: _descriptionFocusNode.hasFocus ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: TextField(
            controller: _descriptionController,
            focusNode: _descriptionFocusNode,
            maxLines: 10,
            maxLength: 200,
            buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
            decoration: InputDecoration(
              hintText: '예시:\n- 업무 내용\n- 요구 사항\n- 근무 조건\n- 급여 정보 등',
              hintStyle: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: Colors.grey.shade400,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.all(16.r),
            ),
            onChanged: (value) {
              setState(() {}); // 버튼 활성화 상태 업데이트
            },
            onTap: () {
              setState(() {}); // 포커스 상태 업데이트
              // 키보드가 올라올 때를 고려한 스크롤 조정
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _adjustScrollForKeyboard();
              });
            },
          ),
        ),
        SizedBox(height: 8.h),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${_descriptionController.text.length}/200',
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: 'NotoSansKR',
              color: _descriptionController.text.length >= 200
                  ? Colors.red
                  : Colors.grey.shade500,
            ),
          ),
        ),
      ],
    );
  }

  // 스텝 6: 미리보기
  Widget _buildStep6() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '다른 분에게는 이렇게 보여요!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),

        // 리스트 미리보기
        Text(
          '리스트 미리보기',
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 12.h),

        // 리스트 카드 (job_post_list와 동일한 형식)
        _buildListPreviewCard(),

        SizedBox(height: 32.h),

        // 구분선
        Container(
          height: 1.h,
          color: Colors.grey.shade300,
        ),

        SizedBox(height: 32.h),

        // 작성 글 미리보기
        Text(
          '작성 글 미리보기',
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 12.h),

        // 첨부 사진 (화면을 꽉채운 직사각형)
        if (_selectedImage != null) _buildImagePreview(),

        SizedBox(height: 16.h),

        // 카드 정보
        _buildCardInfo(),
      ],
    );
  }

  // 리스트 미리보기 카드 (job_post_list와 동일한 형식)
  Widget _buildListPreviewCard() {
    final typeLabel = _getTypeLabel(_workType);
    final payInfo = _formatPayInfo();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 왼쪽 사진
            Stack(
              children: [
                Container(
                  width: 100.w,
                  height: 100.h, // 사진 높이 고정
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(12.r),
                      bottomLeft: Radius.circular(12.r),
                      topRight: Radius.circular(20.r),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _selectedImage != null
                      ? Image.file(
                          _selectedImage!,
                          fit: BoxFit.cover,
                          width: 100.w,
                          height: 100.h,
                        )
                      : Center(
                          child: Icon(
                            Icons.image,
                            color: Colors.grey.shade400,
                            size: 32.sp,
                          ),
                        ),
                ),
                // 작업 유형 라벨
                if (typeLabel != null)
                  Positioned(
                    top: 6.h,
                    left: 6.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: typeLabel['color'],
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text(
                        typeLabel['text'],
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            // 우측 정보 영역
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 제목
                    Text(
                      _titleController.text.isNotEmpty
                          ? _titleController.text
                          : '제목을 입력해주세요',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'NotoSansKR',
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: 6.h),

                    // 주소 (사용자 위치 정보 사용)
                    Text(
                      _userLocation.isNotEmpty
                          ? _extractLocalAddress(_userLocation)
                          : '위치 정보 없음',
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: Colors.grey[600],
                        fontFamily: 'NotoSansKR',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: 6.h),

                    // 페이 정보 + 시간
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // 페이 정보
                        if (payInfo.isNotEmpty)
                          Text(
                            payInfo,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFFF6B35),
                              fontFamily: 'NotoSansKR',
                            ),
                          )
                        else
                          const SizedBox.shrink(),

                        // 시간
                        Text(
                          '방금 전',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.grey[500],
                            fontFamily: 'NotoSansKR',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 이미지 미리보기 (화면을 꽉채운 직사각형)
  Widget _buildImagePreview() {
    return GestureDetector(
      onTap: () => _showImagePopup(),
      child: Container(
        width: double.infinity,
        height: 200.h,
        child: Image.file(
          _selectedImage!,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  // 기존 이미지 미리보기 (수정 모드)
  Widget _buildExistingImagePreview() {
    return GestureDetector(
      onTap: () => _showExistingImagePopup(),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            height: 200.h,
            child: Image.network(
              _existingImageUrl!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: Lottie.asset(
                      'assets/lottie/loading_ui.json',
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Icon(
                    Icons.broken_image,
                    size: 50.sp,
                    color: Colors.grey,
                  ),
                );
              },
            ),
          ),
          // 이미지 변경 버튼
          Positioned(
            top: 8.h,
            right: 8.w,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.edit,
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

  // 이미지 확대 팝업 (새 이미지)
  void _showImagePopup() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              // 확대된 이미지
              Center(
                child: InteractiveViewer(
                  panEnabled: true,
                  boundaryMargin: EdgeInsets.all(20.r),
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.file(
                    _selectedImage!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              // 닫기 버튼
              Positioned(
                top: 40.h,
                right: 20.w,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 기존 이미지 확대 팝업 (수정 모드)
  void _showExistingImagePopup() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              // 확대된 이미지
              Center(
                child: InteractiveViewer(
                  panEnabled: true,
                  boundaryMargin: EdgeInsets.all(20.r),
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    _existingImageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 50.sp,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              '이미지 로딩 실패',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              // 닫기 버튼
              Positioned(
                top: 40.h,
                right: 20.w,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 카드 정보
  Widget _buildCardInfo() {
    return Container(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 타이틀
          Text(
            _titleController.text.isNotEmpty
                ? _titleController.text
                : '제목을 입력해주세요',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              fontFamily: 'NotoSansKR',
              color: Colors.black,
            ),
          ),
          SizedBox(height: 12.h),

          // 2. 가격 / 진행 가능 날짜
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 가격 (가장 왼쪽)
              if (_salaryType.isNotEmpty && _salaryController.text.isNotEmpty)
                Text(
                  _formatPayInfo(),
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'NotoSansKR',
                    color: const Color(0xFFFF6B35),
                  ),
                )
              else
                const SizedBox.shrink(),

              // 진행 가능 날짜 (가장 오른쪽)
              if (_startDate != null)
                Text(
                  _formatDateShort(_startDate!),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[600],
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
          SizedBox(height: 12.h),

          // 3. 설명
          Text(
            _descriptionController.text.isNotEmpty
                ? _descriptionController.text
                : '자세한 설명을 입력해주세요',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'NotoSansKR',
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          SizedBox(height: 12.h),

          // 4. 근무 형태 / 근무 가능 요일
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 근무 형태 (가장 왼쪽)
              if (_workStyle.isNotEmpty)
                Text(
                  _workStyle == '상관없음' ? '근무형태 상관없음' : _workStyle,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[700],
                  ),
                )
              else
                const SizedBox.shrink(),

              // 근무 가능 요일 (가장 오른쪽)
              if (_workDays.isNotEmpty)
                Text(
                  _workDays,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey[700],
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
      ),
    );
  }

  // 작업 유형 라벨 정보 반환 (job_post_list와 동일)
  Map<String, dynamic>? _getTypeLabel(String? type) {
    switch (type) {
      case 'short_term':
        return {
          'text': '알바',
          'color': const Color(0xFFFF6B35).withOpacity(0.6),
        };
      case 'freelancer':
        return {
          'text': '프로젝트',
          'color': const Color(0xFF6DD075).withOpacity(0.6),
        };
      case 'errand':
        return {
          'text': '심부름',
          'color': const Color(0xFF4A90E2).withOpacity(0.6),
        };
      default:
        return null;
    }
  }

  // 페이 정보 포맷팅
  String _formatPayInfo() {
    if (_salaryType.isEmpty || _salaryController.text.isEmpty) return '';

    String formattedPay = '';
    try {
      final payValue = int.parse(_salaryController.text);
      formattedPay = payValue.toString().replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
    } catch (_) {
      formattedPay = _salaryController.text;
    }

    switch (_salaryType) {
      case '시급':
        return '시급 $formattedPay원';
      case '일급':
        return '일급 $formattedPay원';
      case '건당':
        return '건당 $formattedPay원';
      default:
        return '';
    }
  }

  // 날짜를 간략하게 포맷팅 (oo월oo일(요일)에 시작)
  String _formatDateShort(DateTime date) {
    final months = [
      '',
      '1월',
      '2월',
      '3월',
      '4월',
      '5월',
      '6월',
      '7월',
      '8월',
      '9월',
      '10월',
      '11월',
      '12월'
    ];
    final weekdays = ['월', '화', '수', '목', '금', '토', '일'];

    final month = months[date.month];
    final day = date.day;
    final weekday = weekdays[date.weekday - 1];

    return '$month${day}일($weekday) 시작';
  }

  // 하단 버튼들
  Widget _buildBottomButton() {
    final isLastStep = _currentStep == 6;
    final isFirstStep = _currentStep == 1;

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
            // 동의 체크박스 (마지막 스텝에서만 표시)
            if (isLastStep) ...[
              GestureDetector(
                onTap: () => _showConsentBottomSheet(),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.r),
                  margin: EdgeInsets.only(bottom: 12.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color:
                          _agreedToTerms ? const Color(0xFFEAB349) : Colors.grey.shade300,
                      width: _agreedToTerms ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _agreedToTerms
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        color: _agreedToTerms
                            ? const Color(0xFFEAB349)
                            : Colors.grey.shade400,
                        size: 24.sp,
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          '위 내용으로 게시글을 등록하는 것에 동의합니다.\n허위 정보 작성 시 법적 책임을 질 수 있습니다.',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black87,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // 버튼들
            Row(
              children: [
                // 이전 버튼 (첫 번째 스텝이 아닐 때만 표시)
                if (!isFirstStep) ...[
                  Expanded(
                    child: SizedBox(
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: _previousStep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade100,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          '이전',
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
                ],

                // 다음 버튼
                Expanded(
                  child: SizedBox(
                    height: 52.h,
                    child: ElevatedButton(
                      onPressed: _isNextButtonEnabled
                          ? (isLastStep ? _submit : _nextStep)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isNextButtonEnabled
                            ? const Color(0xFFEAB349)
                            : Colors.grey.shade300,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        disabledBackgroundColor: Colors.grey.shade300,
                      ),
                      child: Text(
                        isLastStep ? '등록하기' : '다음',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                          color: _isNextButtonEnabled
                              ? Colors.white
                              : Colors.grey.shade500,
                        ),
                      ),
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

  // 동의 바텀시트 표시
  void _showConsentBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white, // 팝업 배경색을 흰색으로 설정
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) => Container(
            color: Colors.white, // 컨테이너 배경색도 흰색으로 설정
            child: Stack(
              children: [
                // 메인 컨텐츠
                Column(
                  children: [
                    // 상단 제목 영역
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                      child: Text(
                        '직잡 운영정책 및 이용 동의서',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // 스크롤 가능한 컨텐츠 영역
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: SingleChildScrollView(
                          controller: controller,
                          child: Column(
                            children: [
                              _buildConsentItem(
                                title: '직잡 운영정책 및 이용 동의',
                                content: _policyText,
                              ),
                              SizedBox(height: 12.h),
                              _buildConsentItem(
                                title: '최저임금 지급 준수 동의',
                                content: _minWageText,
                              ),
                              SizedBox(height: 12.h),
                              _buildConsentItem(
                                title: '근로기준법 수용 동의',
                                content: _laborLawText,
                              ),
                              SizedBox(height: 12.h),
                              _buildConsentItem(
                                title: '고용차별 행위 금지 동의',
                                content: _antiDiscriminationText,
                              ),
                              SizedBox(height: 24.h), // 버튼과의 간격
                            ],
                          ),
                        ),
                      ),
                    ),
                    // 하단 버튼 프레임 (job_post_create.dart와 동일한 구조)
                    Container(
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
                                  onPressed: () => Navigator.pop(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.grey.shade100,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    '미동의',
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
                                  onPressed: () {
                                    setState(() {
                                      _agreedToTerms = true;
                                    });
                                    Navigator.pop(context);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEAB349),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                  ),
                                  child: Text(
                                    '동의',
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
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 동의 항목 위젯 (드롭박스 형태)
  Widget _buildConsentItem({
    required String title,
    required String content,
  }) {
    return _ConsentItemWidget(title: title, content: content);
  }

  // 동의 항목별 텍스트
  static const String _policyText = '''
제1조(목적)
본 약관은 잇랩(이하 "회사")이 운영하는 앱 "사잇" 내 "직잡" 기능 이용에 있어, 이용자(이하 "회원")와 회사 간 권리·의무 및 책임사항을 규정합니다.

제2조(운영 원칙)
1. "직잡"은 개인 또는 기업이 일자리를 등록하거나 신청하여 상호 매칭하는 정보중개 서비스입니다.
2. 회사는 정보 중개자로서 플랫폼을 제공하며, 실제 근로계약 체결·임금 지급·근로환경 등에 대한 법적 책임은 당사자 간에 있습니다.
3. 회사는 건전한 거래 환경을 위해 위법/부당 소지가 있는 게시글 또는 행위에 대해 게시중단·이용제한 등 조치를 할 수 있습니다.

제6조(회원의 의무)
1. 허위 정보(근로조건/경력 등) 기재, 타인 권리침해, 비방/명예훼손, 무단광고를 금지합니다.
2. 관련 법령 및 본 정책을 준수해야 합니다.

제7조(회사의 책임 제한)
1. 회사는 정보중개 플랫폼 제공자로서 근로계약·임금체불·근로환경 문제에 직접 책임을 지지 않습니다.
2. 다만 신고·모니터링을 통해 위법/부당 행위 발견 시 이용제한 및 관계기관 협조 등 조치를 합니다.

제8조(동의 효력 및 변경)
1. 회원이 '동의함'을 선택하면 효력이 발생합니다.
2. 회사는 법령 개정 또는 서비스 운영상 필요에 따라 본 정책을 개정할 수 있으며, 앱 내 공지로 안내합니다.
''';

  static const String _minWageText = '''
제3조(최저임금 지급 동의)
1. 고용자는 「최저임금법」 및 관계법령을 준수하고 법정 최저임금 이상을 지급해야 합니다.
2. 근로자는 최저임금 미달 제안을 받은 경우 회사에 신고할 수 있습니다.
3. 회사는 최저임금 위반이 의심되는 게시글에 대해 게시중단 및 제재를 할 수 있습니다.

최저임금 지급 준수 동의
1. 고용자는 「최저임금법」 및 관계법령을 준수하여 법정 최저임금 이상을 지급해야 합니다.
2. 근로형태(단기/일용/파트타임 등)와 무관하게 실제 근로 제공에 대해 최저임금이 보장되어야 합니다.
3. 최저임금 미달 제안·게시글이 확인되면 회사는 해당 게시글을 게시중단하고 이용 제한 조치를 취할 수 있습니다.
4. 근로자는 미달 제안을 받은 경우 신고할 수 있으며, 회사는 모니터링·조사를 통해 필요한 조치를 진행합니다.
''';

  static const String _laborLawText = '''
제4조(근로기준법 수용 동의)
1. 모든 회원은 「근로기준법」과 관계법령에서 정하는 근로조건, 근로/휴게시간, 주휴수당 등을 준수합니다.
2. 단기·일용·프리랜서 형태라도 실질적으로 사용종속관계가 성립하면 근로기준법 보호대상이 됩니다.
3. 근로관계 성립 시 서면 근로계약서 작성이 원칙이며, 임금·근로시간·업무내용·장소·기간·지급일/방식을 명시합니다.
4. 회사는 법 위반 소지가 있는 조건·행위에 대해 사전 경고 없이 이용을 제한할 수 있습니다.

근로기준법 수용 동의
1. 회원은 「근로기준법」 및 관계 법령의 근로조건(근로시간·휴게시간·연장/야간·주휴수당 등)을 준수합니다.
2. 단기·일용·프리랜서 등 명칭과 무관하게 실질적 지휘감독이 존재하면 근로기준법의 적용을 받습니다.
3. 근로관계 성립 시 서면 근로계약서를 작성하며, 임금·근로시간·업무·장소·계약기간·지급일/방식을 명시해야 합니다.
4. 위법 소지가 있는 조건·행위가 발견되면 회사는 사전 경고 없이 이용을 제한할 수 있습니다.
''';

  static const String _antiDiscriminationText = '''
제5조(고용차별 행위 금지 동의)
1. 회원은 「남녀고용평등법」, 「장애인고용촉진법」 등 관계법령을 준수합니다.
2. 성별·나이·장애·혼인/임신·인종·종교·정치성향·성적지향·출신지역·학력·외모 등 직무와 무관한 차별을 금지합니다.
3. 위반 시 회사는 즉시 이용 제한 및 필요 시 관계기관 신고 등 조치를 할 수 있습니다.

고용차별 행위 금지 동의
1. 회원은 「남녀고용평등법」, 「장애인고용촉진 및 직업재활법」 등 관계 법령을 준수합니다.
2. 성별, 연령, 장애, 혼인/임신, 출산, 인종, 출신지역, 학력, 종교, 정치적 성향, 성적 지향, 외모·신체 등 직무와 무관한 기준으로
   불리한 대우를 하거나 선발에서 배제하는 행위를 금지합니다.
3. 차별적 내용이 포함된 게시글·요건이 확인되면 회사는 해당 회원의 이용을 즉시 제한하고 필요 시 관계기관에 신고할 수 있습니다.
''';

  // 이미지 업로드 (Base64 방식)
  Future<Map<String, String>?> _uploadImage() async {
    if (_selectedImage == null) return null;

    try {
      print('📤 이미지 업로드 시작 (Base64 방식)');

      // SharedPreferences에서 사용자 ID 가져오기
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final authorId = userId.isNotEmpty ? userId : corpId;

      print('🔍 로그인 정보 확인: userId=$userId, corpId=$corpId, authorId=$authorId');

      if (authorId.isEmpty) {
        throw Exception('로그인 정보를 찾을 수 없습니다.');
      }

      // 파일 경로 확인
      final filePath = _selectedImage!.path;
      print('📂 파일 경로: $filePath');

      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('선택한 파일을 찾을 수 없습니다.');
      }

      // 파일을 바이트로 읽고 Base64 인코딩
      final fileBytes = await file.readAsBytes();
      final fileSize = fileBytes.length;
      print('📏 파일 크기: ${fileSize} bytes');

      final imageBase64 = base64Encode(fileBytes);
      print('📊 Base64 길이: ${imageBase64.length} characters');

      // 파일명 추출
      final fileName = filePath.split('/').last;
      print('📄 파일명: $fileName');

      // JSON 요청 데이터 생성
      final requestData = {
        'author_id': authorId,
        'author_type': widget.currentUserType,
        'image_base64': imageBase64,
        'filename': fileName,
      };

      print('📤 Base64 이미지 업로드 요청 전송: $authorId, ${widget.currentUserType}');

      // HTTP POST 요청
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/job_posts/upload-image-base64'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestData),
      );

      print('📡 응답 상태 코드: ${response.statusCode}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print('📥 서버 응답: $result');

        final compressedUrl = result['compressedUrl']?.toString();
        final compressedKey = result['compressedKey']?.toString();

        if (compressedUrl != null && compressedKey != null) {
          print('✅ 이미지 업로드 성공: url=$compressedUrl, key=$compressedKey');
          return {
            'url': compressedUrl,
            'key': compressedKey,
          };
        } else {
          print('⚠️ 응답에 URL 또는 Key가 없음');
          return null;
        }
      } else {
        print('❌ 이미지 업로드 실패: ${response.statusCode}');
        print('응답 내용: ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ 이미지 업로드 오류: $e');
      return null;
    }
  }

  // 게시글 등록
  Future<void> _submit() async {
    try {
      // 로딩 인디케이터 표시
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: SizedBox(
            width: 60,
            height: 60,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );

      // SharedPreferences에서 사용자 ID 가져오기
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? ''; // 'userId'로 수정
      final corpId = prefs.getString('corpId') ?? ''; // 'corpId'로 수정

      print('🔍 게시글 등록 - 로그인 정보 확인: userId=$userId, corpId=$corpId');

      if (userId.isEmpty && corpId.isEmpty) {
        Navigator.pop(context); // 로딩 다이얼로그 닫기
        throw Exception('로그인 정보를 찾을 수 없습니다.');
      }

      // 이미지 업로드 (선택 사항)
      String? imageUrl;
      String? imageKey;
      if (_selectedImage != null) {
        print('📷 이미지 업로드 중...');
        final uploadResult = await _uploadImage();
        if (uploadResult != null) {
          imageUrl = uploadResult['url'];
          imageKey = uploadResult['key'];
          print('✅ 이미지 업로드 완료: url=$imageUrl, key=$imageKey');
        } else {
          print('⚠️ 이미지 업로드 실패, 이미지 없이 게시글 등록 계속 진행');
        }
      }

      // 급여 금액 포맷팅 (콤마 제거)
      final payAmount = _salaryController.text.replaceAll(',', '');

      // 급여 단위를 DB enum 값으로 변환 (한글 → 영어)
      String payUnitEnum = '';
      switch (_salaryType) {
        case '시급':
          payUnitEnum = 'hour';
          break;
        case '일급':
          payUnitEnum = 'day';
          break;
        case '건당':
          payUnitEnum = 'task';
          break;
        default:
          payUnitEnum = 'hour'; // 기본값
      }

      print(
          '💰 급여 정보: salaryType=$_salaryType, amount=$payAmount, payUnitEnum=$payUnitEnum');
      print('📍 위치 정보: $_userLocation');
      print('🖼️ 이미지 URL: $imageUrl');

      // SharedPreferences에서 currentUserType 가져오기
      final String? storedUserType = prefs.getString('currentUserType');
      final String userType = storedUserType ?? widget.currentUserType;

      // API 요청 데이터 생성
      final Map<String, dynamic> requestData = {
        'author_type': userType, // 'user' or 'corp'
        'author_corp_id': corpId.isNotEmpty ? corpId : null,
        'author_user_id': userId.isNotEmpty ? userId : null,
        'type': _workType, // 'short_term', 'freelancer', 'errand'
        'title': _titleController.text.trim(),
        'content': _descriptionController.text.trim(),
        'location_text': _userLocation,
        'pay_amount': int.tryParse(payAmount) ?? 0,
        'pay_unit': payUnitEnum, // 'hour', 'day', 'task' (DB enum 값)
        'work_date_from': _startDate?.toIso8601String(),
        'work_date_to': _startDate?.toIso8601String(), // 단일 날짜는 from과 to가 같음
        'slots': 1,
        'image_url': imageUrl,
        'image_key': imageKey,
        'post_mode': widget.postMode, // '도와드림' or '함께해요'
        // 추가 정보를 content에 JSON 형식으로 포함
        'work_style': _workStyle,
        'work_days': _workDays,
      };

      print(
          '📤 게시글 ${widget.postMode == '수정' ? '수정' : '등록'} 요청 데이터: ${jsonEncode(requestData)}');

      // API 호출 (수정 모드일 때는 PUT, 신규 등록일 때는 POST)
      final bool isEditMode = widget.postMode == '수정' && widget.postId != null;
      final url = isEditMode
          ? Uri.parse('${AppConfig.apiBaseUrl}/job_posts/${widget.postId}')
          : Uri.parse('${AppConfig.apiBaseUrl}/job_posts');

      final response = isEditMode
          ? await http.put(
              url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(requestData),
            )
          : await http.post(
              url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(requestData),
            );

      Navigator.pop(context); // 로딩 다이얼로그 닫기

      if (response.statusCode == 200 || response.statusCode == 201) {
        final result = jsonDecode(response.body);
        print(
            '✅ 게시글 ${isEditMode ? '수정' : '등록'} 성공: ID ${result['id'] ?? widget.postId}');

        if (!mounted) return;

        // 성공 메시지
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditMode ? '게시글이 수정되었습니다!' : '게시글이 등록되었습니다!'),
            backgroundColor: Colors.green,
          ),
        );

        // 이전 화면으로 돌아가기
        Navigator.pop(context);
      } else {
        print('❌ 서버 응답 오류: ${response.statusCode}');
        print('응답 내용: ${response.body}');
        throw Exception('서버 응답 오류: ${response.statusCode}');
      }
    } catch (e) {
      // 로딩 다이얼로그가 열려있으면 닫기
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      print('❌ 게시글 등록 실패: $e');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('등록 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// 동의 항목 위젯 클래스
class _ConsentItemWidget extends StatefulWidget {
  final String title;
  final String content;

  const _ConsentItemWidget({
    required this.title,
    required this.content,
  });

  @override
  State<_ConsentItemWidget> createState() => _ConsentItemWidgetState();
}

class _ConsentItemWidgetState extends State<_ConsentItemWidget> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        children: [
          // 헤더
          GestureDetector(
            onTap: () {
              setState(() {
                isExpanded = !isExpanded;
              });
            },
            child: Container(
              padding: EdgeInsets.all(16.r),
              child: Row(
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'NotoSansKR',
                      color: Colors.black,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey[600],
                  ),
                ],
              ),
            ),
          ),
          // 내용
          if (isExpanded)
            Container(
              padding: EdgeInsets.fromLTRB(16.r, 0, 16.r, 16.r),
              decoration: BoxDecoration(
                color: Colors.grey.shade100, // 드롭박스 내용 배경색을 회색으로 설정
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12.r),
                  bottomRight: Radius.circular(12.r),
                ),
              ),
              child: SelectableText(
                widget.content,
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.5,
                  fontFamily: 'NotoSansKR',
                  color: Colors.grey[700],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
