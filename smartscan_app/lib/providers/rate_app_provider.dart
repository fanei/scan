import 'package:flutter/foundation.dart';
import '../services/rate_app_service.dart';

/// Rate App Dialog Provider
/// 管理评分弹窗的状态
class RateAppProvider extends ChangeNotifier {
  final RateAppService _service = RateAppService.instance;

  bool _isDialogVisible = false;
  bool _isLoading = false;

  /// Whether the rate dialog is currently visible
  /// 评分弹窗是否当前可见
  bool get isDialogVisible => _isDialogVisible;

  /// Whether an operation is in progress
  /// 操作是否正在进行中
  bool get isLoading => _isLoading;

  /// Initialize the provider
  /// 初始化 Provider
  Future<void> initialize() async {
    await _service.initialize();
  }

  /// Check and show dialog if conditions are met
  /// 检查并在条件满足时显示弹窗
  Future<bool> shouldShowDialog() async {
    return await _service.shouldShowDialog();
  }

  /// Mark dialog as shown (for tracking)
  /// 标记弹窗已显示（用于追踪）
  Future<void> markAsShown() async {
    await _service.markAsShown();
  }

  /// Show the rate dialog
  /// 显示评分弹窗
  void showDialog() {
    if (!_isDialogVisible) {
      _isDialogVisible = true;
      notifyListeners();
    }
  }

  /// Hide the rate dialog
  /// 隐藏评分弹窗
  void hideDialog() {
    if (_isDialogVisible) {
      _isDialogVisible = false;
      notifyListeners();
    }
  }

  /// Handle "Rate Now" action
  /// 处理"立即评分"操作
  Future<bool> onRateNow() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Mark as rated and hide dialog
      await _service.setRated();
      final success = await _service.openStoreListing();

      _isDialogVisible = false;
      _isLoading = false;
      notifyListeners();

      return success;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Handle "Remind Me Later" action
  /// 处理"稍后提醒"操作
  Future<void> onRemindLater() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Mark as shown for today
      await _service.markAsShown();
      _isDialogVisible = false;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Handle "Never Ask Again" action
  /// 处理"不再询问"操作
  Future<void> onNeverAskAgain() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Set never ask flag
      await _service.setNeverAskAgain();
      _isDialogVisible = false;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get days until next prompt (for debugging)
  /// 获取距离下次提示的天数（用于调试）
  Future<int?> getDaysUntilNextPrompt() async {
    return await _service.getDaysUntilNextPrompt();
  }

  /// Get current state (for debugging)
  /// 获取当前状态（用于调试）
  Future<Map<String, dynamic>> getState() async {
    return await _service.getState();
  }

  /// Reset all settings (for testing)
  /// 重置所有设置（仅用于测试）
  Future<void> reset() async {
    await _service.reset();
    _isDialogVisible = false;
    _isLoading = false;
    notifyListeners();
  }
}
