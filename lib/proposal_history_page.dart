import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'components/top_navigation_bar_nomal_form_main.dart';

class ProposalHistoryPage extends StatefulWidget {
  final String currentUserType;

  const ProposalHistoryPage({
    super.key,
    required this.currentUserType,
  });

  @override
  State<ProposalHistoryPage> createState() => _ProposalHistoryPageState();
}

class _ProposalHistoryPageState extends State<ProposalHistoryPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _proposals = [];
  bool _isScrolled = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadProposals();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final scrollOffset = _scrollController.offset;
    final isScrolled = scrollOffset > 50;

    if (isScrolled != _isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }

  Future<void> _loadProposals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final corpId = prefs.getString('corpId') ?? '';
      final currentUserType =
          prefs.getString('currentUserType') ?? widget.currentUserType;

      final proposerId = currentUserType == 'corp' ? corpId : userId;

      final response = await http.get(
        Uri.parse(
            'https://api.itlab.io.kr/proposals?proposer_id=$proposerId&proposer_type=$currentUserType'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _proposals = List<Map<String, dynamic>>.from(data['proposals'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ 제안 히스토리 로드 오류: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // 상단 네비게이션
          TopNavigationBarNomalFormMain(
            title: '제안 히스토리',
            currentUserType: widget.currentUserType,
            isScrolled: _isScrolled,
          ),

          // 내용
          Expanded(
            child: _isLoading
                ? Center(
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: Lottie.asset(
                        'assets/lottie/loading_ui.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                : _proposals.isEmpty
                    ? _buildEmptyState()
                    : _buildProposalList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.handshake_outlined,
            size: 80.sp,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 16.h),
          Text(
            '아직 제안한 항목이 없습니다',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '관심 있는 게시물에 제안을 보내보세요',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'NotoSansKR',
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProposalList() {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16.r),
      itemCount: _proposals.length,
      itemBuilder: (context, index) {
        final proposal = _proposals[index];
        return _buildProposalCard(proposal);
      },
    );
  }

  Widget _buildProposalCard(Map<String, dynamic> proposal) {
    final status = proposal['status']?.toString() ?? 'pending';
    final postTitle = proposal['post_title']?.toString() ?? '제목 없음';
    final message = proposal['message']?.toString() ?? '';
    final createdAt = proposal['created_at']?.toString() ?? '';

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'accepted':
        statusColor = Colors.green;
        statusText = '수락됨';
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusText = '거절됨';
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = Colors.orange;
        statusText = '대기 중';
        statusIcon = Icons.schedule;
    }

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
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
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 상태 표시
            Row(
              children: [
                Icon(
                  statusIcon,
                  size: 16.sp,
                  color: statusColor,
                ),
                SizedBox(width: 6.w),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'NotoSansKR',
                    color: statusColor,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(createdAt),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'NotoSansKR',
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),

            SizedBox(height: 12.h),

            // 게시물 제목
            Text(
              postTitle,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansKR',
                color: Colors.black,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            SizedBox(height: 8.h),

            // 제안 메시지
            if (message.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'NotoSansKR',
                    color: Colors.black,
                    height: 1.4,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
            ],

            // 액션 버튼
            if (status == 'pending') ...[
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          _cancelProposal(proposal['id']?.toString() ?? ''),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.grey.shade100,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      child: Text(
                        '제안 취소',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (status == 'accepted') ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _openChat(proposal),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      child: Text(
                        '채팅하기',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansKR',
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays}일 전';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}시간 전';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}분 전';
      } else {
        return '방금 전';
      }
    } catch (e) {
      return dateString;
    }
  }

  Future<void> _cancelProposal(String proposalId) async {
    try {
      final response = await http.delete(
        Uri.parse('https://api.itlab.io.kr/proposals/$proposalId'),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('제안을 취소했습니다.'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadProposals(); // 목록 새로고침
      }
    } catch (e) {
      print('❌ 제안 취소 오류: $e');
    }
  }

  void _openChat(Map<String, dynamic> proposal) {
    // 채팅 페이지로 이동하는 로직
    // Navigator.pushNamed(context, '/chat', arguments: {...});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('채팅 기능은 준비 중입니다.'),
        backgroundColor: Colors.blue,
      ),
    );
  }
}
