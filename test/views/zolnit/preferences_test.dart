import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/zolnit/motion.dart';
import 'package:fl_clash/views/zolnit/preferences.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'harness.dart';

void main() {
  final harness = ZolnitHarness.register();

  testWidgets('About shows the installed version before offering the website', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    globalState.packageInfo = PackageInfo(
      appName: 'ZolNit',
      packageName: 'com.zolmid.zolnit',
      version: '2.0.1',
      buildNumber: '2026120701',
    );
    var websiteOpens = 0;
    await harness.mount(
      tester,
      ZolnitSkin.ios,
      child: ZolnitPreferencesPage(openWebsite: () => websiteOpens++),
    );

    final about = find.text('关于');
    await tester.scrollUntilVisible(about, 220);
    await tester.tap(about);
    await tester.pumpAndSettle();

    expect(find.byType(ZolnitAlert), findsOneWidget);
    expect(find.text('版本 2.0.1'), findsOneWidget);
    expect(websiteOpens, 0);

    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(websiteOpens, 0);

    await tester.tap(about);
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开 ZolNit 网站'));
    await tester.pumpAndSettle();
    expect(websiteOpens, 1);
  });
}
