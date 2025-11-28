import 'package:flutter/material.dart';
import '../components/top_navigation_bar_nomal_form.dart';
import '../components/bottom_nv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:lottie/lottie.dart'; // ⬅️ Lottie 애니메이션
import '../comunity/notice_detail_page.dart';

const baseUrl = String.fromEnvironment('API_BASE_URL',
    defaultValue: 'https://api.itlab.io.kr');

class InAppNoticAndEvent extends StatefulWidget {
  final String currentUserType;

  const InAppNoticAndEvent({
    super.key,
    required this.currentUserType,
  });

  @override
  State<InAppNoticAndEvent> createState() => _InAppNoticAndEvent();
}

class _InAppNoticAndEvent extends State<InAppNoticAndEvent> {
  String? userId;
  String? corpId;
  String userName = '';
  String companyName = '';
  bool isLoading = true;
  String userImageUrl = ''; // ← 프로필 이미지 URL 저장용
  List<Map<String, dynamic>> notices = []; // 공지사항 목록
  String actualUserType = ''; // 실제 사용자 타입 (user 또는 corp)

  @override
  void initState() {
    super.initState();
    print(
        '✅ [InAppNoticAndEvent] currentUserType 파라미터: ${widget.currentUserType}');
    _initializeUserType();
  }

  // 사용자 타입 확인 및 초기화
  Future<void> _initializeUserType() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // SharedPreferences에서 userId와 corpId 확인
      userId = prefs.getString('userId');
      corpId = prefs.getString('corpId');

      // 실제 로그인 타입 확인
      if (userId != null && userId!.isNotEmpty) {
        actualUserType = 'user';
        print('✅ 로그인 타입: 개인회원 (userId: $userId)');
      } else if (corpId != null && corpId!.isNotEmpty) {
        actualUserType = 'corp';
        print('✅ 로그인 타입: 기업회원 (corpId: $corpId)');
      } else {
        // 파라미터로 전달된 currentUserType 사용
        actualUserType = widget.currentUserType;
        print(
            '⚠️ SharedPreferences에 userId/corpId 없음, 파라미터 사용: $actualUserType');
      }

      // 공지사항 로드
      await _loadNotices();
    } catch (error) {
      print('❌ 사용자 타입 확인 실패: $error');
      actualUserType = widget.currentUserType;
      await _loadNotices();
    }
  }

  // 공지사항 목록 불러오기
  Future<void> _loadNotices() async {
    try {
      // target_type에 맞는 공지사항 조회
      // user일 경우: target_type='user' OR target_type='all'
      // corp일 경우: target_type='corp' OR target_type='all'
      final response = await http.get(
        Uri.parse('$baseUrl/notice-board?type=$actualUserType'),
      );

      print('📡 공지사항 API 요청: $baseUrl/notice-board?type=$actualUserType');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          setState(() {
            notices = List<Map<String, dynamic>>.from(data['items']);
            isLoading = false;
          });
          print('✅ 공지사항 ${data['count']}개 로드 완료 (타입: $actualUserType)');

          // 로드된 공지사항의 target_type 확인
          for (var notice in notices) {
            print(
                '  - ${notice['title']} (target_type: ${notice['target_type']})');
          }
        } else {
          print('❌ 공지사항 로드 실패: ${data['error']}');
          setState(() {
            isLoading = false;
          });
        }
      } else {
        print('❌ 공지사항 API 오류: ${response.statusCode}');
        setState(() {
          isLoading = false;
        });
      }
    } catch (error) {
      print('❌ 공지사항 로드 예외: $error');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Lottie.asset(
              'assets/lottie/loading_ui.json',
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TopNavigationBarNomalForm(
            title: '공지사항 & 이벤트',
            onBack: () => Navigator.pop(context),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: notices.isEmpty
                ? const Center(
                    child: Text(
                      '등록된 공지사항이 없습니다.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF9D9D9D),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        // 공지사항 목록 동적 생성
                        ...notices.map((notice) {
                          // 제목을 subtitle로 사용할 수 있도록 첫 줄 추출
                          String subtitle = notice['content'] != null
                              ? (notice['content'].split('\n').first.length > 30
                                  ? '${notice['content'].split('\n').first.substring(0, 30)}...'
                                  : notice['content'].split('\n').first)
                              : '';

                          return Column(
                            children: [
                              _buildMenuItem(
                                context,
                                'assets/icon_img/info/info_option.svg',
                                notice['title'] ?? '제목 없음',
                                subtitle,
                                onTap: () async {
                                  // 상세 페이지로 이동 (조회수 증가는 API에서 자동 처리)
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => NoticeDetailPage(
                                        post: {
                                          'id': notice['id'],
                                          'title': notice['title'],
                                          'content': notice['content'],
                                          'created_at': notice['created_at'],
                                        },
                                      ),
                                    ),
                                  );

                                  // 조회수 증가 API 호출 (백그라운드)
                                  try {
                                    await http.get(
                                      Uri.parse(
                                          '$baseUrl/notice-board/${notice['id']}'),
                                    );
                                  } catch (e) {
                                    print('조회수 증가 실패: $e');
                                  }
                                },
                              ),
                              buildDivider(),
                            ],
                          );
                        }),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBarWidget(
        selectedMenu: 'MY',
        currentUserType: widget.currentUserType,
      ),
    );
  }

  Widget buildDivider() {
    return const Divider(
      thickness: 0.5,
      height: 1,
      color: Color(0xFFE0E0E0),
      indent: 20,
      endIndent: 20,
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    String svgAssetPath,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap, // 눌렀을 때만 실행
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color.fromARGB(255, 245, 245, 245),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: SvgPicture.asset(
                svgAssetPath,
                width: 24,
                height: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF9D9D9D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
