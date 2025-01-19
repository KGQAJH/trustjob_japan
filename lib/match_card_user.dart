import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'components/top_navigation_bar_nomal_form.dart';


class MatchCardInfo extends StatefulWidget {
  @override
  _MatchCardInfoList createState() => _MatchCardInfoList();
}

class _MatchCardInfoList extends State<MatchCardInfo> {


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 상단 고정 바와 타이틀 바
          const FixedBar(),
          const TopNavigationBarNomalForm(title: "지원자 카드"),

          
              ],
            ),
          );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      color: Colors.white,
    );
  }
}
