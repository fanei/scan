import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

/// IAP 服务 - 管理应用内购买的完整生命周期
/// 单例模式，与项目中 RateAppService / DatabaseService 保持一致
class IAPService {
  // SharedPreferences Keys
  static const String _proStatusKey = 'iap_pro_status';
  static const String _proPurchaseDateKey = 'iap_pro_purchase_date';

  // 单例
  IAPService._();
  static final IAPService _instance = IAPService._();
  static IAPService get instance => _instance;

  // IAP 实例
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  // 商品信息
  ProductDetails? _productDetails;
  bool _isAvailable = false;
  bool _isLoading = false;
  String? _error;

  // 购买回调
  VoidCallback? _onPurchaseSuccess;
  void Function(String error)? _onPurchaseError;

  // 公开属性
  ProductDetails? get productDetails => _productDetails;
  bool get isAvailable => _isAvailable;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// 设置购买成功回调
  void setOnPurchaseSuccess(VoidCallback? callback) {
    _onPurchaseSuccess = callback;
  }

  /// 设置购买失败回调
  void setOnPurchaseError(void Function(String error)? callback) {
    _onPurchaseError = callback;
  }

  /// 初始化：连接 Google Play / App Store，查询商品，监听购买流
  Future<void> initialize() async {
    try {
      _isLoading = true;

      // 1. 检查商店是否可用
      _isAvailable = await _iap.isAvailable();
      if (!_isAvailable) {
        _isLoading = false;
        debugPrint('[IAP] 商店不可用');
        return;
      }

      // 2. 查询商品详情
      final ids = {AppConfig.productId};
      final response = await _iap.queryProductDetails(ids);

      if (response.error != null) {
        _error = response.error!.message;
        debugPrint('[IAP] 查询商品失败: ${response.error}');
      }

      if (response.productDetails.isEmpty) {
        debugPrint('[IAP] 未找到商品: ${AppConfig.productId}');
      } else {
        _productDetails = response.productDetails.first;
      }

      // 3. 监听购买更新流
      _subscription = _iap.purchaseStream.listen(
        _onPurchaseUpdate,
        onDone: () => _subscription?.cancel(),
        onError: (error) {
          debugPrint('[IAP] 购买流错误: $error');
        },
      );

      // 4. 启动时验证已有购买
      await restorePurchases();

      _isLoading = false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      debugPrint('[IAP] 初始化异常: $e');
    }
  }

  /// 购买更新回调
  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final purchase in purchaseDetailsList) {
      _handlePurchase(purchase);
    }
  }

  /// 处理单条购买记录
  Future<void> _handlePurchase(PurchaseDetails purchase) async {
    if (purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored) {
      await _verifyAndSavePurchase(purchase);
    }

    if (purchase.status == PurchaseStatus.error) {
      _error = purchase.error?.message ?? '购买失败';
      debugPrint('[IAP] 购买错误: $_error');
      _onPurchaseError?.call(_error!);
    }

    if (purchase.pendingCompletePurchase) {
      await _iap.completePurchase(purchase);
    }
  }

  /// 本地验证 + 保存购买状态
  Future<void> _verifyAndSavePurchase(PurchaseDetails purchase) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proStatusKey, true);
    await prefs.setInt(
      _proPurchaseDateKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    debugPrint('[IAP] Pro 状态已保存');

    // 通知 PremiumProvider 刷新状态
    _onPurchaseSuccess?.call();
  }

  /// 发起购买
  Future<bool> buyPro() async {
    if (_productDetails == null) {
      _error = '商品信息未加载';
      return false;
    }

    try {
      final purchaseParam = PurchaseParam(productDetails: _productDetails!);

      await _iap.buyNonConsumable(purchaseParam: purchaseParam);
      return true;
    } catch (e) {
      _error = '购买失败: $e';
      debugPrint('[IAP] 购买异常: $e');
      return false;
    }
  }

  /// 恢复购买
  Future<void> restorePurchases() async {
    try {
      await _iap.restorePurchases();
    } catch (e) {
      debugPrint('[IAP] 恢复购买失败: $e');
    }
  }

  /// 读取本地缓存的 Pro 状态
  Future<bool> getLocalProStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_proStatusKey) ?? false;
  }

  /// 重置 Pro 状态（仅测试用）
  Future<void> resetProStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_proStatusKey);
    await prefs.remove(_proPurchaseDateKey);
  }

  /// 释放资源
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
