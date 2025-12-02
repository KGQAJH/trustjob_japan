import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trustjob/function/back_act_btn.dart';
import 'package:trustjob/input_data/user/0_upload_shape.dart';
import 'package:trustjob/input_data/corp/0_upload_shape.dart';

class TopNavigationBarNomalFormMain extends StatefulWidget {
  final String title;
  final String currentUserType; // 'user' or 'corp'
  final Function(bool)? onReportModeChanged; // ✅ 신고 모드 콜백 추가
  final VoidCallback? onSettings; // ✅ 설정 버튼 콜백 추가
  final List<Tab>? tabs; // Optional tab list
  final TabController? tabController; // Optional tab controller
  final bool isScrolled; // Scroll state for gradient effect
  final VoidCallback? onBack;

  const TopNavigationBarNomalFormMain({
    Key? key,
    required this.title,
    required this.currentUserType,
    this.onReportModeChanged, // ✅ 신고 모드 콜백
    this.onSettings, // ✅ 설정 버튼 콜백
    this.tabs,
    this.tabController,
    this.isScrolled = false,
    this.onBack,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormMain> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormMain> {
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
                        fontSize: 23.sp,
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
                    if (widget.onReportModeChanged != null)
                      IconButton(
                        icon: const Icon(Icons.report_outlined,
                            color: Colors.red),
                        onPressed: () {
                          // 신고 모드 활성화
                          widget.onReportModeChanged?.call(true);
                        },
                      ),
                    if (widget.onSettings != null)
                      IconButton(
                        icon: Icon(Icons.settings,
                            color: Color(0xFFEAB349)),
                        onPressed: widget.onSettings,
                      ),
                  ],
                )
              ],
            ),
          ),
          if (widget.tabs != null && widget.tabController != null)
            Container(
              height: 30.h,
              color: Colors.white,
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: TabBar(
                controller: widget.tabController,
                labelColor: Color.fromARGB(255, 234, 179, 73),
                unselectedLabelColor: Colors.grey,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  fontSize: 15.sp,
                  height: 1.0,
                ),
                unselectedLabelStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'NotoSansKR',
                  fontSize: 15.sp,
                  height: 1.0,
                ),
                indicator: const BoxDecoration(),
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.label,
                padding: EdgeInsets.zero,
                labelPadding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 0),
                tabs: widget.tabs!,
              ),
            ),
        ],
      ),
    );
  }
}
