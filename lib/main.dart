import 'dart:async';
import 'dart:io';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/pages/error.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rust_api/rust_api.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'application.dart';
import 'bootstrap.dart';
import 'common/app_data.dart';
import 'common/common.dart';
import 'common/preferences_store.dart';
import 'common/window.dart';
import 'providers/zolnit_posthog.dart';

void main(List<String> args) {
  ProviderContainer? readyContainer;
  void captureError(
    Object error,
    StackTrace? stack, {
    required bool framework,
  }) {
    try {
      final container = readyContainer;
      if (container != null && container.exists(zolnitPosthogProvider)) {
        container
            .read(zolnitPosthogProvider)
            .dartError(error, stack, framework: framework);
      }
    } catch (_) {}
  }

  void logError(Object error, StackTrace? stack) {
    Future.microtask(() {
      commonPrint.log(
        'exception: $error stack: $stack',
        logLevel: LogLevel.warning,
      );
    });
  }

  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (Platform.isWindows || Platform.isLinux) {
        SharedPreferencesStorePlatform.instance = AtomicFilePreferencesStore(
          appPath.sharedPreferencesPath,
        );
      }
      if (Platform.isLinux) {
        linkManager.seedInitialLink(args);
      }
      FlutterError.onError = (details) {
        captureError(details.exception, details.stack, framework: true);
        logError(details.exception, details.stack);
      };
      try {
        await RustLib.init();
        final version = await system.init();
        final container = await bootstrap.init(version);
        await FlClashHttpOverrides.trustCoreRoots();
        HttpOverrides.global = FlClashHttpOverrides(container);
        request.attach(container.read);
        readyContainer = container;
        runApp(
          UncontrolledProviderScope(
            container: container,
            child: const Application(),
          ),
        );
      } catch (e, s) {
        runApp(
          InitErrorApp(
            error: e,
            stack: s,
            onClearData: clearAppData,
            onExit: _exitAfterInitFailure,
          ),
        );
        unawaited(window?.showInitFailure(onExit: _exitAfterInitFailure));
      }
    },
    (error, stack) {
      captureError(error, stack, framework: false);
      logError(error, stack);
    },
  );
}

Future<void> _exitAfterInitFailure() async {
  await system.exit();
  window?.forceExit();
}
