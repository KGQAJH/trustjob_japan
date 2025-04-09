import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PopupWorkStatus extends StatefulWidget {
  final Map<String, String>? initialWorkInfo;
  final void Function(Map<String, String>) onSubmit;

  const PopupWorkStatus({super.key, this.initialWorkInfo, required this.onSubmit});

  @override
  State<PopupWorkStatus> createState() => _PopupWorkStatusState();
}

class _PopupWorkStatusState extends State<PopupWorkStatus>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  final _statusOptions = ['재직', '휴직', '퇴사'];
  final _salaryTypeOptions = ['시급', '일급', '연봉'];
  final _roleOptions = ['일반', '매니저', '관리자'];
  TimeOfDay? _workStartTime;
  TimeOfDay? _workEndTime;

  String? _selectedStatus;
  String? _selectedSalaryType;
  String? _selectedRole;

  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _salaryAmountController = TextEditingController();
  final TextEditingController _bonusController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
    _animationController.forward();

    final data = widget.initialWorkInfo;
    if (data != null) {
      _selectedStatus = data['status'];
      _startDateController.text = data['startDate'] ?? '';
      _endDateController.text = data['endDate'] ?? '';
      _noteController.text = data['note'] ?? '';
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _salaryAmountController.dispose();
    _bonusController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy.MM.dd').format(picked);
    }
  }

  void _submit() {
  if (_selectedStatus == null || _startDateController.text.isEmpty || _workStartTime == null || _workEndTime == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('상태, 시작일, 출근/퇴근 시간은 필수 항목입니다.')),
    );
    return;
  }

    String salaryType = _selectedSalaryType ?? '';
    String salaryAmount = _salaryAmountController.text;

    if (salaryType == '연봉') {
      final annual = int.tryParse(salaryAmount) ?? 0;
      salaryAmount = (annual ~/ 12).toString();
      salaryType = '일급'; // ✅ DB 저장은 '일급'
    }

    widget.onSubmit({
      'status': _selectedStatus!,
      'startDate': _startDateController.text,
      'endDate': _endDateController.text,
      'salaryType': salaryType,
      'salaryAmount': salaryAmount,
      'bonus': _bonusController.text,
      'role': _selectedRole ?? '',
      'note': _noteController.text,
      'workStartTime': _workStartTime!.format(context), // ✅ 시간도 추가
      'workEndTime': _workEndTime!.format(context),
    });

    Navigator.pop(context);
  }

  Future<void> _pickTime(BuildContext context, bool isStart) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.now(),
  );
  if (picked != null) {
    setState(() {
      if (isStart) {
        _workStartTime = picked;
      } else {
        _workEndTime = picked;
      }
    });
  }
}

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: GestureDetector(
          onTap: () {},
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _slideAnimation,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: screenWidth,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.settings, color: Color(0xFF7851A9), size: 24),
                            SizedBox(width: 8),
                            Text(
                              '근무 상태 및 임금 설정',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('근무 형태'),
                        DropdownButtonFormField<String>(
                          value: _selectedStatus,
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Colors.black),
                          items: _statusOptions.map((status) => DropdownMenuItem(
                            value: status,
                            child: Text(status, style: const TextStyle(color: Colors.black)),
                          )).toList(),
                          onChanged: (value) => setState(() => _selectedStatus = value),
                          decoration: const InputDecoration(
                            labelText: '상태 선택',
                            labelStyle: TextStyle(color: Colors.black),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _startDateController,
                                style: const TextStyle(color: Colors.black),
                                readOnly: true,
                                onTap: () => _pickDate(_startDateController),
                                decoration: const InputDecoration(
                                  labelText: '근무 시작일',
                                  labelStyle: TextStyle(color: Colors.black),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _endDateController,
                                style: const TextStyle(color: Colors.black),
                                readOnly: true,
                                onTap: () => _pickDate(_endDateController),
                                decoration: const InputDecoration(
                                  labelText: '종료일 (선택)',
                                  labelStyle: TextStyle(color: Colors.black),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('임금 설정'),
                        Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: DropdownButtonFormField<String>(
                                value: _selectedSalaryType,
                                dropdownColor: Colors.white,
                                style: const TextStyle(color: Colors.black),
                                items: _salaryTypeOptions.map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type, style: const TextStyle(color: Colors.black)),
                                )).toList(),
                                onChanged: (value) => setState(() => _selectedSalaryType = value),
                                decoration: const InputDecoration(
                                  labelText: '형태',
                                  labelStyle: TextStyle(color: Colors.black),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _salaryAmountController,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(color: Colors.black),
                                decoration: const InputDecoration(
                                  labelText: '금액 (원)',
                                  labelStyle: TextStyle(color: Colors.black),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _bonusController,
                          style: const TextStyle(color: Colors.black),
                          decoration: const InputDecoration(
                            labelText: '보너스 (선택)',
                            labelStyle: TextStyle(color: Colors.black),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _pickTime(context, true),
                                child: AbsorbPointer(
                                  child: TextFormField(
                                    decoration: const InputDecoration(
                                      labelText: '출근 시간',
                                      border: OutlineInputBorder(),
                                    ),
                                    controller: TextEditingController(
                                      text: _workStartTime?.format(context) ?? '',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _pickTime(context, false),
                                child: AbsorbPointer(
                                  child: TextFormField(
                                    decoration: const InputDecoration(
                                      labelText: '퇴근 시간',
                                      border: OutlineInputBorder(),
                                    ),
                                    controller: TextEditingController(
                                      text: _workEndTime?.format(context) ?? '',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('권한'),
                        DropdownButtonFormField<String>(
                          value: _selectedRole,
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Colors.black),
                          items: _roleOptions.map((role) => DropdownMenuItem(
                            value: role,
                            child: Text(role, style: const TextStyle(color: Colors.black)),
                          )).toList(),
                          onChanged: (value) => setState(() => _selectedRole = value),
                          decoration: const InputDecoration(
                            labelText: '권한 선택',
                            labelStyle: TextStyle(color: Colors.black),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff7851a9),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              '등록',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
    );
  }
}
