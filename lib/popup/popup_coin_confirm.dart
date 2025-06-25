import 'package:flutter/material.dart';

/// 블라인드 카드 오픈 전 코인 차감 여부를 확인하는 다이얼로그.
///
/// [cost] : 소모될 코인 수 (예: 200)
/// [onConfirm] : 확인 버튼을 눌렀을 때 호출할 콜백 (코인 차감 & 카드 오픈 실행)
class CoinConfirmDialog extends StatelessWidget {
  final int cost;
  final VoidCallback onConfirm;

  const CoinConfirmDialog({
    Key? key,
    required this.cost,
    required this.onConfirm,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('확인'),
      content: Text(
        '블라인드 카드 오픈 시 $cost코인을 소모합니다.\n그래도 하시겠습니까!?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(); // 다이얼로그 닫기
            onConfirm();
          },
          child: const Text('확인'),
        ),
      ],
    );
  }
}
