import 'package:flutter/material.dart';
import 'popup/popup_address.dart';

class AccountUserInfo extends StatefulWidget {
  const AccountUserInfo({super.key});

  @override
  State<AccountUserInfo> createState() => _AccountUserInfoState();
}

class _AccountUserInfoState extends State<AccountUserInfo> {
  final nameController = TextEditingController();
  final passwordController = TextEditingController();
  final addressController = TextEditingController();
  final detailAddressController = TextEditingController();

  final nameFocusNode = FocusNode();
  final passwordFocusNode = FocusNode();
  final detailAddressFocusNode = FocusNode();
  final ValueNotifier<String> focusLabel = ValueNotifier('이름을 알려주세요.');

  @override
  void initState() {
    super.initState();
    nameFocusNode.addListener(() => setState(() {}));
    passwordFocusNode.addListener(() => setState(() {}));
    detailAddressFocusNode.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    passwordController.dispose();
    addressController.dispose();
    detailAddressController.dispose();
    nameFocusNode.dispose();
    passwordFocusNode.dispose();
    detailAddressFocusNode.dispose();
    focusLabel.dispose();
    super.dispose();
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required FocusNode focusNode,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    VoidCallback? onTap,
  }) {
    final hasValue = controller.text.isNotEmpty;
    final isFocused = focusNode.hasFocus;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: TextStyle(
        fontSize: 18,
        color: hasValue ? Colors.black : const Color.fromARGB(255, 154, 154, 154),
        fontWeight: FontWeight.bold,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontSize: 16,
          color: isFocused ? const Color(0xFF7851A9) : const Color.fromARGB(255, 154, 154, 154),
        ),
        border: const UnderlineInputBorder(),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF7851A9)),
        ),
      ),
      onTap: onTap,
      onChanged: (_) => setState(() {}),
    );
  }

  Future<void> _openAddressPopup() async {
    final selected = await showPopupAddressSearch(context: context);
    if (selected != null) {
      setState(() => addressController.text = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Column(
            children: [
              const FixedBar(),
              Padding(
                padding: const EdgeInsets.only(top: 30),
                child: ValueListenableBuilder(
                  valueListenable: focusLabel,
                  builder: (context, value, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    _buildTextField(
                      controller: nameController,
                      label: '이름',
                      focusNode: nameFocusNode,
                      onTap: () => focusLabel.value = '이름을 입력해주세요.',
                    ),
                    const SizedBox(height: 24),
                    _buildTextField(
                      controller: passwordController,
                      label: '비밀번호',
                      focusNode: passwordFocusNode,
                      obscure: true,
                      onTap: () => focusLabel.value = '비밀번호를 입력해주세요.',
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: _openAddressPopup,
                      child: AbsorbPointer(
                        child: _buildTextField(
                          controller: addressController,
                          label: '주소',
                          focusNode: FocusNode(),
                          onTap: () => focusLabel.value = '주소를 선택해주세요.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildTextField(
                      controller: detailAddressController,
                      label: '상세 주소',
                      focusNode: detailAddressFocusNode,
                      onTap: () => focusLabel.value = '상세 주소를 입력해주세요.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FixedBar extends StatelessWidget {
  const FixedBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 30, color: Colors.white);
  }
}
