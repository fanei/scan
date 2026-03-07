import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartscan/providers/rate_app_provider.dart';
import 'package:smartscan/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RateAppProvider provider;

  setUp(() async {
    // Reset SharedPreferences before each test
    SharedPreferences.setMockInitialValues({});
    provider = RateAppProvider();
    await provider.reset();
  });

  tearDown(() async {
    await provider.reset();
  });

  group('RateAppProvider - 基本功能', () {
    test('创建 provider 时状态正确', () {
      expect(provider.isDialogVisible, false);
      expect(provider.isLoading, false);
    });

    test('showDialog 设置 isDialogVisible 为 true', () {
      provider.showDialog();

      expect(provider.isDialogVisible, true);
    });

    test('hideDialog 设置 isDialogVisible 为 false', () {
      provider.showDialog();
      expect(provider.isDialogVisible, true);

      provider.hideDialog();
      expect(provider.isDialogVisible, false);
    });

    test('重复调用 showDialog 不改变状态', () {
      provider.showDialog();
      provider.showDialog();

      expect(provider.isDialogVisible, true);
    });
  });

  group('RateAppProvider - shouldShowDialog', () {
    test('正确调用 service 的 shouldShowDialog', () async {
      await provider.initialize();
      final result = await provider.shouldShowDialog();

      // After initialization, should return false (new install)
      expect(result, false);
    });

    test('满足条件时返回 true', () async {
      // Set first launch to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await provider.initialize();
      final result = await provider.shouldShowDialog();

      expect(result, true);
    });
  });

  group('RateAppProvider - onRateNow', () {
    test('onRateNow 调用 setRated', () async {
      await provider.initialize();

      final result = await provider.onRateNow();

      // Dialog should be hidden
      expect(provider.isDialogVisible, false);
      // Loading should be false
      expect(provider.isLoading, false);

      // Check state
      final state = await provider.getState();
      expect(state['hasRated'], true);
    });

    test('onRateNow 后隐藏弹窗', () async {
      await provider.initialize();
      provider.showDialog();

      await provider.onRateNow();

      expect(provider.isDialogVisible, false);
    });

    test('onRateNow 后 shouldShowDialog 返回 false', () async {
      await provider.initialize();

      await provider.onRateNow();

      final shouldShow = await provider.shouldShowDialog();
      expect(shouldShow, false);
    });
  });

  group('RateAppProvider - onRemindLater', () {
    test('onRemindLater 调用 markAsShown', () async {
      await provider.initialize();

      await provider.onRemindLater();

      // Check that last prompt date was set
      final state = await provider.getState();
      expect(state['lastPromptDate'], isNotNull);
    });

    test('onRemindLater 后隐藏弹窗', () async {
      await provider.initialize();
      provider.showDialog();

      await provider.onRemindLater();

      expect(provider.isDialogVisible, false);
    });

    test('onRemindLater 不设置 rated 或 neverAsk 标志', () async {
      await provider.initialize();

      await provider.onRemindLater();

      final state = await provider.getState();
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], false);
    });

    test('onRemindLater 后需要等待 24 小时', () async {
      // Set first launch to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await provider.initialize();
      await provider.onRemindLater();

      final shouldShow = await provider.shouldShowDialog();
      expect(shouldShow, false);
    });
  });

  group('RateAppProvider - onNeverAskAgain', () {
    test('onNeverAskAgain 设置 neverAskAgain 标志', () async {
      await provider.initialize();

      await provider.onNeverAskAgain();

      final state = await provider.getState();
      expect(state['neverAskAgain'], true);
    });

    test('onNeverAskAgain 后隐藏弹窗', () async {
      await provider.initialize();
      provider.showDialog();

      await provider.onNeverAskAgain();

      expect(provider.isDialogVisible, false);
    });

    test('onNeverAskAgain 不设置 rated 标志', () async {
      await provider.initialize();

      await provider.onNeverAskAgain();

      final state = await provider.getState();
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], true);
    });

    test('onNeverAskAgain 后永远不显示', () async {
      // Set first launch to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await provider.initialize();
      await provider.onNeverAskAgain();

      final shouldShow = await provider.shouldShowDialog();
      expect(shouldShow, false);
    });
  });

  group('RateAppProvider - markAsShown', () {
    test('markAsShown 记录显示时间', () async {
      await provider.initialize();
      await provider.markAsShown();

      final state = await provider.getState();
      expect(state['lastPromptDate'], isNotNull);
    });
  });

  group('RateAppProvider - getDaysUntilNextPrompt', () {
    test('返回距离下次提示的天数', () async {
      await provider.initialize();

      final days = await provider.getDaysUntilNextPrompt();

      // New install should return days > 0
      expect(days, isNotNull);
      expect(days!, greaterThanOrEqualTo(0));
    });

    test('首次启动 4 天后应该返回 0', () async {
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await provider.initialize();

      final days = await provider.getDaysUntilNextPrompt();
      expect(days, 0);
    });
  });

  group('RateAppProvider - getState', () {
    test('返回完整的状态信息', () async {
      await provider.initialize();

      final state = await provider.getState();

      expect(state, containsPair('firstLaunchDate', anything));
      expect(state, containsPair('lastPromptDate', anything));
      expect(state, containsPair('hasRated', anything));
      expect(state, containsPair('neverAskAgain', anything));
    });

    test('初始化后的状态正确', () async {
      await provider.initialize();

      final state = await provider.getState();

      expect(state['firstLaunchDate'], isNotNull);
      expect(state['lastPromptDate'], isNull);
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], false);
    });
  });

  group('RateAppProvider - reset', () {
    test('reset 清除所有状态', () async {
      await provider.initialize();
      await provider.markAsShown();
      provider.showDialog();

      await provider.reset();

      expect(provider.isDialogVisible, false);
      expect(provider.isLoading, false);

      final state = await provider.getState();
      expect(state['firstLaunchDate'], isNull);
      expect(state['lastPromptDate'], isNull);
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], false);
    });
  });

  group('RateAppProvider - 集成测试', () {
    test('完整流程: 初始化 -> 检查 -> 显示 -> 评分', () async {
      // Initialize
      await provider.initialize();
      expect(provider.isDialogVisible, false);

      // Should show after minimum days
      // (This will be false for new install, but the logic works)
      final shouldShow = await provider.shouldShowDialog();

      // Set first launch to 4 days ago
      await provider.reset();
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await provider.initialize();
      final shouldShowAgain = await provider.shouldShowDialog();
      expect(shouldShowAgain, true);

      // Show dialog
      provider.showDialog();
      expect(provider.isDialogVisible, true);

      // Rate now
      await provider.onRateNow();
      expect(provider.isDialogVisible, false);

      // Should not show again
      final shouldShowAfterRate = await provider.shouldShowDialog();
      expect(shouldShowAfterRate, false);
    });

    test('完整流程: 稍后提醒', () async {
      // Set first launch to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      // Initialize
      await provider.initialize();
      final shouldShow1 = await provider.shouldShowDialog();
      expect(shouldShow1, true);

      // Remind later
      await provider.onRemindLater();
      final shouldShow2 = await provider.shouldShowDialog();
      expect(shouldShow2, false);
    });

    test('完整流程: 不再询问', () async {
      // Set first launch to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      // Initialize
      await provider.initialize();
      final shouldShow1 = await provider.shouldShowDialog();
      expect(shouldShow1, true);

      // Never ask again
      await provider.onNeverAskAgain();
      final shouldShow2 = await provider.shouldShowDialog();
      expect(shouldShow2, false);
    });
  });
}
