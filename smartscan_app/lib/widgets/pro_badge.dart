import 'package:flutter/material.dart';

/// 可复用的 Pro 徽章/皇冠图标
/// 用于 Settings 页面、功能按钮旁等位置
class ProBadge extends StatelessWidget {
  final double size;
  final bool showBackground;

  const ProBadge({super.key, this.size = 20, this.showBackground = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: showBackground
          ? BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
              ),
              borderRadius: BorderRadius.circular(size / 4),
            )
          : null,
      child: Icon(
        Icons.workspace_premium,
        size: size * 0.7,
        color: showBackground ? Colors.white : const Color(0xFFFFD700),
      ),
    );
  }
}
