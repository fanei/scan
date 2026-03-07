import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';

/// Rate App Dialog Service
/// 管理评分弹窗的显示逻辑和存储
class RateAppService {
  // SharedPreferences keys
  static const String _firstLaunchDateKey = 'rate_first_launch_date';
  static const String _lastPromptDateKey = 'rate_last_prompt_date';
  static const String _hasRatedKey = 'rate_has_rated';
  static const String _neverAskAgainKey = 'rate_never_ask_again';

  /// Singleton pattern
  RateAppService._();
  static final RateAppService _instance = RateAppService._();
  static RateAppService get instance => _instance;

  /// Get SharedPreferences instance
  Future<SharedPreferences> _getPrefs() async {
    return await SharedPreferences.getInstance();
  }

  /// Initialize first launch date if not set
  Future<void> initialize() async {
    final prefs = await _getPrefs();
    if (!prefs.containsKey(_firstLaunchDateKey)) {
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await prefs.setInt(_firstLaunchDateKey, now);
    }
  }

  /// Check if dialog should be shown
  /// 返回是否应该显示评分弹窗
  Future<bool> shouldShowDialog() async {
    final prefs = await _getPrefs();

    // Check if user has already rated
    final hasRated = prefs.getBool(_hasRatedKey) ?? false;
    if (hasRated) return false;

    // Check if user selected "never ask again"
    final neverAsk = prefs.getBool(_neverAskAgainKey) ?? false;
    if (neverAsk) return false;

    // Check minimum days before first prompt
    final firstLaunchMs = prefs.getInt(_firstLaunchDateKey);
    if (firstLaunchMs == null) {
      await initialize();
      return false;
    }

    final firstLaunchDate = DateTime.fromMillisecondsSinceEpoch(firstLaunchMs);
    final daysSinceFirstLaunch = DateTime.now()
        .toUtc()
        .difference(firstLaunchDate)
        .inDays;

    if (daysSinceFirstLaunch < AppConfig.rateMinDaysBeforeFirstPrompt) {
      return false;
    }

    // Check minimum hours between prompts
    final lastPromptMs = prefs.getInt(_lastPromptDateKey);
    if (lastPromptMs != null) {
      final lastPromptDate = DateTime.fromMillisecondsSinceEpoch(lastPromptMs);
      final hoursSinceLastPrompt = DateTime.now()
          .toUtc()
          .difference(lastPromptDate)
          .inHours;

      if (hoursSinceLastPrompt < AppConfig.rateMinHoursBetweenPrompts) {
        return false;
      }
    }

    return true;
  }

  /// Mark dialog as shown
  /// 记录弹窗显示时间
  Future<void> markAsShown() async {
    final prefs = await _getPrefs();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await prefs.setInt(_lastPromptDateKey, now);
  }

  /// Mark user as rated (permanent)
  /// 标记用户已评分（永久）
  Future<void> setRated() async {
    final prefs = await _getPrefs();
    await prefs.setBool(_hasRatedKey, true);
  }

  /// Set "never ask again" flag (permanent)
  /// 设置"不再询问"标志（永久）
  Future<void> setNeverAskAgain() async {
    final prefs = await _getPrefs();
    await prefs.setBool(_neverAskAgainKey, true);
  }

  /// Open app store for rating
  /// 打开应用商店进行评分
  Future<bool> openStoreListing() async {
    try {
      final Uri uri;
      if (Platform.isAndroid) {
        uri = Uri.parse(AppConfig.playStoreUrl);
      } else if (Platform.isIOS) {
        uri = Uri.parse(AppConfig.appStoreUrl);
      } else {
        return false;
      }

      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get days until next prompt (for debugging)
  /// 获取距离下次提示的天数（用于调试）
  Future<int?> getDaysUntilNextPrompt() async {
    final prefs = await _getPrefs();
    final lastPromptMs = prefs.getInt(_lastPromptDateKey);

    if (lastPromptMs == null) {
      final firstLaunchMs = prefs.getInt(_firstLaunchDateKey);
      if (firstLaunchMs == null) return null;

      final firstLaunchDate = DateTime.fromMillisecondsSinceEpoch(
        firstLaunchMs,
      );
      final daysSinceFirstLaunch = DateTime.now()
          .toUtc()
          .difference(firstLaunchDate)
          .inDays;
      final daysRemaining =
          AppConfig.rateMinDaysBeforeFirstPrompt - daysSinceFirstLaunch;
      return daysRemaining > 0 ? daysRemaining : 0;
    }

    final lastPromptDate = DateTime.fromMillisecondsSinceEpoch(lastPromptMs);
    final hoursSinceLastPrompt = DateTime.now()
        .toUtc()
        .difference(lastPromptDate)
        .inHours;
    final hoursRemaining =
        AppConfig.rateMinHoursBetweenPrompts - hoursSinceLastPrompt;
    final daysRemaining = (hoursRemaining / 24).ceil();

    return daysRemaining > 0 ? daysRemaining : 0;
  }

  /// Reset all rate dialog settings (for testing)
  /// 重置所有评分弹窗设置（仅用于测试）
  Future<void> reset() async {
    final prefs = await _getPrefs();
    await prefs.remove(_firstLaunchDateKey);
    await prefs.remove(_lastPromptDateKey);
    await prefs.remove(_hasRatedKey);
    await prefs.remove(_neverAskAgainKey);
  }

  /// Get current state (for debugging)
  /// 获取当前状态（用于调试）
  Future<Map<String, dynamic>> getState() async {
    final prefs = await _getPrefs();
    return {
      'firstLaunchDate': prefs.getInt(_firstLaunchDateKey),
      'lastPromptDate': prefs.getInt(_lastPromptDateKey),
      'hasRated': prefs.getBool(_hasRatedKey) ?? false,
      'neverAskAgain': prefs.getBool(_neverAskAgainKey) ?? false,
    };
  }
}
