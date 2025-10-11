import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 바텀시트로 작업 진행 중 페이지 표시
void showDailyWorkCorpBottomSheet(BuildContext context, int matchId, Map<String, dynamic> matchData) {
  print('🔵 showDailyWorkCorpBottomSheet 함수 호출됨');
  print('matchId: $matchId');
  print('matchData: $matchData');

  try {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (context) {
        print('🔵 바텀시트 builder 실행됨');
        return DailyWorkCorp(
          matchId: matchId,
          matchData: matchData,
        );
      },
    ).then((value) {
      print('🔵 바텀시트가 닫혔습니다');
    });
    print('🔵 showModalBottomSheet 호출 완료');
  } catch (e) {
    print('❌ 바텀시트 표시 에러: $e');
  }
}

class DailyWorkCorp extends StatefulWidget {
  final int matchId;
  final Map<String, dynamic> matchData;

  const DailyWorkCorp({
    Key? key,
    required this.matchId,
    required this.matchData,
  }) : super(key: key);

  @override
  State<DailyWorkCorp> createState() => _DailyWorkCorpState();
}

class _DailyWorkCorpState extends State<DailyWorkCorp> {
  String? currentCorpId;

  @override
  void initState() {
    super.initState();
    _loadCorpId();
  }

  Future<void> _loadCorpId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentCorpId = prefs.getString('corpId');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.r),
          topRight: Radius.circular(20.r),
        ),
      ),
      child: Column(
        children: [
          // 드래그 핸들
          Container(
            margin: EdgeInsets.only(top: 12.h),
            width: 40.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),

          // 제목
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),
            child: Text(
              '작업 진행 중',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                fontFamily: 'NotoSansKR',
                color: Colors.black,
              ),
            ),
          ),

          Divider(height: 1, color: Colors.grey[200]),

          // 콘텐츠
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 프로필 섹션
                  Row(
                    children: [
                      // 프로필 사진
                      Container(
                        width: 80.w,
                        height: 80.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.shade300, width: 2),
                        ),
                        child: ClipOval(
                          child: _buildProfileImage(),
                        ),
                      ),

                      SizedBox(width: 16.w),

                      // 유저 정보
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.matchData['userName'] ?? '구직자',
                              style: TextStyle(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'NotoSansKR',
                                color: Colors.black,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              _getGenderAgeText(),
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.grey[600],
                                fontFamily: 'NotoSansKR',
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 채팅 아이콘
                      IconButton(
                        icon: Icon(
                          Icons.chat_bubble_outline,
                          size: 28.sp,
                          color: Colors.blue,
                        ),
                        onPressed: _openChat,
                      ),
                    ],
                  ),

                  SizedBox(height: 32.h),

                  // 매칭 조건 정보
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20.r),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '매칭 조건',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'NotoSansKR',
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        _buildInfoRow('직무', widget.matchData['hopefulJob']),
                        _buildInfoRow('지역', widget.matchData['address']),
                        if (widget.matchData['careerTitle'] != null &&
                            widget.matchData['careerTitle'].toString().isNotEmpty)
                          _buildInfoRow('경력', _getCareerText()),
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

                  // Summary (있을 경우)
                  if (widget.matchData['summary'] != null &&
                      widget.matchData['summary'].toString().isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20.r),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '구직자 요청사항',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'NotoSansKR',
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            widget.matchData['summary'].toString(),
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.black87,
                              fontFamily: 'NotoSansKR',
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),
                  ],
                ],
              ),
            ),
          ),

          // 버튼 영역 (하단 고정)
          Container(
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _cancelWork,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      '취소',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _payUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      '페이 지급',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 프로필 이미지 빌드
  Widget _buildProfileImage() {
    final imageUrl = widget.matchData['userImage'];

    if (imageUrl != null && imageUrl.toString().isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.person,
          size: 40.sp,
          color: Colors.grey,
        ),
      );
    }

    return Icon(
      Icons.person,
      size: 40.sp,
      color: Colors.grey,
    );
  }

  /// 성별/나이 텍스트
  String _getGenderAgeText() {
    final gender = widget.matchData['gender'];
    final age = widget.matchData['age'];

    String genderText = '';
    if (gender == 1) {
      genderText = '남성';
    } else if (gender == 2) {
      genderText = '여성';
    }

    if (age != null && age > 0) {
      return '$genderText / ${age}세';
    }

    return genderText.isNotEmpty ? genderText : '정보 없음';
  }

  /// 경력 텍스트
  String _getCareerText() {
    final careerTitle = widget.matchData['careerTitle'] ?? '';
    final careerDuration = widget.matchData['careerDuration'] ?? '';

    if (careerDuration.isNotEmpty) {
      return '$careerTitle ($careerDuration)';
    }
    return careerTitle;
  }

  /// 정보 행 위젯
  Widget _buildInfoRow(String label, dynamic value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: Colors.black,
                fontFamily: 'NotoSansKR',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 채팅 열기
  void _openChat() {
    // TODO: 채팅방 생성 로직 구현 (기존 소스 사용)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('채팅 기능 준비 중입니다.')),
    );
  }

  /// 작업 취소
  Future<void> _cancelWork() async {
    // 확인 다이얼로그
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('작업 취소'),
        content: const Text('정말 작업을 취소하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('아니오'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('예'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/cancel_work'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matchId': widget.matchId,
          'userType': 'corp',
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('작업이 취소되었습니다.')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('취소 실패: ${response.body}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류 발생: $e')),
      );
    }
  }

  /// 페이 지급
  Future<void> _payUser() async {
    // 확인 다이얼로그
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('페이 지급'),
        content: const Text('구직자에게 페이를 지급하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('지급'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/cancel_work'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matchId': widget.matchId,
          'corpId': currentCorpId,
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('페이가 지급되었습니다.')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('페이 지급 실패: ${response.body}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류 발생: $e')),
      );
    }
  }
}
