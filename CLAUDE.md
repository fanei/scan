# CLAUDE.md

本文件为 Claude Code (claude.ai/code) 在此代码仓库中工作时提供指导。

## 项目概述

**SmartScan** 是一个基于 Flutter 构建的跨平台 QR 码扫描和生成应用，支持 Android 和 iOS。应用具有实时相机扫描、多种格式 QR 码生成、批量扫描和本地历史记录管理功能。

- **主应用目录**: `smartscan_app/` (所有开发工作在此目录进行)
- **技术栈**: Flutter 3.x + Dart 3.x
- **状态管理**: Provider 模式
- **国际化**: 英语 (en) 和中文 (zh)

## 常用命令

### 开发
```bash
cd smartscan_app                    # 始终在 smartscan_app 目录下工作

flutter pub get                     # 安装依赖
flutter run                         # 在调试模式下运行应用
flutter run -d <device_id>          # 在指定设备上运行
flutter devices                     # 列出可用设备

# 代码质量
dart format .                       # 格式化代码
dart analyze                        # 静态分析
flutter test                        # 运行所有测试
```

### 发布构建
```bash
# Android
flutter build apk --release         # 构建 APK
flutter build appbundle --release   # 构建 Play Store 的 AAB

# iOS
flutter build ios --release         # 构建 iOS 版本
```

### 测试
```bash
flutter test                        # 运行所有测试
flutter test test/models/          # 仅运行模型测试
flutter test test/services/        # 仅运行服务测试
flutter test --coverage            # 运行测试并生成覆盖率报告
```

## 架构

### 分层架构
```
UI 层 (screens/)
    ↓
业务层 (providers/)
    ↓
服务层 (services/)
    ↓
数据层 (services/database_service.dart)
```

### 目录结构
```
lib/
├── main.dart                      # 应用入口
├── app.dart                       # 应用配置和提供者
├── models/                        # 数据模型
│   ├── qr_type.dart              # QR 码类型枚举（url、text、wifi 等）
│   ├── scan_result.dart          # 扫描结果模型
│   ├── history_item.dart         # 历史记录项模型
│   └── batch_scan_session.dart   # 批量扫描会话模型
├── providers/                     # 状态管理（Provider 模式）
│   ├── scan_provider.dart        # 扫描状态
│   ├── generate_provider.dart    # QR 生成状态
│   ├── history_provider.dart     # 历史记录管理状态
│   ├── batch_scan_provider.dart  # 批量扫描状态
│   ├── locale_provider.dart      # 语言/地区状态
│   └── rate_app_provider.dart    # 评分弹窗状态
├── screens/                       # UI 页面
│   ├── scan/                     # 扫描页面
│   ├── generate/                 # QR 生成页面
│   ├── history/                  # 历史记录页面
│   ├── batch_scan/               # 批量扫描页面
│   └── settings/                 # 设置页面
├── services/                      # 业务逻辑服务
│   ├── scanner_service.dart      # 相机扫描逻辑
│   ├── batch_scanner_service.dart # 批量扫描逻辑
│   ├── qr_generator_service.dart # QR 生成逻辑
│   ├── rate_app_service.dart     # 评分弹窗逻辑
│   └── database_service.dart     # SQLite 数据库操作
├── widgets/                       # 可复用组件
│   ├── rate_dialog.dart          # 评分弹窗组件
│   └── widgets.dart              # 组件导出
├── utils/                         # 工具类
│   ├── constants.dart            # 应用常量
│   ├── validators.dart           # 输入验证
│   └── formatters.dart           # 数据格式化
├── config/                        # 配置
│   ├── app_theme.dart            # 主题配置
│   └── app_config.dart           # 应用配置
└── l10n/                          # 国际化
    ├── app_localizations.dart    # 生成的本地化代码
    ├── app_en.arb                # 英文翻译
    └── app_zh.arb                # 中文翻译
```

## 核心依赖

- **mobile_scanner**: 基于相机的 QR/条码扫描（Android 使用 ML Kit，iOS 使用 Vision Framework）
- **qr_flutter**: QR 码生成
- **sqflite**: 用于本地历史记录存储的 SQLite 数据库
- **provider**: 状态管理
- **permission_handler**: 运行时权限（相机、存储）
- **share_plus**: 分享功能
- **gal**: 保存图片到相册
- **url_launcher**: 在浏览器中打开 URL
- **flutter_localizations**: 国际化支持

## 开发流程

### 添加新功能

1. **Model**: 在 `lib/models/` 中创建/更新模型
2. **Service**: 在 `lib/services/` 中添加业务逻辑
3. **Provider**: 在 `lib/providers/` 中创建提供者用于状态管理
4. **UI**: 在 `lib/screens/` 中构建页面
5. **Localization**: 在 `lib/l10n/app_*.arb` 文件中添加翻译
6. **Test**: 在 `test/` 目录中编写测试

