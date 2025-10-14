import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'components/calendar.dart';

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
  String _startTiming = ''; // '지금 바로!', '평일만', '주말 포함' (단기 알바만)
  DateTimeRange? _dateRange; // 근무 기간
  File? _selectedImage; // 선택된 이미지
  bool _agreedToTerms = false; // 동의 체크
  
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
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
        return _workStyle.isNotEmpty;
      case 3:
        if (_workType == 'short_term') {
          return _startTiming.isNotEmpty;
        }
        return true;
      case 4:
        return _dateRange != null;
      case 5:
        return true; // 사진은 선택사항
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
                        onTap: _previousStep,
                        child: Icon(
                          Icons.arrow_back_ios,
                          size: 20.sp,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Text(
                        '게시글 작성',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansKR',
                          color: Colors.black,
                        ),
                      ),
                      const Spacer(),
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
          '어떤 형태의 일인가요?',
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

  // 스텝 2: 근무 형태
  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '어떤 근무 형태를 원하세요?',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        _buildOptionButton(
          title: '상관없음',
          isSelected: _workStyle == '상관없음',
          onTap: () => setState(() => _workStyle = '상관없음'),
        ),
        SizedBox(height: 12.h),
        _buildOptionButton(
          title: '출근',
          isSelected: _workStyle == '출근',
          onTap: () => setState(() => _workStyle = '출근'),
        ),
        SizedBox(height: 12.h),
        _buildOptionButton(
          title: '재택근무',
          isSelected: _workStyle == '재택근무',
          onTap: () => setState(() => _workStyle = '재택근무'),
        ),
      ],
    );
  }

  // 스텝 3: 시작 시기 (단기 알바만)
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '언제부터 출근하길 희망하시나요?',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        _buildOptionButton(
          title: '지금 바로!',
          isSelected: _startTiming == '지금 바로!',
          onTap: () => setState(() => _startTiming = '지금 바로!'),
        ),
        SizedBox(height: 12.h),
        _buildOptionButton(
          title: '평일만',
          isSelected: _startTiming == '평일만',
          onTap: () => setState(() => _startTiming = '평일만'),
        ),
        SizedBox(height: 12.h),
        _buildOptionButton(
          title: '주말 포함',
          isSelected: _startTiming == '주말 포함',
          onTap: () => setState(() => _startTiming = '주말 포함'),
        ),
      ],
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
  
  // 옵션 버튼
  Widget _buildOptionButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? const Color(0xFF6DD075) : Colors.grey.shade300,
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
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: const Color(0xFF6DD075),
                size: 24.sp,
              ),
          ],
        ),
      ),
    );
  }

  // 스텝 4: 근무 날짜/기간
  Widget _buildStep4() {
    String title = '';
    if (_workType == 'short_term') {
      title = '총 근무 날짜는 어떻게 되나요?';
    } else if (_workType == 'freelancer') {
      title = '프로젝트 기간을 선택해주세요';
    } else {
      title = '언제부터 시작하길 희망하시나요?';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        CareerDurationPicker(
          icon: Icons.calendar_today,
          onDateRangeSelected: (range) {
            setState(() {
              _dateRange = range;
            });
          },
        ),
        if (_dateRange != null) ...[
          SizedBox(height: 16.h),
          Text(
            '선택된 기간: ${_dateRange!.duration.inDays + 1}일',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              fontFamily: 'NotoSansKR',
              color: Colors.grey[600],
            ),
          ),
        ],
      ],
    );
  }

  // 스텝 5: 사진 업로드
  Widget _buildStep5() {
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
          '사진이 있으면 사람들의 이목을 끌 수 있어요!',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            fontFamily: 'NotoSansKR',
            color: Colors.grey[500],
          ),
        ),
        SizedBox(height: 32.h),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: double.infinity,
            height: 200.h,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
            child: _selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Image.file(
                      _selectedImage!,
                      fit: BoxFit.cover,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 48.sp,
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        '사진 선택하기',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'NotoSansKR',
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (_selectedImage != null) ...[
          SizedBox(height: 16.h),
          Center(
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _selectedImage = null;
                });
              },
              icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
              label: Text(
                '사진 삭제',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: 'NotoSansKR',
                  color: Colors.red.shade400,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 스텝 6: 설명 입력
  Widget _buildStep6() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '일에 대한 자세한 설명을 적어주세요!',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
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

  // 스텝 7: 동의 체크
  Widget _buildStep7() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '마지막으로 확인해주세요',
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            fontFamily: 'NotoSansKR',
            color: Colors.black,
          ),
        ),
        SizedBox(height: 32.h),
        // 구분선
        Row(
          children: List.generate(
            20,
            (index) => Expanded(
              child: Container(
                height: 2.h,
                margin: EdgeInsets.symmetric(horizontal: 2.w),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(1.r),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 32.h),
        // 요약 정보
        _buildSummaryItem('모드', widget.postMode),
        _buildSummaryItem('작업 유형', _getWorkTypeLabel()),
        _buildSummaryItem('근무 형태', _workStyle),
        if (_workType == 'short_term' && _startTiming.isNotEmpty)
          _buildSummaryItem('시작 시기', _startTiming),
        if (_dateRange != null)
          _buildSummaryItem(
            '근무 기간',
            '${_dateRange!.start.toString().split(' ')[0]} ~ ${_dateRange!.end.toString().split(' ')[0]}',
          ),
        _buildSummaryItem('사진', _selectedImage != null ? '첨부됨' : '없음'),
        _buildSummaryItem('설명', _descriptionController.text.isNotEmpty ? '작성됨' : '없음'),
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

  // 요약 정보 아이템
  Widget _buildSummaryItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansKR',
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                fontFamily: 'NotoSansKR',
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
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

  // 이미지 선택
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 선택 실패: $e')),
      );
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
                  ? const Color(0xFF6DD075)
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
