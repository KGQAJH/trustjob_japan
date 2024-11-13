import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WorkConditions extends StatefulWidget {
  const WorkConditions({Key? key}) : super(key: key);

  @override
  _WorkConditionsState createState() => _WorkConditionsState();
}

class _WorkConditionsState extends State<WorkConditions> {
  DateTime? selectedDate;
  bool noDatePreference = false; // Checkbox state for date preference
  bool noSalaryPreference = false; // Checkbox state for salary preference
  final TextEditingController dateController = TextEditingController();
  final TextEditingController salaryController1 = TextEditingController();
  final TextEditingController salaryController2 = TextEditingController();

  // Function to format salary input with commas
  String formatCurrency(String value) {
    if (value.isEmpty) return '';
    final formatter = NumberFormat('#,###');
    return formatter.format(int.parse(value.replaceAll(',', '')));
  }

  // Limit input to 5 digits and add commas
  void _onSalaryChanged(TextEditingController controller) {
    String text = controller.text.replaceAll(',', '');
    if (text.length > 5) {
      text = text.substring(0, 5); // Limit to 5 digits
    }
    controller.value = TextEditingValue(
      text: formatCurrency(text),
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void initState() {
    super.initState();

    // Listeners to update the salary fields with commas and limit digits
    salaryController1.addListener(() => _onSalaryChanged(salaryController1));
    salaryController2.addListener(() => _onSalaryChanged(salaryController2));
  }

  @override
  void dispose() {
    dateController.dispose();
    salaryController1.dispose();
    salaryController2.dispose();
    super.dispose();
  }

  // Date picker function
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        dateController.text = DateFormat('yyyy-MM-dd').format(selectedDate!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      color: const Color(0xFFF5F5F5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          const Text(
            '근무일시',
            style: TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: dateController,
                  readOnly: true,
                  enabled: !noDatePreference, // Disable if "상관없음" is checked
                  decoration: const InputDecoration(
                    labelText: '희망 출근 날짜',
                    labelStyle: TextStyle(
                      color: Color(0xFFC2C2C2),
                      fontSize: 13,
                    ),
                    border: OutlineInputBorder(),
                  ),
                  onTap: () {
                    if (!noDatePreference) _selectDate(context);
                  },
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  if (!noDatePreference) _selectDate(context);
                },
                child: const Icon(Icons.calendar_today, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Checkbox(
                value: noDatePreference,
                onChanged: (bool? value) {
                  setState(() {
                    noDatePreference = value ?? false;
                    if (noDatePreference) {
                      dateController.clear(); // Clear date field if unchecked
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
          const SizedBox(height: 23),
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
                  enabled: !noSalaryPreference, // Disable if "상관없음" is checked
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '만원',
                    labelStyle: TextStyle(
                      color: noSalaryPreference
                          ? Colors.grey // Dimmed color if disabled
                          : Colors.black, // Normal color if enabled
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
                  enabled: !noSalaryPreference, // Disable if "상관없음" is checked
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '만원',
                    labelStyle: TextStyle(
                      color: noSalaryPreference
                          ? Colors.grey // Dimmed color if disabled
                          : Colors.black, // Normal color if enabled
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
                      salaryController1.clear(); // Clear salary fields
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
      ),
    );
  }
}