### 测试策略

测试按层级组织：
- `test/models/` - 模型测试（数据验证、序列化）
- `test/services/` - 服务测试（业务逻辑）
- `test/utils/` - 工具测试（格式化器、验证器）

测试覆盖率目标：
- 核心服务: >80%
- 模型: >70%
- 工具: >70%

### 国际化工作流程

1. 在 `lib/l10n/app_en.arb` 和 `lib/l10n/app_zh.arb` 中添加键
2. 运行 `flutter gen-l10n` 重新生成 `lib/l10n/app_localizations*.dart`
3. 在组件中使用 `AppLocalizations.of(context)!.keyName`

## 重要模式

### Provider 模式
所有提供者都扩展 `ChangeNotifier` 并遵循此模式：
```dart
class ExampleProvider with ChangeNotifier {
  // 私有状态
  Type _state = initialValue;

  // 公共 getter
  Type get state => _state;

  // 更新状态并通知监听器的业务逻辑方法
  Future<void> doSomething() async {
    _state = newValue;
    notifyListeners();
  }
}
```

### 服务层
服务是无状态的，处理业务逻辑：
```dart
class ExampleService {
  Future<Result> performAction() async {
    // 业务逻辑在这里
  }
}
```

### 数据库架构
`scan_history` 表存储扫描记录，包含：
- `id`: 主键
- `type`: QR 类型（url、text、wifi 等）
- `content`: 原始扫描内容
- `formatted_content`: 用于显示的 JSON 格式化内容
- `scan_time`: Unix 时间戳
- `preview_image_path`: QR 预览图的可选路径

### 评分弹窗功能
应用包含一个智能评分弹窗功能（RateAppService + RateAppProvider），在用户退出应用时提示评分：

**显示规则：**
- 首次启动后最少 3 天才显示
- 每天最多显示一次
- 用户点击"立即评分"后永久不再显示
- 用户点击"不再询问"后永久不再显示
- 用户点击"稍后提醒"后 24 小时内不再显示

**配置（在 `lib/config/app_config.dart` 中）：**
- `rateMinDaysBeforeFirstPrompt`: 首次提示前最少使用天数（默认 3 天）
- `rateMinHoursBetweenPrompts`: 两次提示间隔小时数（默认 24 小时）
- `rateAppStoreId`: iOS App Store ID

**测试辅助：**
- `RateAppService.reset()`: 重置所有评分设置（仅用于测试）
- `RateAppService.getState()`: 获取当前状态（用于调试）

## 代码风格

遵循 `.cursorrules` 中的约定：
- **文件命名**: `snake_case.dart`（例如：`scan_screen.dart`）
- **类命名**: `PascalCase`（例如：`ScanScreen`）
- **变量/函数命名**: `camelCase`（例如：`scanResult`）
- **常量**: `UPPER_SNAKE_CASE`（例如：`MAX_HISTORY_COUNT`）
- **导入顺序**: Dart SDK → Flutter → 第三方 → 项目导入

提交代码前运行 `dart format .`。

## 特殊注意事项

### 相机权限
- Android: 在 `android/app/src/main/AndroidManifest.xml` 中配置
- iOS: 在 `ios/Runner/Info.plist` 中配置
- 使用 `permission_handler` 包进行运行时请求

### 数据库迁移
修改 `scan_history` 表时：
1. 在 `database_service.dart` 中增加数据库版本号
2. 在 `_onUpgrade()` 方法中实现迁移逻辑
3. 在全新安装和升级场景中测试迁移

### 平台特定代码
- 原生 Android 代码: `smartscan_app/android/app/src/main/kotlin/`
- 原生 iOS 代码: `smartscan_app/ios/Runner/`

### 构建配置
- Android 最低 SDK: 21，目标 SDK: 34
- iOS 部署目标: iOS 11.0+
- 应用签名在相应的平台构建文件中配置

## 调试

### 常见问题
- **相机权限被拒绝**: 检查平台清单和运行时处理
- **数据库锁定**: 确保正确关闭数据库和单例模式
- **国际化未更新**: 运行 `flutter clean && flutter pub get && flutter gen-l10n`
- **扫描器无法检测**: 验证相机权限和 ML Kit/Vision Framework 设置

### 日志记录
应用使用标准 Flutter 调试。使用 `debugPrint()` 进行日志记录，避免在发布版本中控制台溢出。

## Git 工作流程

遵循 `.cursorrules` 中的常规提交格式：
```
feat(scope): 描述
fix(scope): 描述
docs: 描述
test: 描述
refactor(scope): 描述
```

示例：
- `feat(scan): 添加批量扫描功能`
- `fix(history): 修复空历史记录崩溃问题`
- `docs: 更新 CLAUDE.md 添加构建说明`
