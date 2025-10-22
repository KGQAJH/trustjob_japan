import 'package:flutter/material.dart';

class CitySelectWrap extends StatefulWidget {
  final List<String> selectedCities;
  final Function(List<String>) onChanged;

  const CitySelectWrap({
    Key? key,
    required this.selectedCities,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<CitySelectWrap> createState() => _CitySelectWrapState();
}

class _CitySelectWrapState extends State<CitySelectWrap> {
  late List<String> selected;

  final List<String> _cities = [
    // 서울
    '서울 강남', '서울 강동', '서울 강서', '서울 강북', '서울 송파', '서울 마포', '서울 중구', '서울 종로',
    '서울 영등포',

    // 경기
    '경기 수원', '경기 성남(분당/판교)', '경기 용인', '경기 고양', '경기 안산', '경기 안양', '경기 화성',
    '경기 평택', '경기 의정부', '경기 남양주', '경기 부천', '경기 시흥', '경기 하남',

    // 인천
    '인천 부평', '인천 남동', '인천 연수', '인천 송도',

    // 부산
    '부산 해운대', '부산 서면', '부산 남구', '부산 북구',

    // 대구
    '대구 수성', '대구 달서', '대구 중구',

    // 대전
    '대전 서구', '대전 유성', '대전 중구',

    // 광주
    '광주 북구', '광주 서구', '광주 동구',

    // 울산
    '울산 남구', '울산 중구',

    // 세종
    '세종 고운동', '세종 종촌동', '세종 새롬동',

    // 강원
    '강원 춘천', '강원 원주', '강원 강릉',

    // 충북
    '충북 청주', '충북 충주', '충북 제천',

    // 충남
    '충남 천안', '충남 아산', '충남 공주', '충남 서산',

    // 전북
    '전북 전주', '전북 군산', '전북 익산',

    // 전남
    '전남 순천', '전남 여수', '전남 목포',

    // 경북
    '경북 구미', '경북 포항', '경북 경산',

    // 경남
    '경남 창원', '경남 김해', '경남 진주', '경남 양산',

    // 제주
    '제주 제주시', '제주 서귀포',
  ];

  @override
  void initState() {
    super.initState();
    _updateFromInitialValues();
  }

  @override
  void didUpdateWidget(CitySelectWrap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCities != oldWidget.selectedCities) {
      _updateFromInitialValues();
    }
  }

  void _updateFromInitialValues() {
    selected = [...widget.selectedCities];
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _cities.map((city) {
        final isSelected = selected.contains(city);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                selected.remove(city);
              } else if (selected.length < 3) {
                selected.add(city);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('최대 3개까지 선택 가능합니다.')),
                );
              }
              widget.onChanged(selected); // 외부에 전달
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.white,
              border: Border.all(
                color: isSelected ? Color.fromARGB(255, 0, 0, 0) : Colors.grey,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              city,
              style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w500,
                  fontSize: 12),
            ),
          ),
        );
      }).toList(),
    );
  }
}
