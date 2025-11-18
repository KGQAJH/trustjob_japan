import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Future<DateTime?> showKoreanDatePicker(BuildContext context,
    {DateTime? initialDate}) async {
  DateTime now = DateTime.now();
  DateTime selected = initialDate ?? now;

  int selectedYear = selected.year;
  int selectedMonth = selected.month;
  int selectedDay = selected.day;

  final years = List.generate(100, (i) => now.year - i);
  final months = List.generate(12, (i) => i + 1);
  int daysInMonth = DateTime(selectedYear, selectedMonth + 1, 0).day;
  final days = List.generate(daysInMonth, (i) => i + 1);

  return await showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) {
      return StatefulBuilder(
        builder: (context, setState) {
          Widget buildWheel(List<int> items, int selectedValue,
              void Function(int) onSelected, String suffix) {
            final index = items.indexOf(selectedValue);
            final controller = FixedExtentScrollController(
              initialItem: index >= 0 ? index : 0,
            );
            return Expanded(
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: IgnorePointer(
                      child: Container(
                        height: 40.h,
                        color: const Color.fromARGB(255, 238, 230, 255),
                      ),
                    ),
                  ),
                  ListWheelScrollView.useDelegate(
                    controller: controller,
                    itemExtent: 40.h,
                    perspective: 0.003.w,
                    diameterRatio: 1.2.w,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (index) => onSelected(items[index]),
                    childDelegate: ListWheelChildBuilderDelegate(
                      builder: (context, index) => Center(
                        child: Text(
                          '${items[index]}$suffix',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w500,
                            color: items[index] == selectedValue
                                ? Colors.black
                                : Colors.grey,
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
            height: 0.45.sh,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
            ),
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            child: Column(
              children: [
                Text('생년월일을 선택해주세요',
                    style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black)),
                SizedBox(height: 0.05.sh),
                SizedBox(
                  height: 0.22.sh,
                  child: Row(
                    children: [
                      buildWheel(years, selectedYear,
                          (val) => setState(() => selectedYear = val), '년'),
                      buildWheel(months, selectedMonth,
                          (val) => setState(() => selectedMonth = val), '월'),
                      buildWheel(days, selectedDay,
                          (val) => setState(() => selectedDay = val), '일'),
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
                      backgroundColor: Color.fromARGB(255, 234, 179, 73),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero),
                    ),
                    child: Text('확인',
                        style: TextStyle(fontSize: 18.sp, color: Colors.white)),
                  ),
                ),
                SizedBox(height: 10.h)
              ],
            ),
          );
        },
      );
    },
  );
}
