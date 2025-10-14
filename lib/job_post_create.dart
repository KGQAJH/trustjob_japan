import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class JobPostCreatePage extends StatefulWidget {
  final String currentUserType; // 'user' or 'corp'
  final String postMode; // '구해요' or '할래요'
  const JobPostCreatePage({
    super.key, 
    required this.currentUserType,
    this.postMode = '구해요', // 기본값: 구해요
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
  File? _selectedImage; // 선택된 이미지
  bool _agreedToTerms = false; // 동의 체크
  
  // 스텝 3 상태 관리
  bool _workStyleExpanded = true; // 근무 형태 탭 박스 열림 상태
  bool _workDaysExpanded = false; // 근무 가능 요일 탭 박스 열림 상태
  bool _dateExpanded = false; // 출근 희망 날짜 탭 박스 열림 상태
  
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _salaryFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    
    // 스텝 5에서 키보드 자동 포커싱
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentStep == 5) {
        _salaryFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _salaryController.dispose();
    _titleFocusNode.dispose();
    _salaryFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrolled = _scrollController.position.pixels > 10;
    if (scrolled != _isScrolled) {
      setState(() => _isScrolled = scrolled);
    }
  }

  // 다음 스텝으로 이동
  void _nextStep() {
    setState(() {
      _currentStep++;
    });
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    
    // 스텝 5에서 키보드 자동 포커싱
    if (_currentStep == 5) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _salaryFocusNode.requestFocus();
      });
    }
  }

  // 이전 스텝으로 이동
  void _previousStep() {
    if (_currentStep > 1) {
      setState(() {
        _currentStep--;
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
        return _workStyle.isNotEmpty && _workDays.isNotEmpty && _startDate != null;
      case 4:
        return true; // 사진은 선택사항
      case 5:
        return _salaryController.text.trim().isNotEmpty; // 금액 입력
      case 6:
        return _descriptionController.text.trim().isNotEmpty;
      case 7:
        return _agreedToTerms;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double navHeight = media.padding.top + 60.h;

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
                        Colors.black.withOpacity(0.15),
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
            child: Container(
              color: Colors.white,
              child: SafeArea(
                bottom: false,
                child: Container(
                  height: 60.h,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pushReplacementNamed(
                          context,
                          '/job_post_list',
                          arguments: {
                            'currentUserType': widget.currentUserType,
                          },
                        ),
                        child: Icon(
                          Icons.arrow_back_ios,
                          size: 20.sp,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        '직잡 카드 등록',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                          color: Colors.black,
                        ),
                      ),
                      const Spacer(),
                      // 이전 버튼 (스텝 1에서는 숨김)
                      if (_currentStep > 1)
                        GestureDetector(
                          onTap: _previousStep,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              '이전',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'NotoSansKR',
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ),
                      if (_currentStep > 1) SizedBox(width: 8.w),
                      Text(
                        '$_currentStep/7',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'NotoSansKR',
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
      case 7:
        return _buildStep7();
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
        SizedBox(height: 8.h),
        Text(
          '입력창 (리스트의 타이틀이 됨)',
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
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: TextField(
            controller: _titleController,
            focusNode: _titleFocusNode,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: '예: 카페 알바, 웹사이트 제작, 배달 등',
              hintStyle: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[500],
                fontFamily: 'NotoSansKR',
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(16.r),
            ),
            style: TextStyle(
              fontSize: 16.sp,
              fontFamily: 'NotoSansKR',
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
                    isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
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
            onTap: () => setState(() {
              _workStyle = option;
              _workDaysExpanded = true; // 선택 시 다음 드롭박스 열림
            }),
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: isSelected ? Colors.black : Colors.grey.shade300,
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
            onTap: () => setState(() {
              _workDays = option;
              _dateExpanded = true; // 선택 시 다음 드롭박스 열림
            }),
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: isSelected ? Colors.black : Colors.grey.shade300,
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

  // 날짜 선택
  Widget _buildDateSelection() {
    return GestureDetector(
      onTap: _selectDate,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              color: Colors.grey[600],
              size: 20.sp,
            ),
            SizedBox(width: 12.w),
            Text(
              _startDate != null 
                ? '${_startDate!.year}년 ${_startDate!.month}월 ${_startDate!.day}일'
                : '날짜를 선택해주세요',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: 'NotoSansKR',
                color: _startDate != null ? Colors.black : Colors.grey[600],
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 16.sp,
            ),
          ],
        ),
      ),
    );
  }

  // 날짜 선택 메서드
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _startDate) {
      setState(() {
        _startDate = picked;
      });
    }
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
        
        // 선택된 사진 미리보기
        if (_selectedImage != null) _buildImagePreview(),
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

  // 사진 미리보기
  Widget _buildImagePreview() {
    return Container(
      width: double.infinity,
      height: 200.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: Image.file(
              _selectedImage!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          // 삭제 버튼
          Positioned(
            top: 8.h,
            right: 8.w,
            child: GestureDetector(
              onTap: () => setState(() => _selectedImage = null),
              child: Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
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


  // 스텝 5: 희망 금액 설정
  Widget _buildStep5() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '희망하는 금액을 설정해주세요!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          '시급, 일급, 월급 중 선택하세요',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 32.h),
        
        // 금액 입력 필드
        TextField(
          controller: _salaryController,
          focusNode: _salaryFocusNode,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: '희망 금액을 입력하세요',
            hintStyle: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade400,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: Color(0xFF6DD075), width: 2),
            ),
            contentPadding: EdgeInsets.all(16.r),
            suffixText: '원',
            suffixStyle: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
              color: Colors.grey[600],
            ),
          ),
          onChanged: (value) {
            setState(() {}); // 버튼 활성화 상태 업데이트
          },
        ),
      ],
    );
  }

  // 스텝 6: 자세한 설명
  Widget _buildStep6() {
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
        TextField(
          controller: _descriptionController,
          maxLines: 10,
          decoration: InputDecoration(
            hintText: '예시:\n- 업무 내용\n- 요구 사항\n- 근무 조건\n- 급여 정보 등',
            hintStyle: TextStyle(
              fontSize: 14.sp,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade400,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: Color(0xFF6DD075), width: 2),
            ),
            contentPadding: EdgeInsets.all(16.r),
          ),
          onChanged: (value) {
            setState(() {}); // 버튼 활성화 상태 업데이트
          },
        ),
        SizedBox(height: 16.h),
        Text(
          '${_descriptionController.text.length}자',
          style: TextStyle(
            fontSize: 12.sp,
            fontFamily: 'NotoSansKR',
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  // 스텝 7: 미리보기
  Widget _buildStep7() {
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
        
        // 미리보기 카드
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 제목
              Text(
                _titleController.text.isNotEmpty ? _titleController.text : '제목을 입력해주세요',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'NotoSansKR',
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 12.h),
              
              // 작업 유형과 근무 형태
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      _getWorkTypeLabel(),
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      _workStyle.isNotEmpty ? _workStyle : '근무형태',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'NotoSansKR',
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              
              // 설명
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
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 16.h),
              
              // 하단 정보
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 16.sp,
                    color: Colors.grey[500],
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    _workDays.isNotEmpty ? _workDays : '근무요일',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey[500],
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Icon(
                    Icons.calendar_today,
                    size: 16.sp,
                    color: Colors.grey[500],
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    _startDate != null 
                      ? '${_startDate!.month}/${_startDate!.day}'
                      : '날짜',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'NotoSansKR',
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 32.h),
        
        // 동의 체크박스
        GestureDetector(
          onTap: () {
            setState(() {
              _agreedToTerms = !_agreedToTerms;
            });
          },
          child: Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: _agreedToTerms ? const Color(0xFF6DD075) : Colors.grey.shade300,
                width: _agreedToTerms ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _agreedToTerms ? Icons.check_box : Icons.check_box_outline_blank,
                  color: _agreedToTerms ? const Color(0xFF6DD075) : Colors.grey.shade400,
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
    );
  }


  // 작업 유형 라벨 가져오기
  String _getWorkTypeLabel() {
    switch (_workType) {
      case 'short_term':
        return '단기 아르바이트';
      case 'freelancer':
        return '프로젝트';
      case 'errand':
        return '심부름';
      default:
        return '';
    }
  }


  // 하단 다음 버튼
  Widget _buildBottomButton() {
    final isLastStep = _currentStep == 7;
    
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
        child: SizedBox(
          width: double.infinity,
          height: 52.h,
          child: ElevatedButton(
            onPressed: _isNextButtonEnabled 
                ? (isLastStep ? _submit : _nextStep) 
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isNextButtonEnabled
                  ? Colors.black
                  : Colors.grey.shade300,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              disabledBackgroundColor: Colors.grey.shade300,
            ),
            child: Text(
              isLastStep ? '게시글 등록' : '다음',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                fontFamily: 'NotoSansKR',
                color: _isNextButtonEnabled ? Colors.white : Colors.grey.shade500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 게시글 등록
  Future<void> _submit() async {
    try {
      // TODO: 실제 API 호출
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('게시글이 등록되었습니다!')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('등록 실패: $e')),
      );
    }
  }
}

