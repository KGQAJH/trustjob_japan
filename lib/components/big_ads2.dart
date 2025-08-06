import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AdSlider2 extends StatefulWidget {
  @override
  _AdSliderState createState() => _AdSliderState();
}

class _AdSliderState extends State<AdSlider2> {
  Timer? _timer;
  int _currentIndex = 0;
  late PageController _pageController;

  // 이미지 경로 리스트
  final List<String> _adImages = [
    'assets/ads/big/ads_1.svg', // 첫 번째 이미지
    'assets/ads/big/ads_2.svg', // 두 번째 이미지
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pageController.jumpToPage(0);
      _startTimer();
    });
  }

  void _startTimer() {
    if (_adImages.isNotEmpty) {
      _timer = Timer.periodic(Duration(seconds: 5), (timer) {
        int nextIndex = (_currentIndex + 1) % _adImages.length;
        _pageController.animateToPage(
          nextIndex,
          duration: Duration(milliseconds: 500), // 애니메이션 지속 시간 설정
          curve: Curves.easeInOut, // 애니메이션 커브 설정
        );
        setState(() {
          _currentIndex = nextIndex;
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_adImages.isEmpty) {
      return Container(
        width: 360,
        height: 130,
        color: Colors.grey,
        child: Center(child: Text('광고를 불러오는 중...')),
      );
    }

    return Padding(
      // 좌우 12px, 하단 4px만 주어 배너-리스트 간격 최소화
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10), // 전체 컨테이너를 둥글게
        child: Container(
          height: 130, // 명시적 높이 설정
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemCount: _adImages.length,
                itemBuilder: (context, index) {
                  final adImagePath = _adImages[index];
                  return SvgPicture.asset(
                    adImagePath,
                    key: ValueKey(adImagePath), // 이미지 변경을 강제하기 위한 키 추가
                    width:
                        MediaQuery.of(context).size.width - 40, // 좌우 간격에 맞춘 너비
                    height: 130,
                    fit: BoxFit.cover, // 이미지를 꽉 채움
                  );
                },
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6), // 반투명한 검은색 배경
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${_adImages.length}', // 현재 이미지 번호와 총 이미지 개수
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
