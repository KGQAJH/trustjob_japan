import 'package:flutter/material.dart';

class TargetInfoForm extends StatefulWidget {
  const TargetInfoForm({Key? key}) : super(key: key);

  @override
  TargetInfoFormState createState() => TargetInfoFormState();
}

class TargetInfoFormState extends State<TargetInfoForm> {
  String? birthYear;
  String experience = '신입';
  String gender = '남';
  bool militaryService = false;
  bool noMilitaryPreference = false;
  String foreignerStatus = '국내';
  bool noForeignerPreference = false;
  List<String> selectedEmploymentTypes = [];

  final List<String> employmentTypes = ['정규직', '계약직', '인턴', '파트타임'];

  Future<void> _selectBirthYear(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        birthYear = '${picked.year}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 출생연도 선택
          GestureDetector(
            onTap: () => _selectBirthYear(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFC2C2C2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '출생연도',
                    style: TextStyle(
                      color: Color(0xFF9E9E9E),
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    birthYear ?? '출생연도를 선택하세요',
                    style: const TextStyle(
                      color: Color(0xFF9E9E9E),
                      fontSize: 15,
                    ),
                  ),
                  const Icon(Icons.calendar_today, color: Color(0xFF9E9E9E)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 경력 유무
          const Padding(
            padding: EdgeInsets.only(left: 17, top: 10),
            child: Text(
              '경력유무',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildToggleButton(
            options: ['신입', '경력'],
            selectedOption: experience,
            onSelect: (value) {
              setState(() {
                experience = value;
              });
            },
          ),

          const SizedBox(height: 10),

          // 성별
          const Padding(
            padding: EdgeInsets.only(left: 17, top: 10),
            child: Text(
              '성별',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildToggleButton(
            options: ['남', '여'],
            selectedOption: gender,
            onSelect: (value) {
              setState(() {
                gender = value;
              });
            },
          ),

          const SizedBox(height: 10),

          // 군필, 상관없음 선택
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Checkbox(
                value: militaryService,
                onChanged: (bool? value) {
                  setState(() {
                    militaryService = value ?? false;
                    noMilitaryPreference = false;
                  });
                },
                activeColor: const Color(0xFF7851A9),
              ),
              const Text(
                '군필',
                style: TextStyle(color: Colors.black, fontSize: 15),
              ),
              const SizedBox(width: 20),
              Checkbox(
                value: noMilitaryPreference,
                onChanged: (bool? value) {
                  setState(() {
                    noMilitaryPreference = value ?? false;
                    militaryService = false;
                  });
                },
                activeColor: const Color(0xFF7851A9),
              ),
              const Text(
                '상관없음',
                style: TextStyle(color: Colors.black, fontSize: 15),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 외국인 유무
          const Padding(
            padding: EdgeInsets.only(left: 17, top: 10),
            child: Text(
              '외국인 유무',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildToggleButton(
            options: ['국내', '국외'],
            selectedOption: foreignerStatus,
            onSelect: (value) {
              setState(() {
                foreignerStatus = value;
                noForeignerPreference = false;
              });
            },
          ),

          const SizedBox(height: 10),

          // 외국인 유무 하단 상관없음 버튼 (우측)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Checkbox(
                value: noForeignerPreference,
                onChanged: (bool? value) {
                  setState(() {
                    noForeignerPreference = value ?? false;
                    foreignerStatus = '국내';
                  });
                },
                activeColor: const Color(0xFF7851A9),
              ),
              const Text(
                '상관없음',
                style: TextStyle(color: Colors.black, fontSize: 15),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 고용 형태 (중복 선택 가능)
          const Padding(
            padding: EdgeInsets.only(left: 17, top: 10),
            child: Text(
              '고용형태',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.0,
            children: employmentTypes.map((type) {
              final isSelected = selectedEmploymentTypes.contains(type);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      selectedEmploymentTypes.remove(type);
                    } else {
                      selectedEmploymentTypes.add(type);
                    }
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF7851A9) : Colors.white,
                    border: Border.all(
                        color: isSelected
                            ? const Color(0xFF7851A9)
                            : const Color(0xFFD9D9D9)),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    type,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required List<String> options,
    required String selectedOption,
    required Function(String) onSelect,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: options.map((option) {
        final isSelected = selectedOption == option;
        return GestureDetector(
          onTap: () => onSelect(option),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF7851A9) : Colors.white,
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF7851A9)
                    : const Color(0xFFD9D9D9),
              ),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              option,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : Colors.black,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
