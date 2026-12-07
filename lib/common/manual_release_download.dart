import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'app_installer.dart' show UpdaterException, UpdaterFailureReason;
import 'app_update.dart';
import 'app_update_client.dart';

const _export = MethodChannel('com.zolmid.zolnit/release_export');

List<ReleaseAsset> manualReleaseAssets(ReleaseManifest release) => [
  for (final asset in release.assets)
    if (asset.isValid && Uri.parse(asset.url).pathSegments[2] == release.tag)
      asset,
];

Future<bool> downloadManualRelease(
  ReleaseAsset asset, {
  required CancelToken cancelToken,
  required ProgressCallback onProgress,
  void Function()? onSaving,
  AppUpdateClient? client,
  Future<Directory> Function()? tempDirectory,
  Future<bool> Function(File file)? save,
}) async {
  if (!asset.isValid) {
    throw const UpdaterException(UpdaterFailureReason.installFailed);
  }
  final cache = await (tempDirectory ?? getTemporaryDirectory)();
  final directory = await cache.createTemp('zolnit-manual-');
  final downloader = client ?? AppUpdateClient();
  try {
    final file = File(path.join(directory.path, asset.name));
    await downloader.downloadFile(
      asset.url,
      file.path,
      cancelToken: cancelToken,
      onReceiveProgress: onProgress,
      expectedSize: asset.size,
      verify: (part) async {
        if (await sha256OfFile(part) != asset.sha256) {
          throw const UpdaterException(UpdaterFailureReason.checksumMismatch);
        }
      },
    );
    if (cancelToken.cancelError case final error?) throw error;
    onSaving?.call();
    return await (save ?? _save)(file);
  } on UpdatePackageSizeException {
    throw const UpdaterException(UpdaterFailureReason.checksumMismatch);
  } finally {
    if (client == null) downloader.close();
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // Cache cleanup can be retried by the OS after a native exporter exits.
    }
  }
}

Future<bool> _save(File file) async {
  if (Platform.isIOS || Platform.isAndroid) {
    return await _export.invokeMethod<bool>('save', file.path) == true;
  }
  final location = await FileSelectorPlatform.instance.getSaveLocation(
    options: SaveDialogOptions(suggestedName: path.basename(file.path)),
  );
  if (location == null) return false;
  final destination = File(location.path);
  final staging = await destination.parent.createTemp('.zolnit-save-');
  try {
    final copy = await file.copy(path.join(staging.path, 'package'));
    await copy.rename(destination.path);
    return true;
  } finally {
    await staging.delete(recursive: true);
  }
}
