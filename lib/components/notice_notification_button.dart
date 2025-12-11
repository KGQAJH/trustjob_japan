import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math' as math;
import '../services/in_app_notic_and_event.dart';
import '../config/app_config.dart';
import '../comunity/notice_detail_page.dart';

/// 공지사항 페이지로 이동하는 버튼 (공지사항 탭)
///
/// • 연한 파란색 배경
/// • 좌측에 notice.svg 아이콘
/// • 우측에 공지사항 제목 랜덤 표시
/// • 탭하면 InAppNoticAndEvent 페이지의 공지사항 탭으로 이동
class NoticeNotificationButton extends StatefulWidget {
  final String currentUserType;
  final int? tabIndex; // 탭 인덱스 (변경 시 공지사항 재로드)

  const NoticeNotificationButton({
    super.key,
    required this.currentUserType,
    this.tabIndex,
  });

  @override
  State<NoticeNotificationButton> createState() => _NoticeNotificationButtonState();
}

class _NoticeNotificationButtonState extends State<NoticeNotificationButton> {
  String? _randomNoticeTitle;
  Map<String, dynamic>? _selectedNotice; // 선택된 공지사항 전체 정보 저장
  bool _isLoading = true;
  int? _lastTabIndex; // 마지막 탭 인덱스 저장

  @override
  void initState() {
    super.initState();
    _lastTabIndex = widget.tabIndex;
    _loadRandomNotice();
  }

  @override
  void didUpdateWidget(NoticeNotificationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 탭 인덱스가 변경되었고, 데일리 탭(인덱스 0)으로 돌아온 경우 공지사항 다시 로드
    if (widget.tabIndex != null &&
        widget.tabIndex != _lastTabIndex &&
        widget.tabIndex == 0) {
      _lastTabIndex = widget.tabIndex;
      _loadRandomNotice();
    }
  }

  /// 공지사항 목록을 불러와서 랜덤으로 하나 선택 (카테고리: notice)
  Future<void> _loadRandomNotice() async {
    try {
      // 실제 사용자 타입 확인 (SharedPreferences에서)
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final corpId = prefs.getString('corpId');

      String actualUserType = widget.currentUserType;
      if (userId != null && userId.isNotEmpty) {
        actualUserType = 'user';
      } else if (corpId != null && corpId.isNotEmpty) {
        actualUserType = 'corp';
      }

      // API 호출 (공지사항만)
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/notice-board?type=$actualUserType&category=notice'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] && data['items'] != null) {
          final List<dynamic> items = data['items'];
          if (items.isNotEmpty) {
            // 랜덤으로 하나 선택
            final randomIndex = math.Random().nextInt(items.length);
            final selectedNotice = Map<String, dynamic>.from(items[randomIndex]);
            setState(() {
              _selectedNotice = selectedNotice;
              _randomNoticeTitle = selectedNotice['title'] ?? '공지사항 확인하기';
              _isLoading = false;
            });
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('공지사항 로드 실패: $e');
    }

    // 실패 시 기본 텍스트 표시
    setState(() {
      _randomNoticeTitle = '공지사항 확인하기';
      _isLoading = false;
    });
  }

  /// 선택된 공지사항 상세 페이지로 이동
  void _navigateToNoticeDetail() async {
    if (_selectedNotice == null) {
      // 공지사항이 없으면 전체 목록 페이지로 이동 (공지사항 탭)
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => InAppNoticAndEvent(
            currentUserType: widget.currentUserType,
            initialTabIndex: 0, // 공지사항 탭
          ),
        ),
      );
      return;
    }

    // 조회수 증가 API 호출 (백그라운드)
    try {
      await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/notice-board/${_selectedNotice!['id']}'),
      );
    } catch (e) {
      debugPrint('조회수 증가 실패: $e');
    }

    // 상세 페이지로 이동
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoticeDetailPage(
          post: {
            'id': _selectedNotice!['id'],
            'title': _selectedNotice!['title'],
            'content': _selectedNotice!['content'],
            'created_at': _selectedNotice!['created_at'],
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        // 블루 계열 연한 배경
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF2196F3).withOpacity(0.12), // 연한 파란색
            const Color(0xFF1976D2).withOpacity(0.18), // 조금 더 진한 파란색
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // 좌측 아이콘
          SvgPicture.asset(
            'assets/daily/notice.svg',
            width: 24,
            height: 24,
          ),
          const SizedBox(width: 12),
          // 중앙 제목
          Expanded(
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InAppNoticAndEvent(
                    currentUserType: widget.currentUserType,
                    initialTabIndex: 0, // 공지사항 탭
                  ),
                ),
              ),
              child: Text(
                _isLoading ? '공지사항 확인하기' : (_randomNoticeTitle ?? '공지사항 확인하기'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black, // 검정색 텍스트
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // 우측 > 버튼
          if (_selectedNotice != null)
            InkWell(
              onTap: _navigateToNoticeDetail,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(4),
                child: const Icon(
                  Icons.chevron_right,
                  color: Colors.black87, // 검정색 계열
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
