import 'package:flutter/material.dart';

/// 购买过程中的加载弹窗
/// 防止用户重复点击，展示 Google Play 处理中状态
class PurchaseLoadingDialog extends StatelessWidget {
  const PurchaseLoadingDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('正在处理购买...'),
        ],
      ),
    );
  }

  static void show(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PurchaseLoadingDialog(),
    );
  }

  static void dismiss(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }
}
