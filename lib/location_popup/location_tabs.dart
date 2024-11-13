import 'package:flutter/material.dart';

class LocationTabs extends StatelessWidget {
  const LocationTabs({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 2,
      child: TabBar(
        tabs: [
          Tab(text: '시/도'),
          Tab(text: '시/군/구'),
        ],
        labelColor: Colors.black,
        unselectedLabelColor: Color(0xFFC2C2C2),
        indicatorColor: Color(0xFF7851A9),
      ),
    );
  }
}
