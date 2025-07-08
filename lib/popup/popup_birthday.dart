import 'package:flutter/material.dart';

Future<DateTime?> showKoreanDatePicker(BuildContext context, {DateTime? initialDate}) async {
  DateTime now = DateTime.now();
  DateTime selected = initialDate ?? now;

  int selectedYear = selected.year;
  int selectedMonth = selected.month;
  int selectedDay = selected.day;

  final years = List.generate(100, (i) => now.year - i);
  final months = List.generate(12, (i) => i + 1);
  final days = List.generate(31, (i) => i + 1);

  final screenHeight = MediaQuery.of(context).size.height;

  return await showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) {
      return StatefulBuilder(
        builder: (context, setState) {
          Widget buildWheel(List<int> items, int selectedValue, void Function(int) onSelected, String suffix) {
            final controller = FixedExtentScrollController(initialItem: items.indexOf(selectedValue));
            return Expanded(
              child: Stack(
                children: [
                  const Positioned(top: 90, left: 0, right: 0, height: 40, child: ColoredBox(color: Color.fromARGB(255, 238, 230, 255))),
                  ListWheelScrollView.useDelegate(
                    controller: controller,
                    itemExtent: 40,
                    perspective: 0.003,
                    diameterRatio: 1.2,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (index) => onSelected(items[index]),
                    childDelegate: ListWheelChildBuilderDelegate(
                      builder: (context, index) => Center(
                        child: Text(
                          '${items[index]}$suffix',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: items[index] == selectedValue ? Colors.black : Colors.grey,
                          ),
                        ),
                      ),
                      childCount: items.length,
                    ),
                  ),
                ],
              ),
            );
          }

          return Container(
            height: screenHeight * 0.45,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                const Text('생년월일을 선택해주세요', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                SizedBox(height: screenHeight * 0.05),
                SizedBox(
                  height: screenHeight * 0.22,
                  child: Row(
                    children: [
                      buildWheel(years, selectedYear, (val) => setState(() => selectedYear = val), '년'),
                      buildWheel(months, selectedMonth, (val) => setState(() => selectedMonth = val), '월'),
                      buildWheel(days, selectedDay, (val) => setState(() => selectedDay = val), '일'),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop(
                        DateTime(selectedYear, selectedMonth, selectedDay),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7851A9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    ),
                    child: const Text('확인', style: TextStyle(fontSize: 18, color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 10)
              ],
            ),
          );
        },
      );
    },
  );
}
