import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/premium_provider.dart';
import '../../widgets/pro_badge.dart';
import '../../widgets/purchase_loading_dialog.dart';

/// 升级到 Pro 页面
class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PremiumProvider>(
      builder: (context, provider, _) {
        if (provider.isPro) return _buildProActiveView(context);
        return _buildUpgradeView(context, provider);
      },
    );
  }

  /// 已购买状态视图
  Widget _buildProActiveView(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumScreen)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            Text(
              l10n.premiumAlreadyPurchased,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.premiumAllUnlocked,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  /// 升级页面视图
  Widget _buildUpgradeView(BuildContext context, PremiumProvider provider) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumScreen)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(context),
            _buildFeatureList(context),
            _buildPurchaseCard(context, provider),
            _buildRestoreButton(context, provider),
            _buildSecurityNote(context),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// 头部区域：皇冠 + 标题
  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF8E1), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          const ProBadge(size: 64),
          const SizedBox(height: 20),
          Text(
            l10n.premiumTitle,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.premiumSubtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  /// 功能列表
  Widget _buildFeatureList(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final features = [
      (Icons.qr_code_scanner, l10n.premiumFeature1),
      (Icons.qr_code, l10n.premiumFeature2),
      (Icons.history, l10n.premiumFeature3),
      (Icons.palette, l10n.premiumFeature4),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: features
            .map(
              (feature) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        feature.$1,
                        color: const Color(0xFF4CAF50),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        feature.$2,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  /// 购买卡片
  Widget _buildPurchaseCard(BuildContext context, PremiumProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    final price = provider.productDetails?.price ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            l10n.premiumPrice,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          if (price.isNotEmpty)
            Text(
              price,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFFFFA000),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            l10n.premiumPriceSuffix,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: provider.isPurchasing
                    ? null
                    : () => _handlePurchase(context, provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: provider.isPurchasing
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.black54,
                        ),
                      )
                    : Text(
                        l10n.premiumPurchaseButton,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 恢复购买按钮
  Widget _buildRestoreButton(BuildContext context, PremiumProvider provider) {
    final l10n = AppLocalizations.of(context)!;

    return TextButton(
      onPressed: provider.isLoading
          ? null
          : () => _handleRestore(context, provider),
      child: Text(l10n.premiumRestoreButton),
    );
  }

  /// 安全支付提示
  Widget _buildSecurityNote(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock, size: 14, color: Colors.grey),
          const SizedBox(width: 6),
          Text(
            l10n.premiumSecurePayment,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  /// 处理购买
  Future<void> _handlePurchase(
    BuildContext context,
    PremiumProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    PurchaseLoadingDialog.show(context);

    final success = await provider.purchase();

    if (context.mounted) {
      PurchaseLoadingDialog.dismiss(context);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.premiumPurchaseSuccess),
            backgroundColor: Colors.green,
          ),
        );
      } else if (provider.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.error!), backgroundColor: Colors.red),
        );
        provider.clearError();
      }
    }
  }

  /// 处理恢复购买
  Future<void> _handleRestore(
    BuildContext context,
    PremiumProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    await provider.restorePurchase();

    if (context.mounted) {
      if (provider.isPro) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.premiumRestoreSuccess),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.premiumRestoreFailed)));
      }
    }
  }
}
