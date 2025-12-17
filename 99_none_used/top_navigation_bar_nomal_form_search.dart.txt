import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '/function/back_act_btn.dart';

class TopNavigationBarNomalFormSearch extends StatefulWidget {
  final String title;
  final void Function(String)? onSearchChanged;
  final void Function(String)? onSearchSubmitted;
  final bool isScrolled; // Scroll state for gradient effect

  const TopNavigationBarNomalFormSearch({
    Key? key,
    required this.title,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.isScrolled = false,
  }) : super(key: key);

  @override
  State<TopNavigationBarNomalFormSearch> createState() =>
      _TopNavigationBarNomalFormState();
}

class _TopNavigationBarNomalFormState
    extends State<TopNavigationBarNomalFormSearch> {
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double baseTopPadding = 12.h;
    final double dynamicTopPadding = media.viewPadding.top > baseTopPadding ? media.viewPadding.top : baseTopPadding;

    return Column(
      children: [
        // 상단: 뒤로가기  타이틀
        Padding(
          padding: EdgeInsets.only(left: 10.w, top: dynamicTopPadding, right: 10.w),
          child: Row(
            children: [
              SizedBox(
                width: 40.w,
                child: const BackActButton(),
              ),
              SizedBox(width: 8.w),
              Text(
                widget.title,
                style: const TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 4.h),

        // 🔍 검색창 (title 아래)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 50,
            decoration: ShapeDecoration(
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 1, color: Colors.black),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: TextField(
                      controller: _searchController,
                      onChanged: widget.onSearchChanged,
                      onSubmitted: widget.onSearchSubmitted,
                      decoration: const InputDecoration(
                        hintText: '찾고 싶은 직종 입력!',
                        hintStyle: TextStyle(
                          color: Color(0xFF9D9D9D),
                          fontSize: 12,
                          fontFamily: 'NotoSansKR-Bold',
                          fontWeight: FontWeight.w700,
                        ),
                        // ▼ 모든 상태의 보더 제거
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,

                        isCollapsed: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 5),
                      ),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontFamily: 'NotoSansKR',
                      ),
                      textAlignVertical: TextAlignVertical.center,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 5.0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final kw = _searchController.text.trim();
                      if (kw.isNotEmpty) {
                        // 버튼 클릭 → submit 과 동일하게 전달
                        widget.onSearchSubmitted?.call(kw);
                      }
                    },
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: SvgPicture.asset('assets/icon_img/btn_search.svg'),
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
}
