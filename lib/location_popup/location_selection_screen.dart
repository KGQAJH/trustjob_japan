import 'package:flutter/material.dart';
import 'search.dart';
import 'location_chip.dart';
import 'location_tabs.dart';
import 'location_list.dart';
import 'footer_buttons.dart';

class LocationSelectionScreen extends StatelessWidget {
  const LocationSelectionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                '근무지역 선택',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SearchBar1(),
            const SizedBox(height: 16),
            const SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  LocationChip(label: '현재 위치', isSelected: true),
                  LocationChip(label: '광명시'),
                  LocationChip(label: '광명시'),
                  LocationChip(label: '광명시'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const LocationTabs(),
            const Expanded(
              child: LocationList(),
            ),
            const FooterButtons(),
          ],
        ),
      ),
    );
  }
}
