/// 应用配置常量
class AppConfig {
  // 隐私政策和服务条款
  static const String privacyPolicyUrl =
      'https://fanei.github.io/scan/privacy.html';
  static const String homePageUrl = 'https://fanei.github.io/scan/';

  // 联系方式
  static const String contactEmail = 'faneizn@gmail.com';
  static const String developerName = 'fanei';

  // 应用商店链接 (发布后更新)
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.smartscan.smartscan';
  static const String appStoreUrl =
      'https://apps.apple.com/app/id123456789'; // iOS (暂不需要)

  // 应用包名
  static const String packageName = 'com.smartscan.smartscan';

  // 版权信息
  static const String copyright = '© 2026 fanei. All rights reserved.';

  // GitHub 仓库 (可选)
  static const String githubRepo = 'https://github.com/fanei/scan';

  // Pro / IAP 配置
  static const String productId = 'smartscan_lifetime_pro';
  static const int freeHistoryLimit = 50;

  // 评分弹窗配置
  static const int rateMinDaysBeforeFirstPrompt = 0; // 首次提示前最少使用天数（测试模式）
  static const int rateMinHoursBetweenPrompts = 0; // 两次提示间隔小时数（测试模式）
  static const String rateAppStoreId =
      '123456789'; // iOS App Store ID (需要更新为实际ID)
}
