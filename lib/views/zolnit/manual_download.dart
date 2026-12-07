import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/app_installer.dart';
import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/app_update_client.dart';
import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/common/manual_release_download.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

typedef ZolnitPackageDownload =
    Future<bool> Function(
      ReleaseAsset asset, {
      required CancelToken cancelToken,
      required ProgressCallback onProgress,
      required void Function() onSaving,
    });

Future<void> openZolnitDownloads(
  BuildContext context, {
  ReleaseManifest? release,
  Future<ReleaseManifest?> Function()? loadRelease,
  ZolnitPackageDownload download = downloadManualRelease,
}) => showZolnitDialog<void>(
  context,
  (_) => _ManualDownloads(
    release: release,
    loadRelease: loadRelease ?? appUpdateClient.latestRelease,
    download: download,
  ),
);

class _ManualDownloads extends StatefulWidget {
  const _ManualDownloads({
    required this.release,
    required this.loadRelease,
    required this.download,
  });

  final ReleaseManifest? release;
  final Future<ReleaseManifest?> Function() loadRelease;
  final ZolnitPackageDownload download;

  @override
  State<_ManualDownloads> createState() => _ManualDownloadsState();
}

class _ManualDownloadsState extends State<_ManualDownloads> {
  ReleaseManifest? _release;
  CancelToken? _cancel;
  bool _loading = false;
  bool _saving = false;
  bool _saved = false;
  double? _progress;
  Object? _error;

  @override
  void initState() {
    super.initState();
    final release = widget.release;
    if (release != null && manualReleaseAssets(release).isNotEmpty) {
      _release = release;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final release = await widget.loadRelease();
      if (!mounted) return;
      _release = release;
      if (release == null || manualReleaseAssets(release).isEmpty) {
        _error = const FormatException();
      }
    } catch (error) {
      if (mounted) _error = error;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _download(ReleaseAsset asset) async {
    if (_cancel != null) return;
    final cancel = CancelToken();
    setState(() {
      _cancel = cancel;
      _error = null;
      _saved = false;
      _progress = null;
    });
    try {
      final saved = await widget.download(
        asset,
        cancelToken: cancel,
        onProgress: (received, total) {
          if (mounted && !cancel.isCancelled) {
            setState(() => _progress = (received / asset.size).clamp(0, 1));
          }
        },
        onSaving: () {
          if (mounted) setState(() => _saving = true);
        },
      );
      if (mounted) _saved = saved;
    } catch (error) {
      if (mounted && !cancel.isCancelled) _error = error;
    } finally {
      if (mounted) {
        setState(() {
          _cancel = null;
          _saving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final release = _release;
    final assets = release == null
        ? const <ReleaseAsset>[]
        : manualReleaseAssets(release);
    final cancel = _cancel;
    final error = _error;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(text.goDownload),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (release != null) Text(release.tag),
              if (_loading)
                const LinearProgressIndicator()
              else if (cancel != null) ...[
                Text(
                  _saving ? text.zolnitDownloadSaving : text.updateDownloading,
                ),
                LinearProgressIndicator(value: _saving ? null : _progress),
              ] else ...[
                for (final asset in assets)
                  ListTile(
                    key: ValueKey('zolnit-download-${asset.name}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(asset.name),
                    subtitle: Text(
                      '${(asset.size / (1024 * 1024)).toStringAsFixed(1)} MiB',
                    ),
                    trailing: const GlyphIcon(AppGlyphs.arrowDown),
                    onTap: () => unawaited(_download(asset)),
                  ),
                if (_saved) Text(text.zolnitDownloadSaved),
                if (error != null)
                  Text(
                    error is UpdaterException &&
                            error.reason ==
                                UpdaterFailureReason.checksumMismatch
                        ? text.updateChecksumMismatch
                        : text.zolnitFailure,
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : cancel != null
                ? () => cancel.cancel()
                : () => zolnitCloseDialog<void>(context),
            child: Text(cancel == null ? text.close : text.cancel),
          ),
          if (!_loading && cancel == null && assets.isEmpty)
            FilledButton(
              onPressed: () => unawaited(_load()),
              child: Text(text.retry),
            ),
        ],
      ),
    );
  }
}
