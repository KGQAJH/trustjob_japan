import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PopupWorkStatus extends StatefulWidget {
  final Map<String, String>? initialWorkInfo;
  final void Function(Map<String, dynamic>) onSubmit;

  const PopupWorkStatus(
      {super.key, this.initialWorkInfo, required this.onSubmit});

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

  String? _selectedStatus;
  String? _selectedSalaryType;
  String? _selectedRole;

  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _salaryAmountController = TextEditingController();
  final TextEditingController _bonusController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final TextEditingController _extra1Controller =
      TextEditingController(); // 고정연장근무수당
  final TextEditingController _extra2Controller = TextEditingController(); // 식대
  final TextEditingController _breakTimeController =
      TextEditingController(); // 추가

  String _formatDateOnly(String? input) {
    if (input == null || input.isEmpty) return '';
    try {
      final parsed = DateTime.parse(input);
      return DateFormat('yyyy-MM-dd').format(parsed);
    } catch (_) {
      return input;
    }
  }

  String _formatInitMoney(String? input) {
    final raw = input?.replaceAll(',', '') ?? '0';
    final num = int.tryParse(raw) ?? 0;
    return NumberFormat('#,###').format(num);
  }

  TimeOfDay? _workStartTime;
  TimeOfDay? _workEndTime;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _animationController, curve: Curves.easeOut));
    _animationController.forward();

    final data = widget.initialWorkInfo;
    if (data != null) {
      _selectedStatus = data['status'] ?? '재직';
      _selectedSalaryType = data['salaryType'] ?? '시급';
      _selectedRole = data['role'] ?? '일반';

      _startDateController.text = _formatDateOnly(data['startDate']);
      _endDateController.text = _formatDateOnly(data['endDate']);
      _noteController.text = data['note'] ?? '';
      _salaryAmountController.text = _formatInitMoney(data['salaryAmount']);
      _bonusController.text = _formatInitMoney(data['bonus']);
      _extra1Controller.text = _formatInitMoney(data['extra1']);
      _extra2Controller.text = _formatInitMoney(data['extra2']);
      _breakTimeController.text = data['breakTime'] ?? '0';

      final workStart = data['workStartTime'];
      final workEnd = data['workEndTime'];
      if (workStart != null && workStart.isNotEmpty) {
        final startParts = workStart.split(":");
        _workStartTime = TimeOfDay(
            hour: int.parse(startParts[0]), minute: int.parse(startParts[1]));
      }
      if (workEnd != null && workEnd.isNotEmpty) {
        final endParts = workEnd.split(":");
        _workEndTime = TimeOfDay(
            hour: int.parse(endParts[0]), minute: int.parse(endParts[1]));
      }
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
    _extra1Controller.dispose();
    _extra2Controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.black,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _pickTime(bool isStart) async {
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

  void _submit() async {
    if (_selectedStatus == null ||
        (_selectedStatus == '재직' && _startDateController.text.isEmpty) ||
        (_selectedStatus == '퇴사' && _endDateController.text.isEmpty) ||
        _workStartTime == null ||
        _workEndTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상태, 날짜, 출퇴근 시간은 필수 항목입니다.')),
      );
      return;
    }

    // ① payload 객체 하나에 모아서
    final payload = {
      'status': _selectedStatus ?? '재직',
      'startDate': _startDateController.text,
      'endDate': _endDateController.text,
      'salaryType': _selectedSalaryType,
      'salaryAmount': _salaryAmountController.text,
      'bonus': _bonusController.text,
      'role': _selectedRole,
      'note': _noteController.text,
      'workStartTime': _workStartTime?.format(context) ?? '',
      'workEndTime': _workEndTime?.format(context) ?? '',
      'extra1': _extra1Controller.text,
      'extra2': _extra2Controller.text,
      'breakTime': _breakTimeController.text,
    };

    widget.onSubmit(payload); // ✅ 상위에 전달만 하고
    Navigator.pop(context); // ✅ 팝업만 닫음 (payload는 넘기지 않음)
  }

  void _formatMoney(TextEditingController controller) {
    final raw = controller.text.replaceAll(',', '');
    final num = int.tryParse(raw) ?? 0;
    controller.text = NumberFormat('#,###').format(num);
    controller.selection =
        TextSelection.collapsed(offset: controller.text.length);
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

  // UI 위젯 처리
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
        backgroundColor: Colors.black54,
        body: Stack(children: [
          // 🔹 팝업 외부를 터치했을 때 닫히는 투명 영역
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(color: Colors.transparent),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {}, // 내부 터치 시 닫히지 않도록 막기
              child: SlideTransition(
                position: _slideAnimation,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: screenWidth,
                    height: 800, // 고정 높이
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.settings,
                                    color: Color.fromARGB(255, 0, 0, 0),
                                    size: 24),
                                SizedBox(width: 8),
                                Text(
                                  '직원 정보 설정',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color.fromARGB(255, 0, 0, 0)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            DefaultTextStyle(
                              style: TextStyle(color: Colors.black), // 폰트 색상 변경
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 각 항목들 (상태, 급여, 출퇴근 시간 등)
                                  _buildLabel('근무 상태'),
                                  DropdownButtonFormField<String>(
                                    value: _selectedStatus,
                                    dropdownColor: Colors.white,
                                    style: const TextStyle(color: Colors.black),
                                    items: _statusOptions
                                        .map((e) => DropdownMenuItem(
                                            value: e, child: Text(e)))
                                        .toList(),
                                    onChanged: (val) =>
                                        setState(() => _selectedStatus = val),
                                    decoration: const InputDecoration(
                                        border: OutlineInputBorder()),
                                  ),

                                  const SizedBox(height: 16),

                                  if (_selectedStatus == '재직')
                                    TextField(
                                      controller: _startDateController,
                                      style: const TextStyle(
                                          color: Colors.black), // ✅ 추가
                                      readOnly: true,
                                      onTap: () =>
                                          _pickDate(_startDateController),
                                      decoration: const InputDecoration(
                                          labelText: '시작일',
                                          border: OutlineInputBorder()),
                                    )
                                  else if (_selectedStatus == '퇴사')
                                    TextField(
                                      controller: _endDateController,
                                      style: const TextStyle(
                                          color: Colors.black), // ✅ 추가
                                      readOnly: true,
                                      onTap: () =>
                                          _pickDate(_endDateController),
                                      decoration: const InputDecoration(
                                          labelText: '종료일',
                                          border: OutlineInputBorder()),
                                    ),
                                  const SizedBox(height: 20),
                                  _buildLabel('출퇴근 시간'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          readOnly: true,
                                          style: const TextStyle(
                                              color: Colors.black), // ✅ 추가
                                          controller: TextEditingController(
                                            text: _workStartTime
                                                    ?.format(context) ??
                                                '',
                                          ),
                                          onTap: () => _pickTime(true),
                                          decoration: const InputDecoration(
                                              labelText: '출근',
                                              border: OutlineInputBorder()),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextField(
                                          readOnly: true,
                                          style: const TextStyle(
                                              color: Colors.black), // ✅ 추가
                                          controller: TextEditingController(
                                            text:
                                                _workEndTime?.format(context) ??
                                                    '',
                                          ),
                                          onTap: () => _pickTime(false),
                                          decoration: const InputDecoration(
                                              labelText: '퇴근',
                                              border: OutlineInputBorder()),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  _buildLabel('고정 휴게 시간'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          style: const TextStyle(
                                              color: Colors.black), // ✅ 추가
                                          controller: _breakTimeController,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: '휴게시간 (분)',
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                      )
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
                                          style: const TextStyle(
                                              color: Colors.black), // ✅ 추가
                                          items: _salaryTypeOptions
                                              .map((e) => DropdownMenuItem(
                                                  value: e, child: Text(e)))
                                              .toList(),
                                          onChanged: (val) => setState(
                                              () => _selectedSalaryType = val),
                                          decoration: const InputDecoration(
                                              labelText: '형태',
                                              border: OutlineInputBorder()),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 2,
                                        child: TextField(
                                          controller: _salaryAmountController,
                                          style: const TextStyle(
                                              color: Colors.black), // ✅ 추가
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) => _formatMoney(
                                              _salaryAmountController),
                                          decoration: const InputDecoration(
                                              labelText: '금액 (원)',
                                              border: OutlineInputBorder()),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _bonusController,
                                    style: const TextStyle(
                                        color: Colors.black), // ✅ 추가
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) =>
                                        _formatMoney(_bonusController),
                                    decoration: const InputDecoration(
                                        labelText: '보너스 (선택)',
                                        border: OutlineInputBorder()),
                                  ),
                                  const SizedBox(height: 16),

                                  _buildLabel('수당 항목'),
                                  TextField(
                                    controller: _extra1Controller,
                                    style: const TextStyle(
                                        color: Colors.black), // ✅ 추가
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) =>
                                        _formatMoney(_extra1Controller),
                                    decoration: const InputDecoration(
                                        labelText: '고정연장근무수당',
                                        border: OutlineInputBorder()),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _extra2Controller,
                                    style: const TextStyle(
                                        color: Colors.black), // ✅ 추가
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) =>
                                        _formatMoney(_extra2Controller),
                                    decoration: const InputDecoration(
                                        labelText: '식대',
                                        border: OutlineInputBorder()),
                                  ),
                                  const SizedBox(height: 20),

                                  _buildLabel('권한'),
                                  DropdownButtonFormField<String>(
                                    value: _selectedRole,
                                    style: const TextStyle(
                                        color: Colors.black), // ✅ 추가
                                    items: _roleOptions
                                        .map((e) => DropdownMenuItem(
                                            value: e, child: Text(e)))
                                        .toList(),
                                    onChanged: (val) =>
                                        setState(() => _selectedRole = val),
                                    decoration: const InputDecoration(
                                        labelText: '권한 선택',
                                        border: OutlineInputBorder()),
                                  ),
                                  const SizedBox(height: 30),

                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            Color.fromARGB(255, 0, 0, 0),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                      child: const Text('등록',
                                          style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ]),
                    ),
                  ),
                ),
              ),
            ),
          )
        ]));
  }
}
