import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../career.dart';
import '../account_user_info3/account_user_info3.dart';

class CareerPopup extends StatefulWidget {
  final Career? career;

  const CareerPopup({Key? key, this.career}) : super(key: key);

  @override
  CareerPopupState createState() => CareerPopupState();
}

class CareerPopupState extends State<CareerPopup> {
  bool isCurrentlyEmployed = false;
  String? joinDate;
  String? leaveDate;
  final TextEditingController companyNameController = TextEditingController();
  final TextEditingController taskController = TextEditingController();
  final TextEditingController joinDateController = TextEditingController();
  final TextEditingController leaveDateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.career != null) {
      companyNameController.text = widget.career!.companyName;
      joinDateController.text = widget.career!.joinDate;
      leaveDateController.text = widget.career!.leaveDate;
      taskController.text = widget.career!.task;
      isCurrentlyEmployed = widget.career!.leaveDate == '현재';
    }
  }

  Future<void> _selectDate(BuildContext context, bool isJoinDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        final formattedDate = DateFormat('yyyy.MM').format(picked);
        if (isJoinDate) {
          joinDate = formattedDate;
        } else {
          leaveDate = formattedDate;
        }
      });
    }
  }

  void _handleSave() {
    if (companyNameController.text.isNotEmpty &&
        joinDate != null &&
        taskController.text.isNotEmpty) {
      final career = Career(
        companyName: companyNameController.text,
        joinDate: joinDate!,
        leaveDate: isCurrentlyEmployed ? '현재' : (leaveDate ?? ''),
        task: taskController.text,
      );

      Navigator.pop(context, career); // Career 객체를 반환하며 팝업 닫기
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AccountUserInfo3(career: career),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.1),
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '경력사항',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: companyNameController,
                  decoration: const InputDecoration(
                    labelText: '회사명*',
                    hintText: '회사명을 입력해주세요',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '근무기간*',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _selectDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            joinDate ?? '입사연월',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('~'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _selectDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            isCurrentlyEmployed ? '현재' : (leaveDate ?? '퇴사연월'),
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Checkbox(
                      value: isCurrentlyEmployed,
                      onChanged: (bool? value) {
                        setState(() {
                          isCurrentlyEmployed = value ?? false;
                          leaveDate = isCurrentlyEmployed ? '현재' : null;
                        });
                      },
                    ),
                    const Text('재직중'),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: taskController,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: '담당업무*',
                    hintText: '담당하신 업무를 간략하게 적어주세요!',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(widget.career == null ? '등록' : '수정'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
