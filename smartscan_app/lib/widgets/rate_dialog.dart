import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/rate_app_provider.dart';
import '../services/rate_app_service.dart';

/// Rate App Dialog Widget
/// 评分弹窗组件
class RateDialog extends StatefulWidget {
  const RateDialog({super.key});

  @override
  State<RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<RateDialog> {
  int _selectedStars = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Consumer<RateAppProvider>(
      builder: (context, provider, _) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Column(
            children: [
              // App Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/icon/icon.png',
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback to QR icon if image fails to load
                      return Icon(
                        Icons.qr_code_2_rounded,
                        size: 40,
                        color: theme.colorScheme.primary,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Title
              Text(
                l10n.rateDialogTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Message
              Text(
                l10n.rateDialogMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Star Rating Display (interactive for visual feedback)
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedStars = index + 1;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Icon(
                        index < _selectedStars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: index < _selectedStars
                            ? Colors.amber
                            : theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
                        size: 28,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              // Encouragement text
              Text(
                _getStarText(l10n, _selectedStars),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            // "Never Ask Again" button (subtle, tertiary)
            TextButton(
              onPressed: provider.isLoading
                  ? null
                  : () async {
                      await provider.onNeverAskAgain();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: Text(
                l10n.rateDialogNever,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                  fontSize: 12,
                ),
              ),
            ),
            // "Remind Me Later" button (secondary)
            TextButton(
              onPressed: provider.isLoading
                  ? null
                  : () async {
                      await provider.onRemindLater();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: Text(l10n.rateDialogLater),
            ),
            // "Rate Now" button (primary, highlighted)
            FilledButton(
              onPressed: provider.isLoading
                  ? null
                  : () async {
                      final success = await provider.onRateNow();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        if (!success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.rateDialogOpenFailed),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
              ),
              child: provider.isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onPrimary,
                      ),
                    )
                  : Text(l10n.rateDialogNow),
            ),
          ],
        );
      },
    );
  }

  String _getStarText(AppLocalizations l10n, int stars) {
    switch (stars) {
      case 1:
        return l10n.rateDialogStar1;
      case 2:
        return l10n.rateDialogStar2;
      case 3:
        return l10n.rateDialogStar3;
      case 4:
        return l10n.rateDialogStar4;
      case 5:
        return l10n.rateDialogStar5;
      default:
        return '';
    }
  }
}

/// Show rate dialog if conditions are met
/// 如果条件满足，显示评分弹窗
Future<void> showRateDialogIfNeeded(BuildContext context) async {
  final provider = context.read<RateAppProvider>();

  final shouldShow = await provider.shouldShowDialog();
  if (shouldShow && context.mounted) {
    // Mark as shown
    await RateAppService.instance.markAsShown();

    // Show dialog
    provider.showDialog();
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false, // Prevent dismiss by tapping outside
        builder: (context) => const RateDialog(),
      ).then((_) {
        provider.hideDialog();
      });
    }
  }
}
