import 'package:flutter/material.dart';

class LocationList extends StatelessWidget {
  const LocationList({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final locations = [
      '서울',
      '경기',
      '인천',
      '강원',
      '대전',
      '세종',
      '충남',
      '충북',
      '부산',
      '울산',
    ];

    return ListView.builder(
      itemCount: locations.length,
      itemBuilder: (context, index) {
        return ListTile(
          title: Text(locations[index]),
          onTap: () {
            // Handle location selection
          },
        );
      },
    );
  }
}
