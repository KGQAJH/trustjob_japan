import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'widgets/safe_network_image.dart';
import 'daily_work_user.dart';
import 'daily_work_corp.dart';

class DailyMatchSuccessPopup extends StatelessWidget {
  final String currentUserType; // 'user' or 'corp'
  final Map<String, dynamic> matchData;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const DailyMatchSuccessPopup({
    Key? key,
    required this.currentUserType,
    required this.matchData,
    required this.onAccept,
    required this.onReject,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
      ),
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 메인 콘텐츠 영역
          Padding(
            padding: EdgeInsets.all(24.r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 메인 라벨
                Text(
                  _getMainLabel(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'NotoSansKR',
                  ),
                ),

                SizedBox(height: 24.h),

                // 프로필 사진
                Container(
                  width: 100.w,
                  height: 100.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  child: ClipOval(
                    child: _buildProfileImage(),
                  ),
                ),

                SizedBox(height: 20.h),

                // Summary (null이 아닐 때만 표시)
                if (matchData['summary'] != null && matchData['summary'].toString().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      matchData['summary'].toString(),
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.black,
                        fontFamily: 'NotoSansKR',
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                ],

                // 매칭 정보
                _buildMatchInfo(context),
              ],
            ),
          ),

          // 수락/거절 버튼 (하단 고정, 간격 없이 이어짐)
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.grey[300],
                  child: InkWell(
                    onTap: () => _handleReject(context),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      alignment: Alignment.center,
                      child: Text(
                        '거절',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Material(
                  color: Colors.black,
                  child: InkWell(
                    onTap: () => _handleAccept(context),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      alignment: Alignment.center,
                      child: Text(
                        '수락',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: 'NotoSansKR',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 메인 라벨 생성
  String _getMainLabel() {
    if (currentUserType == 'user') {
      final corpName = matchData['corpName'] ?? '기업';
      return '$corpName에서 애타게 찾고있어요! 🎆';
    } else {
      final userName = matchData['userName'] ?? '구직자';
      return '${userName}님을 추천드려요! 🎆';
    }
  }

  /// 프로필 이미지 빌드
  Widget _buildProfileImage() {
    final imageUrl = currentUserType == 'user'
        ? matchData['corpImage']
        : matchData['userImage'];

    if (imageUrl != null && imageUrl.toString().isNotEmpty) {
      return SafeNetworkImage(
        imageUrl: imageUrl.toString(),
        fit: BoxFit.cover,
        errorWidget: Icon(
          currentUserType == 'user' ? Icons.business : Icons.person,
          size: 60.sp,
          color: Colors.grey,
        ),
      );
    }

    return Icon(
      currentUserType == 'user' ? Icons.business : Icons.person,
      size: 60.sp,
      color: Colors.grey,
    );
  }

  /// 매칭 정보 빌드
  Widget _buildMatchInfo(BuildContext context) {
    if (currentUserType == 'user') {
      // 구직자가 보는 기업 정보
      return _buildCorpInfo();
    } else {
      // 기업이 보는 구직자 정보
      return _buildUserInfo();
    }
  }

  /// 기업 정보 (구직자가 봄)
  Widget _buildCorpInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('기업명', matchData['corpName']),
        _buildInfoRow('위치', matchData['address']),
        _buildInfoRow('원하는 직무', matchData['jobTitle']),
      ],
    );
  }

  /// 구직자 정보 (기업이 봄)
  Widget _buildUserInfo() {
    List<Widget> infoRows = [
      _buildInfoRow('유저이름', matchData['userName']),
      _buildInfoRow('거주 위치', matchData['address']),
      _buildInfoRow('원하는 직무', matchData['hopefulJob']),
    ];

    // 경력 조건부 노출 (업체와 유저가 입력한 직무가 동일하고 경력이 있을 때만)
    final userHopefulJob = matchData['hopefulJob']?.toString().toLowerCase();
    final corpJobTitle = matchData['corpJobTitle']?.toString().toLowerCase();
    final careerTitle = matchData['careerTitle'];

    if (userHopefulJob != null &&
        corpJobTitle != null &&
        userHopefulJob == corpJobTitle &&
        careerTitle != null &&
        careerTitle.toString().isNotEmpty) {
      infoRows.add(_buildInfoRow('경력', careerTitle));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: infoRows,
    );
  }

  /// 정보 행 위젯
  Widget _buildInfoRow(String label, dynamic value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90.w,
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

  /// 수락 처리
  Future<void> _handleAccept(BuildContext context) async {
    try {
      final matchId = matchData['matchId'];

      print('=== 수락 처리 시작 ===');
      print('matchId: $matchId');
      print('currentUserType: $currentUserType');
      print('matchData: $matchData');

      final response = await http.post(
        Uri.parse('http://15.165.253.125:3000/daily_match/respond'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'matchId': matchId,
          'userType': currentUserType,
          'action': 'accept',
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(utf8.decode(response.bodyBytes));
        print('수락 성공! 작업 페이지로 이동 시작');
        print('Response matchState: ${responseData['matchState']}');

        if (!context.mounted) {
          print('context not mounted after API call');
          return;
        }

        // 양쪽이 모두 수락한 경우(complete)에만 작업 페이지 표시
        // 테스트용: 한쪽만 수락해도 표시
        if (responseData['matchState'] == 'complete' ||
            responseData['matchState'] == 'user_accept' ||
            responseData['matchState'] == 'corp_accept') {
          print('수락 완료! 바텀시트 표시 (matchState: ${responseData['matchState']})');

          // 팝업 닫기
          Navigator.pop(context);

          // 약간의 딜레이
          await Future.delayed(const Duration(milliseconds: 200));

          if (!context.mounted) {
            print('context not mounted before navigation');
            return;
          }

          print('바텀시트 표시 시작 - matchId: $matchId');

          // 작업 페이지를 바텀시트로 표시
          if (currentUserType == 'user') {
            print('유저 작업 페이지 바텀시트 호출');
            showDailyWorkUserBottomSheet(context, matchId, matchData);
          } else {
            print('기업 작업 페이지 바텀시트 호출');
            showDailyWorkCorpBottomSheet(context, matchId, matchData);
          }

          print('바텀시트 표시 완료');
        } else {
          // 한쪽만 수락한 경우
          print('한쪽만 수락함. matchState: ${responseData['matchState']}');

          // 팝업 닫기
          Navigator.pop(context);

          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(responseData['message'] ?? '매칭을 수락했습니다. 상대방의 수락을 기다립니다.')),
          );
        }

        onAccept();
      } else {
        print('수락 실패: ${response.statusCode}');
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('수락 처리 실패: ${response.body}')),
        );
      }
    } catch (e, stackTrace) {
      print('수락 처리 중 오류: $e');
      print('Stack trace: $stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('수락 처리 중 오류 발생: $e')),
      );
    }
  }

  /// 거절 처리
  void _handleReject(BuildContext context) {
    // 팝업만 닫기
    Navigator.pop(context);
  }
}
