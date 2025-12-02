import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/function/back_act_btn.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/input_data/corp/0_upload_shape.dart';

class TopNavigationBarNomalFormInfo extends StatefulWidget {
  final String title;
  final String currentUserType; // 'user' or 'corp'
  final bool isScrolled; // Scroll state for gradient effect
  final VoidCallback? onBack;

  const TopNavigationBarNomalFormInfo({
    Key? key,
    required this.title,
    required this.currentUserType,
    this.isScrolled = false,
    this.onBack,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormInfo> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormInfo> {
  String? _userId;
  String? _corpId;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final loadedUserId = prefs.getString('userId') ?? '';
    final loadedCorpId = prefs.getString('corpId') ?? '';

    if (mounted) {
      setState(() {
        _userId = loadedUserId;
        _corpId = loadedCorpId;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding
        ? media.viewPadding.top
        : baseTopPadding;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.only(
                left: 10.w, top: dynamicTopPadding, right: 10.w, bottom: 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (widget.onBack != null)
                      SizedBox(
                        width: 40.w,
                        child: BackActButton(onPressed: widget.onBack),
                      )
                    else
                      SizedBox(width: 8.w),
                    SizedBox(width: 8.w),
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontFamily: 'NotoSansKR',
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: Color.fromARGB(255, 234, 179, 73),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // ✅ 임시 버튼
                    TextButton(
                      onPressed: () {
                        if (widget.currentUserType == 'user' && _userId != null && _userId!.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserCareerImage(userId: _userId!),
                            ),
                          );
                        } else if (widget.currentUserType == 'corp' && _corpId != null && _corpId!.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CorpCareerImage(corpId: _corpId!),
                            ),
                          );
                        }
                      },
                      child: Text(
                        '임시',
                        style: TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 14.sp,
                          color: Color(0xFFEAB349),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.store,
                          color: Color(0xFFEAB349)), // 🛍 상점 아이콘
                      onPressed: () {
                        // 기업 vs 유저 두 경로로 라우팅 분기
                        final isCorp =
                            widget.currentUserType == 'corp'; // ← 조건 문자열 확인

                        Navigator.pushNamed(
                          context,
                          isCorp
                              ? '/SubscriptionPage'
                              : '/SubscriptionPageUser',
                          arguments: {
                            'userId': _userId,
                            'corpId': _corpId,
                            'currentUserType': widget.currentUserType,
                          },
                        );
                      },
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
