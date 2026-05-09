import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/premium_provider.dart';
import '../screens/premium/premium_screen.dart';
import 'pro_badge.dart';

/// 用于覆盖在 Pro 专属功能区域上的半透明遮罩
/// 点击后跳转到 PremiumScreen
class ProLockOverlay extends StatelessWidget {
  final Widget child;
  final String? message;

  const ProLockOverlay({super.key, required this.child, this.message});

  @override
  Widget build(BuildContext context) {
    return Consumer<PremiumProvider>(
      builder: (context, provider, _) {
        if (provider.isPro) return child;

        return Stack(
          children: [
            Opacity(opacity: 0.4, child: IgnorePointer(child: child)),
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.05),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ProBadge(size: 32),
                      const SizedBox(height: 8),
                      Text(
                        message ?? '升级 Pro 解锁此功能',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PremiumScreen(),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 10,
                          ),
                        ),
                        child: const Text('升级 Pro'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
