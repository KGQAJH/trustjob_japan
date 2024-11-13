import 'package:flutter/material.dart';

class SalaryRange extends StatefulWidget {
  const SalaryRange({Key? key}) : super(key: key);

  @override
  SalaryRangeState createState() => SalaryRangeState();
}

class SalaryRangeState extends State<SalaryRange> {
  final TextEditingController salaryController1 = TextEditingController();
  final TextEditingController salaryController2 = TextEditingController();
  bool noSalaryPreference = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '월/연봉 설정',
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: salaryController1,
                enabled: !noSalaryPreference,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '만원',
                  labelStyle: TextStyle(
                    color: noSalaryPreference ? Colors.grey : Colors.black,
                  ),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 20),
            const Text('~'),
            const SizedBox(width: 20),
            Expanded(
              child: TextFormField(
                controller: salaryController2,
                enabled: !noSalaryPreference,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '만원',
                  labelStyle: TextStyle(
                    color: noSalaryPreference ? Colors.grey : Colors.black,
                  ),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Checkbox(
              value: noSalaryPreference,
              onChanged: (bool? value) {
                setState(() {
                  noSalaryPreference = value ?? false;
                  if (noSalaryPreference) {
                    salaryController1.clear();
                    salaryController2.clear();
                  }
                });
              },
              activeColor: const Color(0xFF7851A9),
            ),
            const SizedBox(width: 4),
            const Text(
              '상관없음',
              style: TextStyle(
                color: Colors.black,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
