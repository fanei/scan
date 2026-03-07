import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartscan/services/rate_app_service.dart';
import 'package:smartscan/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RateAppService service;

  setUp(() async {
    // Reset SharedPreferences before each test
    SharedPreferences.setMockInitialValues({});
    service = RateAppService.instance;
    await service.reset();
  });

  tearDown(() async {
    await service.reset();
  });

  group('RateAppService - 基本功能', () {
    test('服务实例是单例', () {
      final service1 = RateAppService.instance;
      final service2 = RateAppService.instance;

      expect(service1, same(service2));
    });

    test('初始化设置首次启动日期', () async {
      await service.initialize();

      final state = await service.getState();
      expect(state['firstLaunchDate'], isNotNull);
    });

    test('重复初始化不改变首次启动日期', () async {
      await service.initialize();
      final state1 = await service.getState();
      final firstLaunch1 = state1['firstLaunchDate'];

      // Wait a bit
      await Future.delayed(const Duration(milliseconds: 10));

      await service.initialize();
      final state2 = await service.getState();
      final firstLaunch2 = state2['firstLaunchDate'];

      expect(firstLaunch1, equals(firstLaunch2));
    });
  });

  group('RateAppService - shouldShowDialog', () {
    test('新安装应用不应该显示弹窗（未达到最小天数）', () async {
      await service.initialize();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });

    test('已评分用户不应该看到弹窗', () async {
      await service.initialize();
      await service.setRated();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });

    test('选择"不再询问"的用户不应该看到弹窗', () async {
      await service.initialize();
      await service.setNeverAskAgain();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });

    test('同一天内再次询问应该返回 false', () async {
      // Set first launch date to 4 days ago
      await service.initialize();
      final state = await service.getState();
      final firstLaunchMs = state['firstLaunchDate'] as int;
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;

      // Manually set first launch date to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      // Mark as shown today
      await service.markAsShown();

      // Try to show again - should be false
      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });

    test('达到最小天数且未在当天显示过应该返回 true', () async {
      // Set first launch date to 4 days ago
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      // Initialize won't overwrite the existing first launch date
      await service.initialize();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, true);
    });
  });

  group('RateAppService - markAsShown', () {
    test('成功记录弹窗显示时间', () async {
      await service.initialize();
      await service.markAsShown();

      final state = await service.getState();
      expect(state['lastPromptDate'], isNotNull);
    });

    test('多次调用会更新时间', () async {
      await service.initialize();
      await service.markAsShown();

      final state1 = await service.getState();
      final firstTime = state1['lastPromptDate'] as int;

      // Wait a bit
      await Future.delayed(const Duration(milliseconds: 10));

      await service.markAsShown();

      final state2 = await service.getState();
      final secondTime = state2['lastPromptDate'] as int;

      expect(secondTime, greaterThan(firstTime));
    });
  });

  group('RateAppService - setRated', () {
    test('成功设置已评分标志', () async {
      await service.initialize();
      await service.setRated();

      final state = await service.getState();
      expect(state['hasRated'], true);
    });

    test('设置已评分后 shouldShowDialog 返回 false', () async {
      await service.initialize();
      await service.setRated();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });
  });

  group('RateAppService - setNeverAskAgain', () {
    test('成功设置不再询问标志', () async {
      await service.initialize();
      await service.setNeverAskAgain();

      final state = await service.getState();
      expect(state['neverAskAgain'], true);
    });

    test('设置不再询问后 shouldShowDialog 返回 false', () async {
      await service.initialize();
      await service.setNeverAskAgain();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });
  });

  group('RateAppService - openStoreListing', () {
    test('返回 false 在测试环境', () async {
      // In test environment, url_launcher won't work
      final result = await service.openStoreListing();
      expect(result, false);
    });
  });

  group('RateAppService - getDaysUntilNextPrompt', () {
    test('新安装应用返回需要等待的天数', () async {
      await service.initialize();

      final days = await service.getDaysUntilNextPrompt();
      expect(days, greaterThan(0));
      expect(days, lessThanOrEqualTo(AppConfig.rateMinDaysBeforeFirstPrompt));
    });

    test('首次启动 4 天后应该返回 0', () async {
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await service.initialize();

      final days = await service.getDaysUntilNextPrompt();
      expect(days, 0);
    });

    test('刚显示过弹窗应该返回 1 天', () async {
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      await service.initialize();
      await service.markAsShown();

      final days = await service.getDaysUntilNextPrompt();
      expect(days, 1);
    });
  });

  group('RateAppService - reset', () {
    test('重置清除所有设置', () async {
      await service.initialize();
      await service.markAsShown();
      await service.setRated();

      await service.reset();

      final state = await service.getState();
      expect(state['firstLaunchDate'], isNull);
      expect(state['lastPromptDate'], isNull);
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], false);
    });
  });

  group('RateAppService - getState', () {
    test('初始化后的状态正确', () async {
      await service.initialize();

      final state = await service.getState();

      expect(state['firstLaunchDate'], isNotNull);
      expect(state['lastPromptDate'], isNull);
      expect(state['hasRated'], false);
      expect(state['neverAskAgain'], false);
    });

    test('完整的状态包含所有字段', () async {
      await service.initialize();

      final state = await service.getState();

      expect(state, containsPair('firstLaunchDate', anything));
      expect(state, containsPair('lastPromptDate', anything));
      expect(state, containsPair('hasRated', anything));
      expect(state, containsPair('neverAskAgain', anything));
    });
  });

  group('RateAppService - 边界情况', () {
    test('未初始化时调用 shouldShowDialog 会自动初始化', () async {
      final prefs = await SharedPreferences.getInstance();
      final fourDaysAgo = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 4))
          .millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', fourDaysAgo);

      // Don't call initialize() directly
      final shouldShow = await service.shouldShowDialog();

      expect(shouldShow, true);
    });

    test('先设置 rated 再设置 neverAsk', () async {
      await service.initialize();
      await service.setRated();
      await service.setNeverAskAgain();

      final state = await service.getState();
      expect(state['hasRated'], true);
      expect(state['neverAskAgain'], true);

      // Both flags prevent showing dialog
      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, false);
    });

    test('极端时间戳处理', () async {
      final prefs = await SharedPreferences.getInstance();
      // Set a very old timestamp
      final ancientTime = DateTime(1970, 1, 1).toUtc().millisecondsSinceEpoch;
      await prefs.setInt('rate_first_launch_date', ancientTime);

      await service.initialize();

      final shouldShow = await service.shouldShowDialog();
      expect(shouldShow, true);
    });
  });
}
