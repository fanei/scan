import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/iap_service.dart';

/// Pro 用户状态管理
/// 遵循项目现有的 Provider 模式：ChangeNotifier + 私有字段 + 公开 getter + notifyListeners()
class PremiumProvider extends ChangeNotifier {
  final IAPService _iapService = IAPService.instance;

  bool _isPro = false;
  bool _isLoading = true;
  bool _isPurchasing = false;
  String? _error;
  bool _isInitialized = false;
  Completer<bool>? _purchaseCompleter;

  // 公开属性
  bool get isPro => _isPro;
  bool get isLoading => _isLoading;
  bool get isPurchasing => _isPurchasing;
  String? get error => _error;
  bool get isInitialized => _isInitialized;
  bool get isStoreAvailable => _iapService.isAvailable;
  dynamic get productDetails => _iapService.productDetails;

  /// 初始化：加载 IAP 服务 + 读取本地状态
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. 先读本地缓存（快速）
      _isPro = await _iapService.getLocalProStatus();

      // 2. 注册购买回调（必须在 initialize 之前，因为 initialize 内部会调用 restorePurchases）
      _iapService.setOnPurchaseSuccess(() async {
        _isPro = await _iapService.getLocalProStatus();
        _isPurchasing = false;
        notifyListeners();
        debugPrint('[Premium] 购买成功回调触发，isPro: $_isPro');

        // 完成 purchase() 的等待
        if (_purchaseCompleter != null && !_purchaseCompleter!.isCompleted) {
          _purchaseCompleter!.complete(true);
        }
      });

      _iapService.setOnPurchaseError((errorMsg) {
        _error = errorMsg;
        _isPurchasing = false;
        notifyListeners();
        debugPrint('[Premium] 购买失败回调触发: $errorMsg');

        // 完成 purchase() 的等待
        if (_purchaseCompleter != null && !_purchaseCompleter!.isCompleted) {
          _purchaseCompleter!.complete(false);
        }
      });

      // 3. 初始化 IAP 连接（内部会调用 restorePurchases，触发购买流回调）
      await _iapService.initialize();

      // 4. 初始化后重新读取（restorePurchases 可能已更新）
      _isPro = await _iapService.getLocalProStatus();

      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// 发起购买
  /// 等待购买流回调确认后才返回结果
  Future<bool> purchase() async {
    _isPurchasing = true;
    _error = null;
    notifyListeners();

    try {
      _purchaseCompleter = Completer<bool>();

      final initiated = await _iapService.buyPro();
      if (!initiated) {
        _isPurchasing = false;
        _error = _iapService.error;
        notifyListeners();
        _purchaseCompleter = null;
        return false;
      }

      // 等待购买流回调（超时 60 秒）
      final result = await _purchaseCompleter!.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          debugPrint('[Premium] 购买等待超时');
          return false;
        },
      );

      _purchaseCompleter = null;
      return result;
    } catch (e) {
      _error = e.toString();
      _isPurchasing = false;
      notifyListeners();
      _purchaseCompleter = null;
      return false;
    }
  }

  /// 恢复购买
  Future<void> restorePurchase() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _iapService.restorePurchases();
      await Future.delayed(const Duration(seconds: 1));
      _isPro = await _iapService.getLocalProStatus();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 检查特定功能是否可用
  bool canUseFeature(String featureName) {
    if (_isPro) return true;
    debugPrint('[Premium] 功能锁定: $featureName');
    return false;
  }

  /// 刷新 Pro 状态
  Future<void> refreshStatus() async {
    _isPro = await _iapService.getLocalProStatus();
    notifyListeners();
  }

  /// 清除错误
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// 重置（仅测试用）
  Future<void> resetForTesting() async {
    await _iapService.resetProStatus();
    _isPro = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _iapService.dispose();
    super.dispose();
  }
}
