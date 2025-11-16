import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BackActButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const BackActButton({Key? key, this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: SvgPicture.asset(
        'assets/icon_img/back_btn.svg',
        width: 24,
        height: 24,
        colorFilter: const ColorFilter.mode(
          Color.fromARGB(255, 234, 179, 73),
          BlendMode.srcIn,
        ),
      ),
      onPressed: onPressed ?? () {
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop();
        } else {
          // 뒤로 갈 화면이 없으면 다른 동작 수행 (예: 앱 종료 또는 경고 메시지)
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('종료 확인'),
              content: const Text('뒤로 갈 수 있는 화면이 없습니다. 앱을 종료하시겠습니까?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('아니오'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('예'),
                ),
              ],
            ),
          );
        }
      },
      tooltip: 'Back',
    );
  }
}
