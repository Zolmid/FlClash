// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class AppLocalizations {
  AppLocalizations();

  static AppLocalizations? _current;

  static AppLocalizations get current {
    assert(
      _current != null,
      'No instance of AppLocalizations was loaded. Try to initialize the AppLocalizations delegate before accessing AppLocalizations.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<AppLocalizations> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = AppLocalizations();
      AppLocalizations._current = instance;

      return instance;
    });
  }

  static AppLocalizations of(BuildContext context) {
    final instance = AppLocalizations.maybeOf(context);
    assert(
      instance != null,
      'No instance of AppLocalizations present in the widget tree. Did you add AppLocalizations.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static AppLocalizations? maybeOf(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  /// `Checkout`
  String get zolnitCashierTitle {
    return Intl.message(
      'Checkout',
      name: 'zolnitCashierTitle',
      desc: '',
      args: [],
    );
  }

  /// `Payment method`
  String get zolnitPaymentMethod {
    return Intl.message(
      'Payment method',
      name: 'zolnitPaymentMethod',
      desc: '',
      args: [],
    );
  }

  /// `Order details`
  String get zolnitOrderDetails {
    return Intl.message(
      'Order details',
      name: 'zolnitOrderDetails',
      desc: '',
      args: [],
    );
  }

  /// `Order number`
  String get zolnitOrderNumber {
    return Intl.message(
      'Order number',
      name: 'zolnitOrderNumber',
      desc: '',
      args: [],
    );
  }

  /// `Pay in the app`
  String get zolnitInAppPayment {
    return Intl.message(
      'Pay in the app',
      name: 'zolnitInAppPayment',
      desc: '',
      args: [],
    );
  }

  /// `Scan to pay`
  String get zolnitScanToPay {
    return Intl.message(
      'Scan to pay',
      name: 'zolnitScanToPay',
      desc: '',
      args: [],
    );
  }

  /// `Confirming payment`
  String get zolnitConfirmingPayment {
    return Intl.message(
      'Confirming payment',
      name: 'zolnitConfirmingPayment',
      desc: '',
      args: [],
    );
  }

  /// `We could not confirm the payment result. Check the order status before trying anything else.`
  String get zolnitPaymentCheckStatus {
    return Intl.message(
      'We could not confirm the payment result. Check the order status before trying anything else.',
      name: 'zolnitPaymentCheckStatus',
      desc: '',
      args: [],
    );
  }

  /// `Payment was cancelled. Check the order status or choose a payment method again.`
  String get zolnitPaymentCancelled {
    return Intl.message(
      'Payment was cancelled. Check the order status or choose a payment method again.',
      name: 'zolnitPaymentCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Settlement total`
  String get zolnitSettlementTotal {
    return Intl.message(
      'Settlement total',
      name: 'zolnitSettlementTotal',
      desc: '',
      args: [],
    );
  }

  /// `The registration page could not open. Please try again.`
  String get zolnitRegistrationBrowserUnavailable {
    return Intl.message(
      'The registration page could not open. Please try again.',
      name: 'zolnitRegistrationBrowserUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Your account was created, but automatic sign-in could not be confirmed. Please sign in with your new account.`
  String get zolnitRegistrationReturnExpired {
    return Intl.message(
      'Your account was created, but automatic sign-in could not be confirmed. Please sign in with your new account.',
      name: 'zolnitRegistrationReturnExpired',
      desc: '',
      args: [],
    );
  }

  /// `Rule`
  String get rule {
    return Intl.message('Rule', name: 'rule', desc: '', args: []);
  }

  /// `Rules`
  String get rules {
    return Intl.message('Rules', name: 'rules', desc: '', args: []);
  }

  /// `Global`
  String get global {
    return Intl.message('Global', name: 'global', desc: '', args: []);
  }

  /// `Direct`
  String get direct {
    return Intl.message('Direct', name: 'direct', desc: '', args: []);
  }

  /// `Dashboard`
  String get dashboard {
    return Intl.message('Dashboard', name: 'dashboard', desc: '', args: []);
  }

  /// `Proxies`
  String get proxies {
    return Intl.message('Proxies', name: 'proxies', desc: '', args: []);
  }

  /// `Profile`
  String get profile {
    return Intl.message('Profile', name: 'profile', desc: '', args: []);
  }

  /// `Profiles`
  String get profiles {
    return Intl.message('Profiles', name: 'profiles', desc: '', args: []);
  }

  /// `Tools`
  String get tools {
    return Intl.message('Tools', name: 'tools', desc: '', args: []);
  }

  /// `Logs`
  String get logs {
    return Intl.message('Logs', name: 'logs', desc: '', args: []);
  }

  /// `Resources`
  String get resources {
    return Intl.message('Resources', name: 'resources', desc: '', args: []);
  }

  /// `Traffic usage`
  String get trafficUsage {
    return Intl.message(
      'Traffic usage',
      name: 'trafficUsage',
      desc: '',
      args: [],
    );
  }

  /// `Network speed`
  String get networkSpeed {
    return Intl.message(
      'Network speed',
      name: 'networkSpeed',
      desc: '',
      args: [],
    );
  }

  /// `Outbound mode`
  String get outboundMode {
    return Intl.message(
      'Outbound mode',
      name: 'outboundMode',
      desc: '',
      args: [],
    );
  }

  /// `Service status`
  String get serviceStatus {
    return Intl.message(
      'Service status',
      name: 'serviceStatus',
      desc: '',
      args: [],
    );
  }

  /// `Access restricted`
  String get serviceRestricted {
    return Intl.message(
      'Access restricted',
      name: 'serviceRestricted',
      desc: '',
      args: [],
    );
  }

  /// `Available`
  String get serviceAvailable {
    return Intl.message(
      'Available',
      name: 'serviceAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Unavailable`
  String get serviceUnavailable {
    return Intl.message(
      'Unavailable',
      name: 'serviceUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Check failed`
  String get serviceFailed {
    return Intl.message(
      'Check failed',
      name: 'serviceFailed',
      desc: '',
      args: [],
    );
  }

  /// `Disallowed ISP`
  String get serviceDisallowedIsp {
    return Intl.message(
      'Disallowed ISP',
      name: 'serviceDisallowedIsp',
      desc: '',
      args: [],
    );
  }

  /// `Blocked`
  String get serviceBlocked {
    return Intl.message('Blocked', name: 'serviceBlocked', desc: '', args: []);
  }

  /// `Region not supported`
  String get serviceUnsupportedRegion {
    return Intl.message(
      'Region not supported',
      name: 'serviceUnsupportedRegion',
      desc: '',
      args: [],
    );
  }

  /// `Originals only`
  String get serviceOriginalsOnly {
    return Intl.message(
      'Originals only',
      name: 'serviceOriginalsOnly',
      desc: '',
      args: [],
    );
  }

  /// `Coming soon`
  String get serviceComingSoon {
    return Intl.message(
      'Coming soon',
      name: 'serviceComingSoon',
      desc: '',
      args: [],
    );
  }

  /// `Not checked`
  String get servicePending {
    return Intl.message(
      'Not checked',
      name: 'servicePending',
      desc: '',
      args: [],
    );
  }

  /// `Manage services`
  String get serviceManage {
    return Intl.message(
      'Manage services',
      name: 'serviceManage',
      desc: '',
      args: [],
    );
  }

  /// `Check`
  String get serviceCheck {
    return Intl.message('Check', name: 'serviceCheck', desc: '', args: []);
  }

  /// `Check all`
  String get serviceCheckAll {
    return Intl.message(
      'Check all',
      name: 'serviceCheckAll',
      desc: '',
      args: [],
    );
  }

  /// `Checked at {time}`
  String serviceCheckedAt(Object time) {
    return Intl.message(
      'Checked at $time',
      name: 'serviceCheckedAt',
      desc: '',
      args: [time],
    );
  }

  /// `Upload`
  String get upload {
    return Intl.message('Upload', name: 'upload', desc: '', args: []);
  }

  /// `Download`
  String get download {
    return Intl.message('Download', name: 'download', desc: '', args: []);
  }

  /// `Used traffic`
  String get usedTraffic {
    return Intl.message(
      'Used traffic',
      name: 'usedTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Total traffic`
  String get totalTraffic {
    return Intl.message(
      'Total traffic',
      name: 'totalTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Expiration time`
  String get expireTime {
    return Intl.message(
      'Expiration time',
      name: 'expireTime',
      desc: '',
      args: [],
    );
  }

  /// `Add a profile to get started`
  String get nullProfileDesc {
    return Intl.message(
      'Add a profile to get started',
      name: 'nullProfileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Settings`
  String get settings {
    return Intl.message('Settings', name: 'settings', desc: '', args: []);
  }

  /// `Language`
  String get language {
    return Intl.message('Language', name: 'language', desc: '', args: []);
  }

  /// `Default`
  String get defaultText {
    return Intl.message('Default', name: 'defaultText', desc: '', args: []);
  }

  /// `More`
  String get more {
    return Intl.message('More', name: 'more', desc: '', args: []);
  }

  /// `Other`
  String get other {
    return Intl.message('Other', name: 'other', desc: '', args: []);
  }

  /// `About`
  String get about {
    return Intl.message('About', name: 'about', desc: '', args: []);
  }

  /// `English`
  String get en {
    return Intl.message('English', name: 'en', desc: '', args: []);
  }

  /// `Spanish`
  String get es {
    return Intl.message('Spanish', name: 'es', desc: '', args: []);
  }

  /// `French`
  String get fr {
    return Intl.message('French', name: 'fr', desc: '', args: []);
  }

  /// `Japanese`
  String get ja {
    return Intl.message('Japanese', name: 'ja', desc: '', args: []);
  }

  /// `Korean`
  String get ko {
    return Intl.message('Korean', name: 'ko', desc: '', args: []);
  }

  /// `Russian`
  String get ru {
    return Intl.message('Russian', name: 'ru', desc: '', args: []);
  }

  /// `Simplified Chinese`
  String get zhCN {
    return Intl.message('Simplified Chinese', name: 'zhCN', desc: '', args: []);
  }

  /// `Theme`
  String get theme {
    return Intl.message('Theme', name: 'theme', desc: '', args: []);
  }

  /// `Extend`
  String get extend {
    return Intl.message('Extend', name: 'extend', desc: '', args: []);
  }

  /// `Runtime config`
  String get runtimeConfig {
    return Intl.message(
      'Runtime config',
      name: 'runtimeConfig',
      desc: '',
      args: [],
    );
  }

  /// `Allow LAN`
  String get allowLan {
    return Intl.message('Allow LAN', name: 'allowLan', desc: '', args: []);
  }

  /// `TUN`
  String get tun {
    return Intl.message('TUN', name: 'tun', desc: '', args: []);
  }

  /// `TUN works only in administrator mode.`
  String get tunDesc {
    return Intl.message(
      'TUN works only in administrator mode.',
      name: 'tunDesc',
      desc: '',
      args: [],
    );
  }

  /// `Minimize on exit`
  String get minimizeOnExit {
    return Intl.message(
      'Minimize on exit',
      name: 'minimizeOnExit',
      desc: '',
      args: [],
    );
  }

  /// `Auto launch`
  String get autoLaunch {
    return Intl.message('Auto launch', name: 'autoLaunch', desc: '', args: []);
  }

  /// `Silent launch`
  String get silentLaunch {
    return Intl.message(
      'Silent launch',
      name: 'silentLaunch',
      desc: '',
      args: [],
    );
  }

  /// `Silent launch starts without showing the window.`
  String get silentLaunchDesc {
    return Intl.message(
      'Silent launch starts without showing the window.',
      name: 'silentLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto run`
  String get autoRun {
    return Intl.message('Auto run', name: 'autoRun', desc: '', args: []);
  }

  /// `Auto run starts the proxy when the app opens.`
  String get autoRunDesc {
    return Intl.message(
      'Auto run starts the proxy when the app opens.',
      name: 'autoRunDesc',
      desc: '',
      args: [],
    );
  }

  /// `Logcat`
  String get logcat {
    return Intl.message('Logcat', name: 'logcat', desc: '', args: []);
  }

  /// `Turning off Logcat hides the logs entry.`
  String get logcatDesc {
    return Intl.message(
      'Turning off Logcat hides the logs entry.',
      name: 'logcatDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto check for updates`
  String get autoCheckUpdate {
    return Intl.message(
      'Auto check for updates',
      name: 'autoCheckUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Verify TLS certificates`
  String get checkCertificate {
    return Intl.message(
      'Verify TLS certificates',
      name: 'checkCertificate',
      desc: '',
      args: [],
    );
  }

  /// `With TLS verification off, subscriptions and backups are open to man-in-the-middle attacks.`
  String get checkCertificateDesc {
    return Intl.message(
      'With TLS verification off, subscriptions and backups are open to man-in-the-middle attacks.',
      name: 'checkCertificateDesc',
      desc: '',
      args: [],
    );
  }

  /// `Access control`
  String get accessControl {
    return Intl.message(
      'Access control',
      name: 'accessControl',
      desc: '',
      args: [],
    );
  }

  /// `Access control picks which apps use the proxy.`
  String get accessControlDesc {
    return Intl.message(
      'Access control picks which apps use the proxy.',
      name: 'accessControlDesc',
      desc: '',
      args: [],
    );
  }

  /// `Edit`
  String get edit {
    return Intl.message('Edit', name: 'edit', desc: '', args: []);
  }

  /// `Confirm`
  String get confirm {
    return Intl.message('Confirm', name: 'confirm', desc: '', args: []);
  }

  /// `Update`
  String get update {
    return Intl.message('Update', name: 'update', desc: '', args: []);
  }

  /// `Add`
  String get add {
    return Intl.message('Add', name: 'add', desc: '', args: []);
  }

  /// `Save`
  String get save {
    return Intl.message('Save', name: 'save', desc: '', args: []);
  }

  /// `Delete`
  String get delete {
    return Intl.message('Delete', name: 'delete', desc: '', args: []);
  }

  /// `seconds`
  String get seconds {
    return Intl.message('seconds', name: 'seconds', desc: '', args: []);
  }

  /// `QR code`
  String get qrcode {
    return Intl.message('QR code', name: 'qrcode', desc: '', args: []);
  }

  /// `Scan a QR code to obtain a profile`
  String get qrcodeDesc {
    return Intl.message(
      'Scan a QR code to obtain a profile',
      name: 'qrcodeDesc',
      desc: '',
      args: [],
    );
  }

  /// `URL`
  String get url {
    return Intl.message('URL', name: 'url', desc: '', args: []);
  }

  /// `Link`
  String get link {
    return Intl.message('Link', name: 'link', desc: '', args: []);
  }

  /// `Obtain a profile from a subscription link or a proxy share link`
  String get linkDesc {
    return Intl.message(
      'Obtain a profile from a subscription link or a proxy share link',
      name: 'linkDesc',
      desc: '',
      args: [],
    );
  }

  /// `File`
  String get file {
    return Intl.message('File', name: 'file', desc: '', args: []);
  }

  /// `Upload a profile file directly`
  String get fileDesc {
    return Intl.message(
      'Upload a profile file directly',
      name: 'fileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Name`
  String get name {
    return Intl.message('Name', name: 'name', desc: '', args: []);
  }

  /// `Please enter the profile name`
  String get profileNameNullValidationDesc {
    return Intl.message(
      'Please enter the profile name',
      name: 'profileNameNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Rename`
  String get rename {
    return Intl.message('Rename', name: 'rename', desc: '', args: []);
  }

  /// `Please enter the profile URL`
  String get profileUrlNullValidationDesc {
    return Intl.message(
      'Please enter the profile URL',
      name: 'profileUrlNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid profile URL`
  String get profileUrlInvalidValidationDesc {
    return Intl.message(
      'Please enter a valid profile URL',
      name: 'profileUrlInvalidValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Auto update`
  String get autoUpdate {
    return Intl.message('Auto update', name: 'autoUpdate', desc: '', args: []);
  }

  /// `Auto-update interval`
  String get autoUpdateInterval {
    return Intl.message(
      'Auto-update interval',
      name: 'autoUpdateInterval',
      desc: '',
      args: [],
    );
  }

  /// `Please enter the auto-update interval`
  String get profileAutoUpdateIntervalNullValidationDesc {
    return Intl.message(
      'Please enter the auto-update interval',
      name: 'profileAutoUpdateIntervalNullValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid interval`
  String get profileAutoUpdateIntervalInvalidValidationDesc {
    return Intl.message(
      'Please enter a valid interval',
      name: 'profileAutoUpdateIntervalInvalidValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Theme mode`
  String get themeMode {
    return Intl.message('Theme mode', name: 'themeMode', desc: '', args: []);
  }

  /// `Theme color`
  String get themeColor {
    return Intl.message('Theme color', name: 'themeColor', desc: '', args: []);
  }

  /// `Preview`
  String get preview {
    return Intl.message('Preview', name: 'preview', desc: '', args: []);
  }

  /// `Auto`
  String get auto {
    return Intl.message('Auto', name: 'auto', desc: '', args: []);
  }

  /// `Light`
  String get light {
    return Intl.message('Light', name: 'light', desc: '', args: []);
  }

  /// `Dark`
  String get dark {
    return Intl.message('Dark', name: 'dark', desc: '', args: []);
  }

  /// `Import from link`
  String get importFromLink {
    return Intl.message(
      'Import from link',
      name: 'importFromLink',
      desc: '',
      args: [],
    );
  }

  /// `Submit`
  String get submit {
    return Intl.message('Submit', name: 'submit', desc: '', args: []);
  }

  /// `Do you want to create a profile from {url}?`
  String createProfileFromUrlTip(Object url) {
    return Intl.message(
      'Do you want to create a profile from $url?',
      name: 'createProfileFromUrlTip',
      desc: '',
      args: [url],
    );
  }

  /// `Create`
  String get create {
    return Intl.message('Create', name: 'create', desc: '', args: []);
  }

  /// `Please upload a valid QR code`
  String get pleaseUploadValidQrcode {
    return Intl.message(
      'Please upload a valid QR code',
      name: 'pleaseUploadValidQrcode',
      desc: '',
      args: [],
    );
  }

  /// `Blacklist mode`
  String get blacklistMode {
    return Intl.message(
      'Blacklist mode',
      name: 'blacklistMode',
      desc: '',
      args: [],
    );
  }

  /// `Whitelist mode`
  String get whitelistMode {
    return Intl.message(
      'Whitelist mode',
      name: 'whitelistMode',
      desc: '',
      args: [],
    );
  }

  /// `Select all`
  String get selectAll {
    return Intl.message('Select all', name: 'selectAll', desc: '', args: []);
  }

  /// `Deselect all`
  String get cancelSelectAll {
    return Intl.message(
      'Deselect all',
      name: 'cancelSelectAll',
      desc: '',
      args: [],
    );
  }

  /// `App access control`
  String get appAccessControl {
    return Intl.message(
      'App access control',
      name: 'appAccessControl',
      desc: '',
      args: [],
    );
  }

  /// `Only selected apps go through the VPN`
  String get accessControlAllowDesc {
    return Intl.message(
      'Only selected apps go through the VPN',
      name: 'accessControlAllowDesc',
      desc: '',
      args: [],
    );
  }

  /// `Selected apps are excluded from the VPN`
  String get accessControlNotAllowDesc {
    return Intl.message(
      'Selected apps are excluded from the VPN',
      name: 'accessControlNotAllowDesc',
      desc: '',
      args: [],
    );
  }

  /// `App access control is disabled`
  String get accessControlDisabledDesc {
    return Intl.message(
      'App access control is disabled',
      name: 'accessControlDisabledDesc',
      desc: '',
      args: [],
    );
  }

  /// `Selected`
  String get selected {
    return Intl.message('Selected', name: 'selected', desc: '', args: []);
  }

  /// `Port`
  String get port {
    return Intl.message('Port', name: 'port', desc: '', args: []);
  }

  /// `Log level`
  String get logLevel {
    return Intl.message('Log level', name: 'logLevel', desc: '', args: []);
  }

  /// `Show`
  String get show {
    return Intl.message('Show', name: 'show', desc: '', args: []);
  }

  /// `Exit`
  String get exit {
    return Intl.message('Exit', name: 'exit', desc: '', args: []);
  }

  /// `System proxy`
  String get systemProxy {
    return Intl.message(
      'System proxy',
      name: 'systemProxy',
      desc: '',
      args: [],
    );
  }

  /// `Some system proxy settings could not be restored. Retry or check Network settings.`
  String get systemProxyRestoreFailed {
    return Intl.message(
      'Some system proxy settings could not be restored. Retry or check Network settings.',
      name: 'systemProxyRestoreFailed',
      desc: '',
      args: [],
    );
  }

  /// `System proxy could not be fully applied. Check Proxies in System Settings → Network.`
  String get systemProxyApplyFailed {
    return Intl.message(
      'System proxy could not be fully applied. Check Proxies in System Settings → Network.',
      name: 'systemProxyApplyFailed',
      desc: '',
      args: [],
    );
  }

  /// `Safe mode`
  String get safeMode {
    return Intl.message('Safe mode', name: 'safeMode', desc: '', args: []);
  }

  /// `{appName} (Safe mode)`
  String safeModeAppTitle(Object appName) {
    return Intl.message(
      '$appName (Safe mode)',
      name: 'safeModeAppTitle',
      desc: '',
      args: [appName],
    );
  }

  /// `Project`
  String get project {
    return Intl.message('Project', name: 'project', desc: '', args: []);
  }

  /// `Core`
  String get core {
    return Intl.message('Core', name: 'core', desc: '', args: []);
  }

  /// `Tab animation`
  String get tabAnimation {
    return Intl.message(
      'Tab animation',
      name: 'tabAnimation',
      desc: '',
      args: [],
    );
  }

  /// `A multi-platform proxy client based on ClashMeta, simple and easy to use, open-source and ad-free.`
  String get desc {
    return Intl.message(
      'A multi-platform proxy client based on ClashMeta, simple and easy to use, open-source and ad-free.',
      name: 'desc',
      desc: '',
      args: [],
    );
  }

  /// `Starting VPN…`
  String get startVpn {
    return Intl.message('Starting VPN…', name: 'startVpn', desc: '', args: []);
  }

  /// `Stopping VPN…`
  String get stopVpn {
    return Intl.message('Stopping VPN…', name: 'stopVpn', desc: '', args: []);
  }

  /// `Local network permission denied: using the gvisor stack, LAN is unreachable.`
  String get localNetworkDeniedTip {
    return Intl.message(
      'Local network permission denied: using the gvisor stack, LAN is unreachable.',
      name: 'localNetworkDeniedTip',
      desc: '',
      args: [],
    );
  }

  /// `Compatibility mode`
  String get compatible {
    return Intl.message(
      'Compatibility mode',
      name: 'compatible',
      desc: '',
      args: [],
    );
  }

  /// `The current proxy group cannot be selected`
  String get notSelectedTip {
    return Intl.message(
      'The current proxy group cannot be selected',
      name: 'notSelectedTip',
      desc: '',
      args: [],
    );
  }

  /// `Failed to switch proxy; the previous selection has been restored`
  String get changeProxyFailedTip {
    return Intl.message(
      'Failed to switch proxy; the previous selection has been restored',
      name: 'changeProxyFailedTip',
      desc: '',
      args: [],
    );
  }

  /// `Failed to save the change; it has been rolled back`
  String get databaseWriteFailedTip {
    return Intl.message(
      'Failed to save the change; it has been rolled back',
      name: 'databaseWriteFailedTip',
      desc: '',
      args: [],
    );
  }

  /// `Tip`
  String get tip {
    return Intl.message('Tip', name: 'tip', desc: '', args: []);
  }

  /// `Account`
  String get account {
    return Intl.message('Account', name: 'account', desc: '', args: []);
  }

  /// `Backup`
  String get backup {
    return Intl.message('Backup', name: 'backup', desc: '', args: []);
  }

  /// `Backup successful`
  String get backupSuccess {
    return Intl.message(
      'Backup successful',
      name: 'backupSuccess',
      desc: '',
      args: [],
    );
  }

  /// `No info`
  String get noInfo {
    return Intl.message('No info', name: 'noInfo', desc: '', args: []);
  }

  /// `Please bind WebDAV`
  String get pleaseBindWebDAV {
    return Intl.message(
      'Please bind WebDAV',
      name: 'pleaseBindWebDAV',
      desc: '',
      args: [],
    );
  }

  /// `Bind`
  String get bind {
    return Intl.message('Bind', name: 'bind', desc: '', args: []);
  }

  /// `Connectivity: `
  String get connectivity {
    return Intl.message(
      'Connectivity: ',
      name: 'connectivity',
      desc: '',
      args: [],
    );
  }

  /// `WebDAV configuration`
  String get webDAVConfiguration {
    return Intl.message(
      'WebDAV configuration',
      name: 'webDAVConfiguration',
      desc: '',
      args: [],
    );
  }

  /// `Address`
  String get address {
    return Intl.message('Address', name: 'address', desc: '', args: []);
  }

  /// `WebDAV server address`
  String get addressHelp {
    return Intl.message(
      'WebDAV server address',
      name: 'addressHelp',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid WebDAV address`
  String get addressTip {
    return Intl.message(
      'Please enter a valid WebDAV address',
      name: 'addressTip',
      desc: '',
      args: [],
    );
  }

  /// `Password`
  String get password {
    return Intl.message('Password', name: 'password', desc: '', args: []);
  }

  /// `Authentication`
  String get authentication {
    return Intl.message(
      'Authentication',
      name: 'authentication',
      desc: '',
      args: [],
    );
  }

  /// `Authentication asks for a username and password on the local proxy port.`
  String get authenticationDesc {
    return Intl.message(
      'Authentication asks for a username and password on the local proxy port.',
      name: 'authenticationDesc',
      desc: '',
      args: [],
    );
  }

  /// `The system proxy is not applied while authentication is on.`
  String get authenticationSystemProxyDesc {
    return Intl.message(
      'The system proxy is not applied while authentication is on.',
      name: 'authenticationSystemProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Check for updates`
  String get checkUpdate {
    return Intl.message(
      'Check for updates',
      name: 'checkUpdate',
      desc: '',
      args: [],
    );
  }

  /// `New version found`
  String get discoverNewVersion {
    return Intl.message(
      'New version found',
      name: 'discoverNewVersion',
      desc: '',
      args: [],
    );
  }

  /// `The app is already up to date`
  String get checkUpdateError {
    return Intl.message(
      'The app is already up to date',
      name: 'checkUpdateError',
      desc: '',
      args: [],
    );
  }

  /// `Download`
  String get goDownload {
    return Intl.message('Download', name: 'goDownload', desc: '', args: []);
  }

  /// `Unknown`
  String get unknown {
    return Intl.message('Unknown', name: 'unknown', desc: '', args: []);
  }

  /// `Region`
  String get country {
    return Intl.message('Region', name: 'country', desc: '', args: []);
  }

  /// `Search`
  String get search {
    return Intl.message('Search', name: 'search', desc: '', args: []);
  }

  /// `Allow apps to bypass VPN`
  String get allowBypass {
    return Intl.message(
      'Allow apps to bypass VPN',
      name: 'allowBypass',
      desc: '',
      args: [],
    );
  }

  /// `External controller`
  String get externalController {
    return Intl.message(
      'External controller',
      name: 'externalController',
      desc: '',
      args: [],
    );
  }

  /// `The external controller lets you control the core on port 9090.`
  String get externalControllerDesc {
    return Intl.message(
      'The external controller lets you control the core on port 9090.',
      name: 'externalControllerDesc',
      desc: '',
      args: [],
    );
  }

  /// `External controller secret`
  String get externalControllerSecret {
    return Intl.message(
      'External controller secret',
      name: 'externalControllerSecret',
      desc: '',
      args: [],
    );
  }

  /// `IPv6 traffic is received only while IPv6 is on.`
  String get ipv6Desc {
    return Intl.message(
      'IPv6 traffic is received only while IPv6 is on.',
      name: 'ipv6Desc',
      desc: '',
      args: [],
    );
  }

  /// `App`
  String get app {
    return Intl.message('App', name: 'app', desc: '', args: []);
  }

  /// `General`
  String get general {
    return Intl.message('General', name: 'general', desc: '', args: []);
  }

  /// `Startup and background`
  String get startupAndBackground {
    return Intl.message(
      'Startup and background',
      name: 'startupAndBackground',
      desc: '',
      args: [],
    );
  }

  /// `Requests and updates`
  String get requestsAndUpdates {
    return Intl.message(
      'Requests and updates',
      name: 'requestsAndUpdates',
      desc: '',
      args: [],
    );
  }

  /// `Logs and diagnostics`
  String get logsAndDiagnostics {
    return Intl.message(
      'Logs and diagnostics',
      name: 'logsAndDiagnostics',
      desc: '',
      args: [],
    );
  }

  /// `User-Agent`
  String get userAgent {
    return Intl.message('User-Agent', name: 'userAgent', desc: '', args: []);
  }

  /// `Unified delay`
  String get unifiedDelay {
    return Intl.message(
      'Unified delay',
      name: 'unifiedDelay',
      desc: '',
      args: [],
    );
  }

  /// `TCP concurrent`
  String get tcpConcurrent {
    return Intl.message(
      'TCP concurrent',
      name: 'tcpConcurrent',
      desc: '',
      args: [],
    );
  }

  /// `Geo low-memory mode`
  String get geodataLoader {
    return Intl.message(
      'Geo low-memory mode',
      name: 'geodataLoader',
      desc: '',
      args: [],
    );
  }

  /// `Requests`
  String get requests {
    return Intl.message('Requests', name: 'requests', desc: '', args: []);
  }

  /// `Recent requests`
  String get recentRequests {
    return Intl.message(
      'Recent requests',
      name: 'recentRequests',
      desc: '',
      args: [],
    );
  }

  /// `Find process`
  String get findProcessMode {
    return Intl.message(
      'Find process',
      name: 'findProcessMode',
      desc: '',
      args: [],
    );
  }

  /// `Init`
  String get init {
    return Intl.message('Init', name: 'init', desc: '', args: []);
  }

  /// `Never expires`
  String get infiniteTime {
    return Intl.message(
      'Never expires',
      name: 'infiniteTime',
      desc: '',
      args: [],
    );
  }

  /// `Connections`
  String get connections {
    return Intl.message('Connections', name: 'connections', desc: '', args: []);
  }

  /// `Live connections`
  String get liveConnections {
    return Intl.message(
      'Live connections',
      name: 'liveConnections',
      desc: '',
      args: [],
    );
  }

  /// `Inbound`
  String get inbound {
    return Intl.message('Inbound', name: 'inbound', desc: '', args: []);
  }

  /// `Intranet IP`
  String get intranetIP {
    return Intl.message('Intranet IP', name: 'intranetIP', desc: '', args: []);
  }

  /// `View`
  String get view {
    return Intl.message('View', name: 'view', desc: '', args: []);
  }

  /// `Cut`
  String get cut {
    return Intl.message('Cut', name: 'cut', desc: '', args: []);
  }

  /// `Copy`
  String get copy {
    return Intl.message('Copy', name: 'copy', desc: '', args: []);
  }

  /// `Couldn't copy to the clipboard. The selection may be too large`
  String get clipboardWriteFailed {
    return Intl.message(
      'Couldn\'t copy to the clipboard. The selection may be too large',
      name: 'clipboardWriteFailed',
      desc: '',
      args: [],
    );
  }

  /// `Paste`
  String get paste {
    return Intl.message('Paste', name: 'paste', desc: '', args: []);
  }

  /// `Test URL`
  String get testUrl {
    return Intl.message('Test URL', name: 'testUrl', desc: '', args: []);
  }

  /// `Sync`
  String get sync {
    return Intl.message('Sync', name: 'sync', desc: '', args: []);
  }

  /// `Hide from recent tasks`
  String get exclude {
    return Intl.message(
      'Hide from recent tasks',
      name: 'exclude',
      desc: '',
      args: [],
    );
  }

  /// `Compact`
  String get compact {
    return Intl.message('Compact', name: 'compact', desc: '', args: []);
  }

  /// `Tab`
  String get tab {
    return Intl.message('Tab', name: 'tab', desc: '', args: []);
  }

  /// `List`
  String get list {
    return Intl.message('List', name: 'list', desc: '', args: []);
  }

  /// `Delay`
  String get delay {
    return Intl.message('Delay', name: 'delay', desc: '', args: []);
  }

  /// `Style`
  String get style {
    return Intl.message('Style', name: 'style', desc: '', args: []);
  }

  /// `Size`
  String get size {
    return Intl.message('Size', name: 'size', desc: '', args: []);
  }

  /// `Sort`
  String get sort {
    return Intl.message('Sort', name: 'sort', desc: '', args: []);
  }

  /// `Columns`
  String get columns {
    return Intl.message('Columns', name: 'columns', desc: '', args: []);
  }

  /// `Proxy group`
  String get proxyGroup {
    return Intl.message('Proxy group', name: 'proxyGroup', desc: '', args: []);
  }

  /// `Go`
  String get go {
    return Intl.message('Go', name: 'go', desc: '', args: []);
  }

  /// `External link`
  String get externalLink {
    return Intl.message(
      'External link',
      name: 'externalLink',
      desc: '',
      args: [],
    );
  }

  /// `Other contributors`
  String get otherContributors {
    return Intl.message(
      'Other contributors',
      name: 'otherContributors',
      desc: '',
      args: [],
    );
  }

  /// `App icon design`
  String get appIconDesign {
    return Intl.message(
      'App icon design',
      name: 'appIconDesign',
      desc: '',
      args: [],
    );
  }

  /// `Auto close connections`
  String get autoCloseConnections {
    return Intl.message(
      'Auto close connections',
      name: 'autoCloseConnections',
      desc: '',
      args: [],
    );
  }

  /// `Auto close connections drops open connections when you switch proxies.`
  String get autoCloseConnectionsDesc {
    return Intl.message(
      'Auto close connections drops open connections when you switch proxies.',
      name: 'autoCloseConnectionsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Only count proxy traffic`
  String get onlyStatisticsProxy {
    return Intl.message(
      'Only count proxy traffic',
      name: 'onlyStatisticsProxy',
      desc: '',
      args: [],
    );
  }

  /// `Stop button in notification`
  String get showNotificationStopAction {
    return Intl.message(
      'Stop button in notification',
      name: 'showNotificationStopAction',
      desc: '',
      args: [],
    );
  }

  /// `Pure black mode`
  String get pureBlackMode {
    return Intl.message(
      'Pure black mode',
      name: 'pureBlackMode',
      desc: '',
      args: [],
    );
  }

  /// `Sidebar blur`
  String get sidebarBlur {
    return Intl.message(
      'Sidebar blur',
      name: 'sidebarBlur',
      desc: '',
      args: [],
    );
  }

  /// `Show the blurred desktop behind the window through the sidebar`
  String get sidebarBlurDesc {
    return Intl.message(
      'Show the blurred desktop behind the window through the sidebar',
      name: 'sidebarBlurDesc',
      desc: '',
      args: [],
    );
  }

  /// `Liquid Glass`
  String get liquidGlass {
    return Intl.message(
      'Liquid Glass',
      name: 'liquidGlass',
      desc: '',
      args: [],
    );
  }

  /// `TCP keep-alive interval`
  String get keepAliveIntervalDesc {
    return Intl.message(
      'TCP keep-alive interval',
      name: 'keepAliveIntervalDesc',
      desc: '',
      args: [],
    );
  }

  /// ` entries`
  String get entries {
    return Intl.message(' entries', name: 'entries', desc: '', args: []);
  }

  /// `Local`
  String get local {
    return Intl.message('Local', name: 'local', desc: '', args: []);
  }

  /// `Remote`
  String get remote {
    return Intl.message('Remote', name: 'remote', desc: '', args: []);
  }

  /// `Mode`
  String get mode {
    return Intl.message('Mode', name: 'mode', desc: '', args: []);
  }

  /// `Time`
  String get time {
    return Intl.message('Time', name: 'time', desc: '', args: []);
  }

  /// `Source`
  String get source {
    return Intl.message('Source', name: 'source', desc: '', args: []);
  }

  /// `Action`
  String get action {
    return Intl.message('Action', name: 'action', desc: '', args: []);
  }

  /// `Smart selection`
  String get intelligentSelected {
    return Intl.message(
      'Smart selection',
      name: 'intelligentSelected',
      desc: '',
      args: [],
    );
  }

  /// `Import from clipboard`
  String get clipboardImport {
    return Intl.message(
      'Import from clipboard',
      name: 'clipboardImport',
      desc: '',
      args: [],
    );
  }

  /// `Export to clipboard`
  String get clipboardExport {
    return Intl.message(
      'Export to clipboard',
      name: 'clipboardExport',
      desc: '',
      args: [],
    );
  }

  /// `Layout`
  String get layout {
    return Intl.message('Layout', name: 'layout', desc: '', args: []);
  }

  /// `Tight`
  String get tight {
    return Intl.message('Tight', name: 'tight', desc: '', args: []);
  }

  /// `Standard`
  String get standard {
    return Intl.message('Standard', name: 'standard', desc: '', args: []);
  }

  /// `Ultra`
  String get ultra {
    return Intl.message('Ultra', name: 'ultra', desc: '', args: []);
  }

  /// `Loose`
  String get loose {
    return Intl.message('Loose', name: 'loose', desc: '', args: []);
  }

  /// `Sort profiles`
  String get profilesSort {
    return Intl.message(
      'Sort profiles',
      name: 'profilesSort',
      desc: '',
      args: [],
    );
  }

  /// `Start`
  String get start {
    return Intl.message('Start', name: 'start', desc: '', args: []);
  }

  /// `Run time`
  String get runTime {
    return Intl.message('Run time', name: 'runTime', desc: '', args: []);
  }

  /// `Stop`
  String get stop {
    return Intl.message('Stop', name: 'stop', desc: '', args: []);
  }

  /// `Key`
  String get key {
    return Intl.message('Key', name: 'key', desc: '', args: []);
  }

  /// `Value`
  String get value {
    return Intl.message('Value', name: 'value', desc: '', args: []);
  }

  /// `VPN routes all system traffic through VpnService automatically.`
  String get vpnEnableDesc {
    return Intl.message(
      'VPN routes all system traffic through VpnService automatically.',
      name: 'vpnEnableDesc',
      desc: '',
      args: [],
    );
  }

  /// `Options`
  String get options {
    return Intl.message('Options', name: 'options', desc: '', args: []);
  }

  /// `Enabled`
  String get enabled {
    return Intl.message('Enabled', name: 'enabled', desc: '', args: []);
  }

  /// `Disabled`
  String get disabled {
    return Intl.message('Disabled', name: 'disabled', desc: '', args: []);
  }

  /// `UWP loopback exemption`
  String get loopback {
    return Intl.message(
      'UWP loopback exemption',
      name: 'loopback',
      desc: '',
      args: [],
    );
  }

  /// `External resources`
  String get providers {
    return Intl.message(
      'External resources',
      name: 'providers',
      desc: '',
      args: [],
    );
  }

  /// `Proxy providers`
  String get proxyProviders {
    return Intl.message(
      'Proxy providers',
      name: 'proxyProviders',
      desc: '',
      args: [],
    );
  }

  /// `Rule providers`
  String get ruleProviders {
    return Intl.message(
      'Rule providers',
      name: 'ruleProviders',
      desc: '',
      args: [],
    );
  }

  /// `Only remote providers are supported`
  String get providerUrlTip {
    return Intl.message(
      'Only remote providers are supported',
      name: 'providerUrlTip',
      desc: '',
      args: [],
    );
  }

  /// `The rule set has no usable entries`
  String get ruleSetEmptyTip {
    return Intl.message(
      'The rule set has no usable entries',
      name: 'ruleSetEmptyTip',
      desc: '',
      args: [],
    );
  }

  /// `The rule set mixes domains and IP ranges, so its type cannot be told`
  String get ruleSetMixedTip {
    return Intl.message(
      'The rule set mixes domains and IP ranges, so its type cannot be told',
      name: 'ruleSetMixedTip',
      desc: '',
      args: [],
    );
  }

  /// `This mrs file cannot be read`
  String get ruleSetInvalidTip {
    return Intl.message(
      'This mrs file cannot be read',
      name: 'ruleSetInvalidTip',
      desc: '',
      args: [],
    );
  }

  /// `Subscription info`
  String get subscriptionInfo {
    return Intl.message(
      'Subscription info',
      name: 'subscriptionInfo',
      desc: '',
      args: [],
    );
  }

  /// `NTP takes the time from an NTP server instead of the system clock.`
  String get ntpStatusDesc {
    return Intl.message(
      'NTP takes the time from an NTP server instead of the system clock.',
      name: 'ntpStatusDesc',
      desc: '',
      args: [],
    );
  }

  /// `Server`
  String get server {
    return Intl.message('Server', name: 'server', desc: '', args: []);
  }

  /// `Sync interval (minutes)`
  String get ntpInterval {
    return Intl.message(
      'Sync interval (minutes)',
      name: 'ntpInterval',
      desc: '',
      args: [],
    );
  }

  /// `Dialer proxy`
  String get dialerProxy {
    return Intl.message(
      'Dialer proxy',
      name: 'dialerProxy',
      desc: '',
      args: [],
    );
  }

  /// `Dialer proxy is the outbound used to reach the NTP server.`
  String get dialerProxyDesc {
    return Intl.message(
      'Dialer proxy is the outbound used to reach the NTP server.',
      name: 'dialerProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Write to system`
  String get writeToSystem {
    return Intl.message(
      'Write to system',
      name: 'writeToSystem',
      desc: '',
      args: [],
    );
  }

  /// `Write to system also sets the system clock; Android ignores it.`
  String get writeToSystemDesc {
    return Intl.message(
      'Write to system also sets the system clock; Android ignores it.',
      name: 'writeToSystemDesc',
      desc: '',
      args: [],
    );
  }

  /// `Sniffer`
  String get sniffer {
    return Intl.message('Sniffer', name: 'sniffer', desc: '', args: []);
  }

  /// `The sniffer reads the domain from TLS, HTTP and QUIC traffic so rules can match it.`
  String get snifferStatusDesc {
    return Intl.message(
      'The sniffer reads the domain from TLS, HTTP and QUIC traffic so rules can match it.',
      name: 'snifferStatusDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override destination`
  String get overrideDestination {
    return Intl.message(
      'Override destination',
      name: 'overrideDestination',
      desc: '',
      args: [],
    );
  }

  /// `Override destination connects to the sniffed domain instead of the original address.`
  String get overrideDestinationDesc {
    return Intl.message(
      'Override destination connects to the sniffed domain instead of the original address.',
      name: 'overrideDestinationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Force DNS mapping`
  String get forceDnsMapping {
    return Intl.message(
      'Force DNS mapping',
      name: 'forceDnsMapping',
      desc: '',
      args: [],
    );
  }

  /// `Force DNS mapping also sniffs connections whose domain came from a DNS mapping.`
  String get forceDnsMappingDesc {
    return Intl.message(
      'Force DNS mapping also sniffs connections whose domain came from a DNS mapping.',
      name: 'forceDnsMappingDesc',
      desc: '',
      args: [],
    );
  }

  /// `Parse pure IP`
  String get parsePureIp {
    return Intl.message(
      'Parse pure IP',
      name: 'parsePureIp',
      desc: '',
      args: [],
    );
  }

  /// `Parse pure IP sniffs connections that carry only an IP address.`
  String get parsePureIpDesc {
    return Intl.message(
      'Parse pure IP sniffs connections that carry only an IP address.',
      name: 'parsePureIpDesc',
      desc: '',
      args: [],
    );
  }

  /// `Force domains`
  String get forceDomain {
    return Intl.message(
      'Force domains',
      name: 'forceDomain',
      desc: '',
      args: [],
    );
  }

  /// `Force domains are sniffed too; other connections that already have a domain are left alone.`
  String get forceDomainDesc {
    return Intl.message(
      'Force domains are sniffed too; other connections that already have a domain are left alone.',
      name: 'forceDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Skip domains`
  String get skipDomain {
    return Intl.message('Skip domains', name: 'skipDomain', desc: '', args: []);
  }

  /// `A sniffed domain on the Skip domains list is not used.`
  String get skipDomainDesc {
    return Intl.message(
      'A sniffed domain on the Skip domains list is not used.',
      name: 'skipDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Skip source addresses`
  String get skipSrcAddress {
    return Intl.message(
      'Skip source addresses',
      name: 'skipSrcAddress',
      desc: '',
      args: [],
    );
  }

  /// `Skip destination addresses`
  String get skipDstAddress {
    return Intl.message(
      'Skip destination addresses',
      name: 'skipDstAddress',
      desc: '',
      args: [],
    );
  }

  /// `Protocols`
  String get sniffProtocols {
    return Intl.message(
      'Protocols',
      name: 'sniffProtocols',
      desc: '',
      args: [],
    );
  }

  /// `Ports`
  String get ports {
    return Intl.message('Ports', name: 'ports', desc: '', args: []);
  }

  /// `Override entries`
  String get overrideEntries {
    return Intl.message(
      'Override entries',
      name: 'overrideEntries',
      desc: '',
      args: [],
    );
  }

  /// `Add override entry`
  String get addOverrideEntry {
    return Intl.message(
      'Add override entry',
      name: 'addOverrideEntry',
      desc: '',
      args: [],
    );
  }

  /// `Entries added here replace the DNS of every URL and file profile; anything not added keeps the profile's own setting. Custom profiles set their DNS in their content.`
  String get dnsOverrideDesc {
    return Intl.message(
      'Entries added here replace the DNS of every URL and file profile; anything not added keeps the profile\'s own setting. Custom profiles set their DNS in their content.',
      name: 'dnsOverrideDesc',
      desc: '',
      args: [],
    );
  }

  /// `settings`
  String get settingEntries {
    return Intl.message('settings', name: 'settingEntries', desc: '', args: []);
  }

  /// `Add setting`
  String get addSettingEntry {
    return Intl.message(
      'Add setting',
      name: 'addSettingEntry',
      desc: '',
      args: [],
    );
  }

  /// `Applies to this profile only; anything not added uses its default.`
  String get profileSettingsDesc {
    return Intl.message(
      'Applies to this profile only; anything not added uses its default.',
      name: 'profileSettingsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Health check`
  String get healthCheck {
    return Intl.message(
      'Health check',
      name: 'healthCheck',
      desc: '',
      args: [],
    );
  }

  /// `Discard the changes?`
  String get discardChanges {
    return Intl.message(
      'Discard the changes?',
      name: 'discardChanges',
      desc: '',
      args: [],
    );
  }

  /// `Quick edit`
  String get quickEdit {
    return Intl.message('Quick edit', name: 'quickEdit', desc: '', args: []);
  }

  /// `Status`
  String get status {
    return Intl.message('Status', name: 'status', desc: '', args: []);
  }

  /// `With DNS off, the system DNS is used.`
  String get statusDesc {
    return Intl.message(
      'With DNS off, the system DNS is used.',
      name: 'statusDesc',
      desc: '',
      args: [],
    );
  }

  /// `Respect rules`
  String get respectRules {
    return Intl.message(
      'Respect rules',
      name: 'respectRules',
      desc: '',
      args: [],
    );
  }

  /// `Respect rules routes DNS connections by the rules and needs a Proxy Server Nameserver.`
  String get respectRulesDesc {
    return Intl.message(
      'Respect rules routes DNS connections by the rules and needs a Proxy Server Nameserver.',
      name: 'respectRulesDesc',
      desc: '',
      args: [],
    );
  }

  /// `DNS mode`
  String get dnsMode {
    return Intl.message('DNS mode', name: 'dnsMode', desc: '', args: []);
  }

  /// `Fake-IP range`
  String get fakeipRange {
    return Intl.message(
      'Fake-IP range',
      name: 'fakeipRange',
      desc: '',
      args: [],
    );
  }

  /// `Fake-IP filter`
  String get fakeipFilter {
    return Intl.message(
      'Fake-IP filter',
      name: 'fakeipFilter',
      desc: '',
      args: [],
    );
  }

  /// `Use hosts`
  String get useHosts {
    return Intl.message('Use hosts', name: 'useHosts', desc: '', args: []);
  }

  /// `Use system hosts`
  String get useSystemHosts {
    return Intl.message(
      'Use system hosts',
      name: 'useSystemHosts',
      desc: '',
      args: [],
    );
  }

  /// `Fallback filter`
  String get fallbackFilter {
    return Intl.message(
      'Fallback filter',
      name: 'fallbackFilter',
      desc: '',
      args: [],
    );
  }

  /// `Domain`
  String get domain {
    return Intl.message('Domain', name: 'domain', desc: '', args: []);
  }

  /// `Listen routing mark`
  String get listenRoutingMark {
    return Intl.message(
      'Listen routing mark',
      name: 'listenRoutingMark',
      desc: '',
      args: [],
    );
  }

  /// `Listen routing mark works only on Linux.`
  String get listenRoutingMarkDesc {
    return Intl.message(
      'Listen routing mark works only on Linux.',
      name: 'listenRoutingMarkDesc',
      desc: '',
      args: [],
    );
  }

  /// `IPv6 timeout (ms)`
  String get ipv6Timeout {
    return Intl.message(
      'IPv6 timeout (ms)',
      name: 'ipv6Timeout',
      desc: '',
      args: [],
    );
  }

  /// `Cache algorithm`
  String get cacheAlgorithm {
    return Intl.message(
      'Cache algorithm',
      name: 'cacheAlgorithm',
      desc: '',
      args: [],
    );
  }

  /// `Cache size`
  String get cacheMaxSize {
    return Intl.message('Cache size', name: 'cacheMaxSize', desc: '', args: []);
  }

  /// `Fake-IP range (IPv6)`
  String get fakeipRange6 {
    return Intl.message(
      'Fake-IP range (IPv6)',
      name: 'fakeipRange6',
      desc: '',
      args: [],
    );
  }

  /// `Fake-IP filter mode`
  String get fakeipFilterMode {
    return Intl.message(
      'Fake-IP filter mode',
      name: 'fakeipFilterMode',
      desc: '',
      args: [],
    );
  }

  /// `In Fake-IP filter mode, blacklist excludes matches, whitelist fakes only matches, and rule matches as rules.`
  String get fakeipFilterModeDesc {
    return Intl.message(
      'In Fake-IP filter mode, blacklist excludes matches, whitelist fakes only matches, and rule matches as rules.',
      name: 'fakeipFilterModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Fake-IP TTL`
  String get fakeipTtl {
    return Intl.message('Fake-IP TTL', name: 'fakeipTtl', desc: '', args: []);
  }

  /// `Reset`
  String get reset {
    return Intl.message('Reset', name: 'reset', desc: '', args: []);
  }

  /// `Show/Hide`
  String get actionView {
    return Intl.message('Show/Hide', name: 'actionView', desc: '', args: []);
  }

  /// `Start/Stop`
  String get actionStart {
    return Intl.message('Start/Stop', name: 'actionStart', desc: '', args: []);
  }

  /// `Switch mode`
  String get actionMode {
    return Intl.message('Switch mode', name: 'actionMode', desc: '', args: []);
  }

  /// `System proxy`
  String get actionProxy {
    return Intl.message(
      'System proxy',
      name: 'actionProxy',
      desc: '',
      args: [],
    );
  }

  /// `TUN`
  String get actionTun {
    return Intl.message('TUN', name: 'actionTun', desc: '', args: []);
  }

  /// `Rule mode`
  String get actionRuleMode {
    return Intl.message(
      'Rule mode',
      name: 'actionRuleMode',
      desc: '',
      args: [],
    );
  }

  /// `Global mode`
  String get actionGlobalMode {
    return Intl.message(
      'Global mode',
      name: 'actionGlobalMode',
      desc: '',
      args: [],
    );
  }

  /// `Direct mode`
  String get actionDirectMode {
    return Intl.message(
      'Direct mode',
      name: 'actionDirectMode',
      desc: '',
      args: [],
    );
  }

  /// `Test all delays`
  String get actionDelayTest {
    return Intl.message(
      'Test all delays',
      name: 'actionDelayTest',
      desc: '',
      args: [],
    );
  }

  /// `Update profiles`
  String get actionUpdateProfiles {
    return Intl.message(
      'Update profiles',
      name: 'actionUpdateProfiles',
      desc: '',
      args: [],
    );
  }

  /// `Disclaimer`
  String get disclaimer {
    return Intl.message('Disclaimer', name: 'disclaimer', desc: '', args: []);
  }

  /// `This statement applies to ZolNit ("the Software"). Please read it together with the ZolNit Terms of Service and Privacy Policy, which govern the ZolNit service.`
  String get disclaimerDesc {
    return Intl.message(
      'This statement applies to ZolNit ("the Software"). Please read it together with the ZolNit Terms of Service and Privacy Policy, which govern the ZolNit service.',
      name: 'disclaimerDesc',
      desc: '',
      args: [],
    );
  }

  /// `Nature of the software`
  String get disclaimerSoftwareTitle {
    return Intl.message(
      'Nature of the software',
      name: 'disclaimerSoftwareTitle',
      desc: '',
      args: [],
    );
  }

  /// `The Software is an open-source network proxy client built on the Clash.Meta (mihomo) core. It only provides local tooling such as configuration management, rule-based routing, and traffic forwarding.`
  String get disclaimerSoftwareContent {
    return Intl.message(
      'The Software is an open-source network proxy client built on the Clash.Meta (mihomo) core. It only provides local tooling such as configuration management, rule-based routing, and traffic forwarding.',
      name: 'disclaimerSoftwareContent',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit accounts, subscriptions, and connection services are provided by the ZolNit service operator under the ZolNit Terms of Service and Privacy Policy. The Software itself, as an open-source client, does not provide any proxy server, node, or subscription, and has no partnership, agency, or guarantee relationship with the provider of any other such service you import.`
  String get disclaimerNoServiceStatement {
    return Intl.message(
      'ZolNit accounts, subscriptions, and connection services are provided by the ZolNit service operator under the ZolNit Terms of Service and Privacy Policy. The Software itself, as an open-source client, does not provide any proxy server, node, or subscription, and has no partnership, agency, or guarantee relationship with the provider of any other such service you import.',
      name: 'disclaimerNoServiceStatement',
      desc: '',
      args: [],
    );
  }

  /// `Restrictions on use`
  String get disclaimerUsageTitle {
    return Intl.message(
      'Restrictions on use',
      name: 'disclaimerUsageTitle',
      desc: '',
      args: [],
    );
  }

  /// `Use of the ZolNit service is governed by the ZolNit Terms of Service, including its rules on account and subscription sharing, resale, and abuse.\n\nUsing the Software for anything that violates the laws and regulations of your country or region is strictly prohibited, including but not limited to bypassing lawfully imposed network access restrictions, spreading illegal content, launching network attacks, or infringing the lawful rights of others.`
  String get disclaimerUsageContent {
    return Intl.message(
      'Use of the ZolNit service is governed by the ZolNit Terms of Service, including its rules on account and subscription sharing, resale, and abuse.\n\nUsing the Software for anything that violates the laws and regulations of your country or region is strictly prohibited, including but not limited to bypassing lawfully imposed network access restrictions, spreading illegal content, launching network attacks, or infringing the lawful rights of others.',
      name: 'disclaimerUsageContent',
      desc: '',
      args: [],
    );
  }

  /// `Your responsibility`
  String get disclaimerResponsibilityTitle {
    return Intl.message(
      'Your responsibility',
      name: 'disclaimerResponsibilityTitle',
      desc: '',
      args: [],
    );
  }

  /// `You are responsible for making sure that using the Software is lawful where you live, and you alone bear the legal responsibility for everything you do with it and its consequences.\n\nThe subscriptions, nodes, and configurations you import are your own choice. Whether their source is lawful, their content is safe, and their service is reliable is a matter between you and their providers.`
  String get disclaimerResponsibilityContent {
    return Intl.message(
      'You are responsible for making sure that using the Software is lawful where you live, and you alone bear the legal responsibility for everything you do with it and its consequences.\n\nThe subscriptions, nodes, and configurations you import are your own choice. Whether their source is lawful, their content is safe, and their service is reliable is a matter between you and their providers.',
      name: 'disclaimerResponsibilityContent',
      desc: '',
      args: [],
    );
  }

  /// `Third-party content`
  String get disclaimerThirdPartyTitle {
    return Intl.message(
      'Third-party content',
      name: 'disclaimerThirdPartyTitle',
      desc: '',
      args: [],
    );
  }

  /// `Subscription links, configuration files, rule sets, scripts, external resources, and external links are all provided by third parties. The developers cannot and do not review or guarantee their legality, accuracy, security, or availability.\n\nAny data leak, financial loss, account ban, or other loss caused by third-party content is to be settled between you and the third party; the developers bear no responsibility for it.`
  String get disclaimerThirdPartyContent {
    return Intl.message(
      'Subscription links, configuration files, rule sets, scripts, external resources, and external links are all provided by third parties. The developers cannot and do not review or guarantee their legality, accuracy, security, or availability.\n\nAny data leak, financial loss, account ban, or other loss caused by third-party content is to be settled between you and the third party; the developers bear no responsibility for it.',
      name: 'disclaimerThirdPartyContent',
      desc: '',
      args: [],
    );
  }

  /// `No warranty`
  String get disclaimerWarrantyTitle {
    return Intl.message(
      'No warranty',
      name: 'disclaimerWarrantyTitle',
      desc: '',
      args: [],
    );
  }

  /// `The Software is provided "as is" and "as available", without warranty of any kind, express or implied, including but not limited to warranties of merchantability, fitness for a particular purpose, non-infringement, uninterrupted availability, freedom from errors, or freedom from security vulnerabilities.\n\nThe developers do not guarantee that the Software will meet your needs or that it will run without interruption or error.`
  String get disclaimerWarrantyContent {
    return Intl.message(
      'The Software is provided "as is" and "as available", without warranty of any kind, express or implied, including but not limited to warranties of merchantability, fitness for a particular purpose, non-infringement, uninterrupted availability, freedom from errors, or freedom from security vulnerabilities.\n\nThe developers do not guarantee that the Software will meet your needs or that it will run without interruption or error.',
      name: 'disclaimerWarrantyContent',
      desc: '',
      args: [],
    );
  }

  /// `Limitation of liability`
  String get disclaimerLiabilityTitle {
    return Intl.message(
      'Limitation of liability',
      name: 'disclaimerLiabilityTitle',
      desc: '',
      args: [],
    );
  }

  /// `To the maximum extent permitted by applicable law, neither the developers nor any contributor shall be liable for any direct, indirect, incidental, special, punitive, or consequential damages arising from the use of or inability to use the Software, including but not limited to data loss, device damage, network failures, business interruption, lost profits, or any resulting legal dispute, even if advised of the possibility of such damages.`
  String get disclaimerLiabilityContent {
    return Intl.message(
      'To the maximum extent permitted by applicable law, neither the developers nor any contributor shall be liable for any direct, indirect, incidental, special, punitive, or consequential damages arising from the use of or inability to use the Software, including but not limited to data loss, device damage, network failures, business interruption, lost profits, or any resulting legal dispute, even if advised of the possibility of such damages.',
      name: 'disclaimerLiabilityContent',
      desc: '',
      args: [],
    );
  }

  /// `Data collection and privacy`
  String get disclaimerPrivacyTitle {
    return Intl.message(
      'Data collection and privacy',
      name: 'disclaimerPrivacyTitle',
      desc: '',
      args: [],
    );
  }

  /// `The Software keeps your configuration content and local logs on your device. When you use a ZolNit account or the ZolNit service, ZolNit processes account, order, usage, and connection information as described in the ZolNit Privacy Policy; it does not promise zero logs or complete anonymity.\n\nThe Software only reaches the network when you use a feature that needs it, such as fetching the subscription URL you provided when updating a profile, or contacting GitHub when checking for updates.\n\nThe Software includes no analytics or crash reporting service on any platform.`
  String get disclaimerPrivacyContent {
    return Intl.message(
      'The Software keeps your configuration content and local logs on your device. When you use a ZolNit account or the ZolNit service, ZolNit processes account, order, usage, and connection information as described in the ZolNit Privacy Policy; it does not promise zero logs or complete anonymity.\n\nThe Software only reaches the network when you use a feature that needs it, such as fetching the subscription URL you provided when updating a profile, or contacting GitHub when checking for updates.\n\nThe Software includes no analytics or crash reporting service on any platform.',
      name: 'disclaimerPrivacyContent',
      desc: '',
      args: [],
    );
  }

  /// `Open-source license`
  String get disclaimerLicenseTitle {
    return Intl.message(
      'Open-source license',
      name: 'disclaimerLicenseTitle',
      desc: '',
      args: [],
    );
  }

  /// `The Software is open source under the GPL-3.0 license. You may use, modify, and distribute it freely as long as you comply with that license, which requires derivative works to be released under GPL-3.0 as well and the original copyright notices to be kept.\n\nThird-party components in the Software, including the Clash.Meta core, follow their own licenses. The original authors are not responsible for any issue arising from modified or redistributed versions.`
  String get disclaimerLicenseContent {
    return Intl.message(
      'The Software is open source under the GPL-3.0 license. You may use, modify, and distribute it freely as long as you comply with that license, which requires derivative works to be released under GPL-3.0 as well and the original copyright notices to be kept.\n\nThird-party components in the Software, including the Clash.Meta core, follow their own licenses. The original authors are not responsible for any issue arising from modified or redistributed versions.',
      name: 'disclaimerLicenseContent',
      desc: '',
      args: [],
    );
  }

  /// `Changes to this statement`
  String get disclaimerChangesTitle {
    return Intl.message(
      'Changes to this statement',
      name: 'disclaimerChangesTitle',
      desc: '',
      args: [],
    );
  }

  /// `The developers may revise this statement with any release, and the revision takes effect when that release is published. Continuing to use the Software after updating means you accept the revised statement.`
  String get disclaimerChangesContent {
    return Intl.message(
      'The developers may revise this statement with any release, and the revision takes effect when that release is published. Continuing to use the Software after updating means you accept the revised statement.',
      name: 'disclaimerChangesContent',
      desc: '',
      args: [],
    );
  }

  /// `Acceptance`
  String get disclaimerAcceptTitle {
    return Intl.message(
      'Acceptance',
      name: 'disclaimerAcceptTitle',
      desc: '',
      args: [],
    );
  }

  /// `By installing, copying, or using the Software, you are deemed to have read and agreed to this entire statement. If you disagree with any of its terms, stop using and uninstall the Software immediately.`
  String get disclaimerAcceptContent {
    return Intl.message(
      'By installing, copying, or using the Software, you are deemed to have read and agreed to this entire statement. If you disagree with any of its terms, stop using and uninstall the Software immediately.',
      name: 'disclaimerAcceptContent',
      desc: '',
      args: [],
    );
  }

  /// `Restate the statement`
  String get disclaimerRestateTitle {
    return Intl.message(
      'Restate the statement',
      name: 'disclaimerRestateTitle',
      desc: '',
      args: [],
    );
  }

  /// `To confirm you understand, enter the following statement in full in the field below:`
  String get disclaimerRestateTip {
    return Intl.message(
      'To confirm you understand, enter the following statement in full in the field below:',
      name: 'disclaimerRestateTip',
      desc: '',
      args: [],
    );
  }

  /// `Enter the statement above`
  String get disclaimerRestateHint {
    return Intl.message(
      'Enter the statement above',
      name: 'disclaimerRestateHint',
      desc: '',
      args: [],
    );
  }

  /// `Does not match the statement`
  String get disclaimerRestateMismatch {
    return Intl.message(
      'Does not match the statement',
      name: 'disclaimerRestateMismatch',
      desc: '',
      args: [],
    );
  }

  /// `Confirm the statement`
  String get disclaimerAcknowledgeTitle {
    return Intl.message(
      'Confirm the statement',
      name: 'disclaimerAcknowledgeTitle',
      desc: '',
      args: [],
    );
  }

  /// `To confirm you understand, read the following statement and check the box below:`
  String get disclaimerAcknowledgeTip {
    return Intl.message(
      'To confirm you understand, read the following statement and check the box below:',
      name: 'disclaimerAcknowledgeTip',
      desc: '',
      args: [],
    );
  }

  /// `I have read and understand this statement`
  String get disclaimerAcknowledgeLabel {
    return Intl.message(
      'I have read and understand this statement',
      name: 'disclaimerAcknowledgeLabel',
      desc: '',
      args: [],
    );
  }

  /// `Agree`
  String get agree {
    return Intl.message('Agree', name: 'agree', desc: '', args: []);
  }

  /// `Hotkey management`
  String get hotkeyManagement {
    return Intl.message(
      'Hotkey management',
      name: 'hotkeyManagement',
      desc: '',
      args: [],
    );
  }

  /// `Global hotkeys work even while the window is hidden. Tap an action to record its key combination.`
  String get hotkeyDesc {
    return Intl.message(
      'Global hotkeys work even while the window is hidden. Tap an action to record its key combination.',
      name: 'hotkeyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Not set`
  String get hotkeyNotSet {
    return Intl.message('Not set', name: 'hotkeyNotSet', desc: '', args: []);
  }

  /// `Press a key combination`
  String get pressKeyboard {
    return Intl.message(
      'Press a key combination',
      name: 'pressKeyboard',
      desc: '',
      args: [],
    );
  }

  /// `Include at least one of {modifiers}`
  String hotkeyNeedsModifier(Object modifiers) {
    return Intl.message(
      'Include at least one of $modifiers',
      name: 'hotkeyNeedsModifier',
      desc: '',
      args: [modifiers],
    );
  }

  /// `Already used by “{action}”. Saving moves it here.`
  String hotkeyConflictWith(Object action) {
    return Intl.message(
      'Already used by “$action”. Saving moves it here.',
      name: 'hotkeyConflictWith',
      desc: '',
      args: [action],
    );
  }

  /// `Not registered, it may be taken by another app`
  String get hotkeyUnavailable {
    return Intl.message(
      'Not registered, it may be taken by another app',
      name: 'hotkeyUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Remove`
  String get remove {
    return Intl.message('Remove', name: 'remove', desc: '', args: []);
  }

  /// `No network`
  String get noNetwork {
    return Intl.message('No network', name: 'noNetwork', desc: '', args: []);
  }

  /// `With IPv6 on, the VPN allows IPv6 inbound.`
  String get ipv6InboundDesc {
    return Intl.message(
      'With IPv6 on, the VPN allows IPv6 inbound.',
      name: 'ipv6InboundDesc',
      desc: '',
      args: [],
    );
  }

  /// `Export logs`
  String get exportLogs {
    return Intl.message('Export logs', name: 'exportLogs', desc: '', args: []);
  }

  /// `Export successful`
  String get exportSuccess {
    return Intl.message(
      'Export successful',
      name: 'exportSuccess',
      desc: '',
      args: [],
    );
  }

  /// `Icon style`
  String get iconStyle {
    return Intl.message('Icon style', name: 'iconStyle', desc: '', args: []);
  }

  /// `Filled`
  String get iconStyleFilled {
    return Intl.message('Filled', name: 'iconStyleFilled', desc: '', args: []);
  }

  /// `Plain`
  String get iconStylePlain {
    return Intl.message('Plain', name: 'iconStylePlain', desc: '', args: []);
  }

  /// `Hidden`
  String get iconStyleHidden {
    return Intl.message('Hidden', name: 'iconStyleHidden', desc: '', args: []);
  }

  /// `Filter`
  String get filter {
    return Intl.message('Filter', name: 'filter', desc: '', args: []);
  }

  /// `Hide timed-out proxies`
  String get hideTimeoutProxies {
    return Intl.message(
      'Hide timed-out proxies',
      name: 'hideTimeoutProxies',
      desc: '',
      args: [],
    );
  }

  /// `Leave out proxies whose last delay test timed out`
  String get hideTimeoutProxiesDesc {
    return Intl.message(
      'Leave out proxies whose last delay test timed out',
      name: 'hideTimeoutProxiesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Stack mode`
  String get stackMode {
    return Intl.message('Stack mode', name: 'stackMode', desc: '', args: []);
  }

  /// `Network`
  String get network {
    return Intl.message('Network', name: 'network', desc: '', args: []);
  }

  /// `Bypass domains`
  String get bypassDomain {
    return Intl.message(
      'Bypass domains',
      name: 'bypassDomain',
      desc: '',
      args: [],
    );
  }

  /// `Bypass domains apply only while the system proxy is on.`
  String get bypassDomainDesc {
    return Intl.message(
      'Bypass domains apply only while the system proxy is on.',
      name: 'bypassDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to reset?`
  String get resetTip {
    return Intl.message(
      'Are you sure you want to reset?',
      name: 'resetTip',
      desc: '',
      args: [],
    );
  }

  /// `Icon`
  String get icon {
    return Intl.message('Icon', name: 'icon', desc: '', args: []);
  }

  /// `No data`
  String get noData {
    return Intl.message('No data', name: 'noData', desc: '', args: []);
  }

  /// `Font family`
  String get fontFamily {
    return Intl.message('Font family', name: 'fontFamily', desc: '', args: []);
  }

  /// `Installed fonts`
  String get installedFonts {
    return Intl.message(
      'Installed fonts',
      name: 'installedFonts',
      desc: '',
      args: [],
    );
  }

  /// `Toggle`
  String get toggle {
    return Intl.message('Toggle', name: 'toggle', desc: '', args: []);
  }

  /// `System`
  String get system {
    return Intl.message('System', name: 'system', desc: '', args: []);
  }

  /// `Route addresses`
  String get routeAddress {
    return Intl.message(
      'Route addresses',
      name: 'routeAddress',
      desc: '',
      args: [],
    );
  }

  /// `Outbound interface`
  String get interfaceNameMode {
    return Intl.message(
      'Outbound interface',
      name: 'interfaceNameMode',
      desc: '',
      args: [],
    );
  }

  /// `Clear`
  String get interfaceNameModeClear {
    return Intl.message(
      'Clear',
      name: 'interfaceNameModeClear',
      desc: '',
      args: [],
    );
  }

  /// `Follow config`
  String get interfaceNameModeFollow {
    return Intl.message(
      'Follow config',
      name: 'interfaceNameModeFollow',
      desc: '',
      args: [],
    );
  }

  /// `Custom`
  String get interfaceNameModeCustom {
    return Intl.message(
      'Custom',
      name: 'interfaceNameModeCustom',
      desc: '',
      args: [],
    );
  }

  /// `Interface name`
  String get interfaceName {
    return Intl.message(
      'Interface name',
      name: 'interfaceName',
      desc: '',
      args: [],
    );
  }

  /// `Interface name is the network interface outbound connections use.`
  String get interfaceNameDesc {
    return Intl.message(
      'Interface name is the network interface outbound connections use.',
      name: 'interfaceNameDesc',
      desc: '',
      args: [],
    );
  }

  /// `Copy environment variables`
  String get copyEnvVar {
    return Intl.message(
      'Copy environment variables',
      name: 'copyEnvVar',
      desc: '',
      args: [],
    );
  }

  /// `Memory info`
  String get memoryInfo {
    return Intl.message('Memory info', name: 'memoryInfo', desc: '', args: []);
  }

  /// `Total`
  String get total {
    return Intl.message('Total', name: 'total', desc: '', args: []);
  }

  /// `Release memory`
  String get releaseMemory {
    return Intl.message(
      'Release memory',
      name: 'releaseMemory',
      desc: '',
      args: [],
    );
  }

  /// `Heap in use`
  String get memoryCoreHeapInuse {
    return Intl.message(
      'Heap in use',
      name: 'memoryCoreHeapInuse',
      desc: '',
      args: [],
    );
  }

  /// `Heap idle`
  String get memoryCoreHeapIdle {
    return Intl.message(
      'Heap idle',
      name: 'memoryCoreHeapIdle',
      desc: '',
      args: [],
    );
  }

  /// `Goroutine stacks`
  String get memoryCoreStack {
    return Intl.message(
      'Goroutine stacks',
      name: 'memoryCoreStack',
      desc: '',
      args: [],
    );
  }

  /// `Runtime overhead`
  String get memoryCoreRuntime {
    return Intl.message(
      'Runtime overhead',
      name: 'memoryCoreRuntime',
      desc: '',
      args: [],
    );
  }

  /// `Core is not running`
  String get memoryCoreNotRunning {
    return Intl.message(
      'Core is not running',
      name: 'memoryCoreNotRunning',
      desc: '',
      args: [],
    );
  }

  /// `Resident memory`
  String get memoryAppResident {
    return Intl.message(
      'Resident memory',
      name: 'memoryAppResident',
      desc: '',
      args: [],
    );
  }

  /// `App & shared`
  String get memoryAppShared {
    return Intl.message(
      'App & shared',
      name: 'memoryAppShared',
      desc: '',
      args: [],
    );
  }

  /// `Estimated from process resident memory; it may differ from what the system reports.`
  String get memoryEstimateDesc {
    return Intl.message(
      'Estimated from process resident memory; it may differ from what the system reports.',
      name: 'memoryEstimateDesc',
      desc: '',
      args: [],
    );
  }

  /// `The Core runs inside the app process. Its share is estimated from runtime stats, and the rest counts as app and shared memory.`
  String get memoryEstimateSharedDesc {
    return Intl.message(
      'The Core runs inside the app process. Its share is estimated from runtime stats, and the rest counts as app and shared memory.',
      name: 'memoryEstimateSharedDesc',
      desc: '',
      args: [],
    );
  }

  /// `Memory released`
  String get memoryReleased {
    return Intl.message(
      'Memory released',
      name: 'memoryReleased',
      desc: '',
      args: [],
    );
  }

  /// `Released {size}`
  String memoryReleasedSize(Object size) {
    return Intl.message(
      'Released $size',
      name: 'memoryReleasedSize',
      desc: '',
      args: [size],
    );
  }

  /// `Failed to release memory`
  String get releaseMemoryFailed {
    return Intl.message(
      'Failed to release memory',
      name: 'releaseMemoryFailed',
      desc: '',
      args: [],
    );
  }

  /// `Cancel`
  String get cancel {
    return Intl.message('Cancel', name: 'cancel', desc: '', args: []);
  }

  /// `The file has been modified. Save the changes?`
  String get fileIsUpdate {
    return Intl.message(
      'The file has been modified. Save the changes?',
      name: 'fileIsUpdate',
      desc: '',
      args: [],
    );
  }

  /// `The profile has been modified. Turn off auto update?`
  String get profileHasUpdate {
    return Intl.message(
      'The profile has been modified. Turn off auto update?',
      name: 'profileHasUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Cache the changes?`
  String get hasCacheChange {
    return Intl.message(
      'Cache the changes?',
      name: 'hasCacheChange',
      desc: '',
      args: [],
    );
  }

  /// `Copied successfully`
  String get copySuccess {
    return Intl.message(
      'Copied successfully',
      name: 'copySuccess',
      desc: '',
      args: [],
    );
  }

  /// `Copy link`
  String get copyLink {
    return Intl.message('Copy link', name: 'copyLink', desc: '', args: []);
  }

  /// `Export file`
  String get exportFile {
    return Intl.message('Export file', name: 'exportFile', desc: '', args: []);
  }

  /// `The cache is corrupted. Clear it?`
  String get cacheCorrupt {
    return Intl.message(
      'The cache is corrupted. Clear it?',
      name: 'cacheCorrupt',
      desc: '',
      args: [],
    );
  }

  /// `Relies on a third-party API; for reference only`
  String get detectionTip {
    return Intl.message(
      'Relies on a third-party API; for reference only',
      name: 'detectionTip',
      desc: '',
      args: [],
    );
  }

  /// `Listen`
  String get listen {
    return Intl.message('Listen', name: 'listen', desc: '', args: []);
  }

  /// `Undo`
  String get undo {
    return Intl.message('Undo', name: 'undo', desc: '', args: []);
  }

  /// `Redo`
  String get redo {
    return Intl.message('Redo', name: 'redo', desc: '', args: []);
  }

  /// `Word wrap`
  String get lineWrap {
    return Intl.message('Word wrap', name: 'lineWrap', desc: '', args: []);
  }

  /// `None`
  String get none {
    return Intl.message('None', name: 'none', desc: '', args: []);
  }

  /// `Advanced configuration`
  String get advancedConfig {
    return Intl.message(
      'Advanced configuration',
      name: 'advancedConfig',
      desc: '',
      args: [],
    );
  }

  /// `Advanced configuration holds network, DNS, added rules, and scripts.`
  String get advancedConfigDesc {
    return Intl.message(
      'Advanced configuration holds network, DNS, added rules, and scripts.',
      name: 'advancedConfigDesc',
      desc: '',
      args: [],
    );
  }

  /// `Add rule`
  String get addRule {
    return Intl.message('Add rule', name: 'addRule', desc: '', args: []);
  }

  /// `Content`
  String get content {
    return Intl.message('Content', name: 'content', desc: '', args: []);
  }

  /// `Rule target`
  String get ruleTarget {
    return Intl.message('Rule target', name: 'ruleTarget', desc: '', args: []);
  }

  /// `MATCH-TARGET`
  String get matchTarget {
    return Intl.message(
      'MATCH-TARGET',
      name: 'matchTarget',
      desc: '',
      args: [],
    );
  }

  /// `Follow profile`
  String get followProfile {
    return Intl.message(
      'Follow profile',
      name: 'followProfile',
      desc: '',
      args: [],
    );
  }

  /// `Source IP`
  String get sourceIp {
    return Intl.message('Source IP', name: 'sourceIp', desc: '', args: []);
  }

  /// `Don't resolve IP`
  String get noResolve {
    return Intl.message(
      'Don\'t resolve IP',
      name: 'noResolve',
      desc: '',
      args: [],
    );
  }

  /// `Save the changes?`
  String get saveChanges {
    return Intl.message(
      'Save the changes?',
      name: 'saveChanges',
      desc: '',
      args: [],
    );
  }

  /// `Can't save`
  String get cannotSave {
    return Intl.message('Can\'t save', name: 'cannotSave', desc: '', args: []);
  }

  /// `Bottom bar`
  String get navigationBarStyle {
    return Intl.message(
      'Bottom bar',
      name: 'navigationBarStyle',
      desc: '',
      args: [],
    );
  }

  /// `Floating`
  String get floating {
    return Intl.message('Floating', name: 'floating', desc: '', args: []);
  }

  /// `Docked`
  String get docked {
    return Intl.message('Docked', name: 'docked', desc: '', args: []);
  }

  /// `Slide`
  String get slide {
    return Intl.message('Slide', name: 'slide', desc: '', args: []);
  }

  /// `Fade`
  String get fade {
    return Intl.message('Fade', name: 'fade', desc: '', args: []);
  }

  /// `Pure black`
  String get pureBlack {
    return Intl.message('Pure black', name: 'pureBlack', desc: '', args: []);
  }

  /// `Custom color`
  String get customColor {
    return Intl.message(
      'Custom color',
      name: 'customColor',
      desc: '',
      args: [],
    );
  }

  /// `Color style`
  String get colorStyle {
    return Intl.message('Color style', name: 'colorStyle', desc: '', args: []);
  }

  /// `Grid`
  String get grid {
    return Intl.message('Grid', name: 'grid', desc: '', args: []);
  }

  /// `Spectrum`
  String get spectrum {
    return Intl.message('Spectrum', name: 'spectrum', desc: '', args: []);
  }

  /// `Sliders`
  String get sliders {
    return Intl.message('Sliders', name: 'sliders', desc: '', args: []);
  }

  /// `Hue`
  String get hue {
    return Intl.message('Hue', name: 'hue', desc: '', args: []);
  }

  /// `Saturation`
  String get saturation {
    return Intl.message('Saturation', name: 'saturation', desc: '', args: []);
  }

  /// `Brightness`
  String get brightness {
    return Intl.message('Brightness', name: 'brightness', desc: '', args: []);
  }

  /// `Hex`
  String get hex {
    return Intl.message('Hex', name: 'hex', desc: '', args: []);
  }

  /// `Monochrome`
  String get monochromeScheme {
    return Intl.message(
      'Monochrome',
      name: 'monochromeScheme',
      desc: '',
      args: [],
    );
  }

  /// `Vivid`
  String get vividStyle {
    return Intl.message('Vivid', name: 'vividStyle', desc: '', args: []);
  }

  /// `Tinted`
  String get tintedStyle {
    return Intl.message('Tinted', name: 'tintedStyle', desc: '', args: []);
  }

  /// `Soft`
  String get softStyle {
    return Intl.message('Soft', name: 'softStyle', desc: '', args: []);
  }

  /// `Developer mode`
  String get developerMode {
    return Intl.message(
      'Developer mode',
      name: 'developerMode',
      desc: '',
      args: [],
    );
  }

  /// `Developer mode is enabled.`
  String get developerModeEnableTip {
    return Intl.message(
      'Developer mode is enabled.',
      name: 'developerModeEnableTip',
      desc: '',
      args: [],
    );
  }

  /// `Message test`
  String get messageTest {
    return Intl.message(
      'Message test',
      name: 'messageTest',
      desc: '',
      args: [],
    );
  }

  /// `This is a message.`
  String get messageTestTip {
    return Intl.message(
      'This is a message.',
      name: 'messageTestTip',
      desc: '',
      args: [],
    );
  }

  /// `Crash test`
  String get crashTest {
    return Intl.message('Crash test', name: 'crashTest', desc: '', args: []);
  }

  /// `Crash detected`
  String get crashDetected {
    return Intl.message(
      'Crash detected',
      name: 'crashDetected',
      desc: '',
      args: [],
    );
  }

  /// `The app failed to finish launching twice in a row. To break the loop, the profile {name} has been deselected and automatic setup was skipped. You can select it again at any time.`
  String crashDetectedTip(Object name) {
    return Intl.message(
      'The app failed to finish launching twice in a row. To break the loop, the profile $name has been deselected and automatic setup was skipped. You can select it again at any time.',
      name: 'crashDetectedTip',
      desc: '',
      args: [name],
    );
  }

  /// `Launch did not finish`
  String get launchInterrupted {
    return Intl.message(
      'Launch did not finish',
      name: 'launchInterrupted',
      desc: '',
      args: [],
    );
  }

  /// `The app exited unexpectedly while it was starting up last time. Automatic setup was skipped for this launch; you can start it manually to retry.`
  String get launchInterruptedTip {
    return Intl.message(
      'The app exited unexpectedly while it was starting up last time. Automatic setup was skipped for this launch; you can start it manually to retry.',
      name: 'launchInterruptedTip',
      desc: '',
      args: [],
    );
  }

  /// `Clear data`
  String get clearData {
    return Intl.message('Clear data', name: 'clearData', desc: '', args: []);
  }

  /// `Text scaling`
  String get textScale {
    return Intl.message('Text scaling', name: 'textScale', desc: '', args: []);
  }

  /// `Text in the app will look like this`
  String get textScalePreview {
    return Intl.message(
      'Text in the app will look like this',
      name: 'textScalePreview',
      desc: '',
      args: [],
    );
  }

  /// `Follow system`
  String get followSystem {
    return Intl.message(
      'Follow system',
      name: 'followSystem',
      desc: '',
      args: [],
    );
  }

  /// `Internet`
  String get internet {
    return Intl.message('Internet', name: 'internet', desc: '', args: []);
  }

  /// `System apps`
  String get systemApp {
    return Intl.message('System apps', name: 'systemApp', desc: '', args: []);
  }

  /// `No-network apps`
  String get noNetworkApp {
    return Intl.message(
      'No-network apps',
      name: 'noNetworkApp',
      desc: '',
      args: [],
    );
  }

  /// `Restore strategy`
  String get restoreStrategy {
    return Intl.message(
      'Restore strategy',
      name: 'restoreStrategy',
      desc: '',
      args: [],
    );
  }

  /// `Override`
  String get restoreStrategyOverride {
    return Intl.message(
      'Override',
      name: 'restoreStrategyOverride',
      desc: '',
      args: [],
    );
  }

  /// `Compatible`
  String get restoreStrategyCompatible {
    return Intl.message(
      'Compatible',
      name: 'restoreStrategyCompatible',
      desc: '',
      args: [],
    );
  }

  /// `Logs test`
  String get logsTest {
    return Intl.message('Logs test', name: 'logsTest', desc: '', args: []);
  }

  /// `{label} cannot be empty`
  String emptyTip(Object label) {
    return Intl.message(
      '$label cannot be empty',
      name: 'emptyTip',
      desc: '',
      args: [label],
    );
  }

  /// `{label} must be a URL`
  String urlTip(Object label) {
    return Intl.message(
      '$label must be a URL',
      name: 'urlTip',
      desc: '',
      args: [label],
    );
  }

  /// `Not a subscription link or a proxy share link`
  String get invalidLinkTip {
    return Intl.message(
      'Not a subscription link or a proxy share link',
      name: 'invalidLinkTip',
      desc: '',
      args: [],
    );
  }

  /// `{label} must be a number`
  String numberTip(Object label) {
    return Intl.message(
      '$label must be a number',
      name: 'numberTip',
      desc: '',
      args: [label],
    );
  }

  /// `{label} must be between {min} and {max}`
  String numberRangeTip(Object label, Object min, Object max) {
    return Intl.message(
      '$label must be between $min and $max',
      name: 'numberRangeTip',
      desc: '',
      args: [label, min, max],
    );
  }

  /// `Interval`
  String get interval {
    return Intl.message('Interval', name: 'interval', desc: '', args: []);
  }

  /// `{label} already exists`
  String existsTip(Object label) {
    return Intl.message(
      '$label already exists',
      name: 'existsTip',
      desc: '',
      args: [label],
    );
  }

  /// `{label} must be at most {max} characters`
  String maxLengthTip(Object label, Object max) {
    return Intl.message(
      '$label must be at most $max characters',
      name: 'maxLengthTip',
      desc: '',
      args: [label, max],
    );
  }

  /// `Single add`
  String get singleAdd {
    return Intl.message('Single add', name: 'singleAdd', desc: '', args: []);
  }

  /// `Batch add`
  String get batchAdd {
    return Intl.message('Batch add', name: 'batchAdd', desc: '', args: []);
  }

  /// `One item per line, or separated by commas`
  String get batchListInputTip {
    return Intl.message(
      'One item per line, or separated by commas',
      name: 'batchListInputTip',
      desc: '',
      args: [],
    );
  }

  /// `One entry per line: key, a space, then value`
  String get batchMapInputTip {
    return Intl.message(
      'One entry per line: key, a space, then value',
      name: 'batchMapInputTip',
      desc: '',
      args: [],
    );
  }

  /// `Single import`
  String get singleImport {
    return Intl.message(
      'Single import',
      name: 'singleImport',
      desc: '',
      args: [],
    );
  }

  /// `Batch import`
  String get batchImport {
    return Intl.message(
      'Batch import',
      name: 'batchImport',
      desc: '',
      args: [],
    );
  }

  /// `One URL per line`
  String get batchUrlInputTip {
    return Intl.message(
      'One URL per line',
      name: 'batchUrlInputTip',
      desc: '',
      args: [],
    );
  }

  /// `One link per line`
  String get batchLinkInputTip {
    return Intl.message(
      'One link per line',
      name: 'batchLinkInputTip',
      desc: '',
      args: [],
    );
  }

  /// `{count} to add, {skipped} skipped as existing`
  String batchPreviewTip(Object count, Object skipped) {
    return Intl.message(
      '$count to add, $skipped skipped as existing',
      name: 'batchPreviewTip',
      desc: '',
      args: [count, skipped],
    );
  }

  /// `Line {line}: {message}`
  String lineIssueTip(Object line, Object message) {
    return Intl.message(
      'Line $line: $message',
      name: 'lineIssueTip',
      desc: '',
      args: [line, message],
    );
  }

  /// `{label} must be a single item`
  String singleValueTip(Object label) {
    return Intl.message(
      '$label must be a single item',
      name: 'singleValueTip',
      desc: '',
      args: [label],
    );
  }

  /// `Are you sure you want to delete this {label}?`
  String deleteTip(Object label) {
    return Intl.message(
      'Are you sure you want to delete this $label?',
      name: 'deleteTip',
      desc: '',
      args: [label],
    );
  }

  /// `Are you sure you want to delete the selected {label}?`
  String deleteMultipTip(Object label) {
    return Intl.message(
      'Are you sure you want to delete the selected $label?',
      name: 'deleteMultipTip',
      desc: '',
      args: [label],
    );
  }

  /// `No {label} yet`
  String nullTip(Object label) {
    return Intl.message(
      'No $label yet',
      name: 'nullTip',
      desc: '',
      args: [label],
    );
  }

  /// `Script`
  String get script {
    return Intl.message('Script', name: 'script', desc: '', args: []);
  }

  /// `Color`
  String get color {
    return Intl.message('Color', name: 'color', desc: '', args: []);
  }

  /// `Unnamed`
  String get unnamed {
    return Intl.message('Unnamed', name: 'unnamed', desc: '', args: []);
  }

  /// `Please enter a script name`
  String get pleaseEnterScriptName {
    return Intl.message(
      'Please enter a script name',
      name: 'pleaseEnterScriptName',
      desc: '',
      args: [],
    );
  }

  /// `Mixed port`
  String get mixedPort {
    return Intl.message('Mixed port', name: 'mixedPort', desc: '', args: []);
  }

  /// `SOCKS port`
  String get socksPort {
    return Intl.message('SOCKS port', name: 'socksPort', desc: '', args: []);
  }

  /// `Redir port`
  String get redirPort {
    return Intl.message('Redir port', name: 'redirPort', desc: '', args: []);
  }

  /// `TProxy port`
  String get tproxyPort {
    return Intl.message('TProxy port', name: 'tproxyPort', desc: '', args: []);
  }

  /// `{label} must be between 1024 and 49151`
  String portTip(Object label) {
    return Intl.message(
      '$label must be between 1024 and 49151',
      name: 'portTip',
      desc: '',
      args: [label],
    );
  }

  /// `Please enter a different port`
  String get portConflictTip {
    return Intl.message(
      'Please enter a different port',
      name: 'portConflictTip',
      desc: '',
      args: [],
    );
  }

  /// `Import`
  String get import {
    return Intl.message('Import', name: 'import', desc: '', args: []);
  }

  /// `Import from file`
  String get importFile {
    return Intl.message(
      'Import from file',
      name: 'importFile',
      desc: '',
      args: [],
    );
  }

  /// `Import from URL`
  String get importUrl {
    return Intl.message(
      'Import from URL',
      name: 'importUrl',
      desc: '',
      args: [],
    );
  }

  /// `Start from scratch`
  String get startFromScratch {
    return Intl.message(
      'Start from scratch',
      name: 'startFromScratch',
      desc: '',
      args: [],
    );
  }

  /// `Auto-set system DNS`
  String get autoSetSystemDns {
    return Intl.message(
      'Auto-set system DNS',
      name: 'autoSetSystemDns',
      desc: '',
      args: [],
    );
  }

  /// `{label} details`
  String details(Object label) {
    return Intl.message(
      '$label details',
      name: 'details',
      desc: '',
      args: [label],
    );
  }

  /// `Creation time`
  String get creationTime {
    return Intl.message(
      'Creation time',
      name: 'creationTime',
      desc: '',
      args: [],
    );
  }

  /// `Process`
  String get process {
    return Intl.message('Process', name: 'process', desc: '', args: []);
  }

  /// `Host`
  String get host {
    return Intl.message('Host', name: 'host', desc: '', args: []);
  }

  /// `Destination`
  String get destination {
    return Intl.message('Destination', name: 'destination', desc: '', args: []);
  }

  /// `Destination GeoIP`
  String get destinationGeoIP {
    return Intl.message(
      'Destination GeoIP',
      name: 'destinationGeoIP',
      desc: '',
      args: [],
    );
  }

  /// `Destination IP ASN`
  String get destinationIPASN {
    return Intl.message(
      'Destination IP ASN',
      name: 'destinationIPASN',
      desc: '',
      args: [],
    );
  }

  /// `Special proxy`
  String get specialProxy {
    return Intl.message(
      'Special proxy',
      name: 'specialProxy',
      desc: '',
      args: [],
    );
  }

  /// `Special rules`
  String get specialRules {
    return Intl.message(
      'Special rules',
      name: 'specialRules',
      desc: '',
      args: [],
    );
  }

  /// `Remote destination`
  String get remoteDestination {
    return Intl.message(
      'Remote destination',
      name: 'remoteDestination',
      desc: '',
      args: [],
    );
  }

  /// `Network type`
  String get networkType {
    return Intl.message(
      'Network type',
      name: 'networkType',
      desc: '',
      args: [],
    );
  }

  /// `Proxy chain`
  String get proxyChains {
    return Intl.message('Proxy chain', name: 'proxyChains', desc: '', args: []);
  }

  /// `Log`
  String get log {
    return Intl.message('Log', name: 'log', desc: '', args: []);
  }

  /// `Connection`
  String get connection {
    return Intl.message('Connection', name: 'connection', desc: '', args: []);
  }

  /// `Request`
  String get request {
    return Intl.message('Request', name: 'request', desc: '', args: []);
  }

  /// `Connected`
  String get connected {
    return Intl.message('Connected', name: 'connected', desc: '', args: []);
  }

  /// `Disconnected`
  String get disconnected {
    return Intl.message(
      'Disconnected',
      name: 'disconnected',
      desc: '',
      args: [],
    );
  }

  /// `Connecting…`
  String get connecting {
    return Intl.message('Connecting…', name: 'connecting', desc: '', args: []);
  }

  /// `Are you sure you want to restart the core?`
  String get restartCoreTip {
    return Intl.message(
      'Are you sure you want to restart the core?',
      name: 'restartCoreTip',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to force restart the core?`
  String get forceRestartCoreTip {
    return Intl.message(
      'Are you sure you want to force restart the core?',
      name: 'forceRestartCoreTip',
      desc: '',
      args: [],
    );
  }

  /// `DNS hijacking`
  String get dnsHijacking {
    return Intl.message(
      'DNS hijacking',
      name: 'dnsHijacking',
      desc: '',
      args: [],
    );
  }

  /// `Core status`
  String get coreStatus {
    return Intl.message('Core status', name: 'coreStatus', desc: '', args: []);
  }

  /// `Append system DNS`
  String get appendSystemDns {
    return Intl.message(
      'Append system DNS',
      name: 'appendSystemDns',
      desc: '',
      args: [],
    );
  }

  /// `Edit rule`
  String get editRule {
    return Intl.message('Edit rule', name: 'editRule', desc: '', args: []);
  }

  /// `Extend mode`
  String get extendMode {
    return Intl.message('Extend mode', name: 'extendMode', desc: '', args: []);
  }

  /// `Standard mode: adds rules on top of the profile`
  String get standardModeDesc {
    return Intl.message(
      'Standard mode: adds rules on top of the profile',
      name: 'standardModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Script mode: rewrites the whole profile with an extension script`
  String get scriptModeDesc {
    return Intl.message(
      'Script mode: rewrites the whole profile with an extension script',
      name: 'scriptModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Added rules`
  String get addedRules {
    return Intl.message('Added rules', name: 'addedRules', desc: '', args: []);
  }

  /// `Control global added rules`
  String get controlGlobalAddedRules {
    return Intl.message(
      'Control global added rules',
      name: 'controlGlobalAddedRules',
      desc: '',
      args: [],
    );
  }

  /// `Quick actions`
  String get quickActions {
    return Intl.message(
      'Quick actions',
      name: 'quickActions',
      desc: '',
      args: [],
    );
  }

  /// `Block QUIC`
  String get rulePresetBlockQuic {
    return Intl.message(
      'Block QUIC',
      name: 'rulePresetBlockQuic',
      desc: '',
      args: [],
    );
  }

  /// `Block STUN`
  String get rulePresetBlockStun {
    return Intl.message(
      'Block STUN',
      name: 'rulePresetBlockStun',
      desc: '',
      args: [],
    );
  }

  /// `Block DNS over TLS`
  String get rulePresetBlockDot {
    return Intl.message(
      'Block DNS over TLS',
      name: 'rulePresetBlockDot',
      desc: '',
      args: [],
    );
  }

  /// `Block proxy loopback`
  String get rulePresetBlockLoopback {
    return Intl.message(
      'Block proxy loopback',
      name: 'rulePresetBlockLoopback',
      desc: '',
      args: [],
    );
  }

  /// `Apple and Microsoft direct`
  String get rulePresetSystemServicesDirect {
    return Intl.message(
      'Apple and Microsoft direct',
      name: 'rulePresetSystemServicesDirect',
      desc: '',
      args: [],
    );
  }

  /// `BitTorrent direct`
  String get rulePresetBittorrentDirect {
    return Intl.message(
      'BitTorrent direct',
      name: 'rulePresetBittorrentDirect',
      desc: '',
      args: [],
    );
  }

  /// `LAN direct`
  String get rulePresetLanDirect {
    return Intl.message(
      'LAN direct',
      name: 'rulePresetLanDirect',
      desc: '',
      args: [],
    );
  }

  /// `Extend script`
  String get extendScript {
    return Intl.message(
      'Extend script',
      name: 'extendScript',
      desc: '',
      args: [],
    );
  }

  /// `Go to script configuration`
  String get goToConfigureScript {
    return Intl.message(
      'Go to script configuration',
      name: 'goToConfigureScript',
      desc: '',
      args: [],
    );
  }

  /// `Go to added rules configuration`
  String get goToConfigureAddedRules {
    return Intl.message(
      'Go to added rules configuration',
      name: 'goToConfigureAddedRules',
      desc: '',
      args: [],
    );
  }

  /// `Edit global rules`
  String get editGlobalRules {
    return Intl.message(
      'Edit global rules',
      name: 'editGlobalRules',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to force crash the core?`
  String get confirmForceCrashCore {
    return Intl.message(
      'Are you sure you want to force crash the core?',
      name: 'confirmForceCrashCore',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to clear all data?`
  String get confirmClearAllData {
    return Intl.message(
      'Are you sure you want to clear all data?',
      name: 'confirmClearAllData',
      desc: '',
      args: [],
    );
  }

  /// `Loading…`
  String get loading {
    return Intl.message('Loading…', name: 'loading', desc: '', args: []);
  }

  /// `{count, plural, =1{1 year ago} other{{count} years ago}}`
  String yearsAgo(num count) {
    return Intl.plural(
      count,
      one: '1 year ago',
      other: '$count years ago',
      name: 'yearsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 month ago} other{{count} months ago}}`
  String monthsAgo(num count) {
    return Intl.plural(
      count,
      one: '1 month ago',
      other: '$count months ago',
      name: 'monthsAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 day ago} other{{count} days ago}}`
  String daysAgo(num count) {
    return Intl.plural(
      count,
      one: '1 day ago',
      other: '$count days ago',
      name: 'daysAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 hour ago} other{{count} hours ago}}`
  String hoursAgo(num count) {
    return Intl.plural(
      count,
      one: '1 hour ago',
      other: '$count hours ago',
      name: 'hoursAgo',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 minute ago} other{{count} minutes ago}}`
  String minutesAgo(num count) {
    return Intl.plural(
      count,
      one: '1 minute ago',
      other: '$count minutes ago',
      name: 'minutesAgo',
      desc: '',
      args: [count],
    );
  }

  /// `Just now`
  String get justNow {
    return Intl.message('Just now', name: 'justNow', desc: '', args: []);
  }

  /// `{count, plural, other{{count}y ago}}`
  String yearsAgoShort(num count) {
    return Intl.plural(
      count,
      other: '${count}y ago',
      name: 'yearsAgoShort',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, other{{count}mo ago}}`
  String monthsAgoShort(num count) {
    return Intl.plural(
      count,
      other: '${count}mo ago',
      name: 'monthsAgoShort',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, other{{count}d ago}}`
  String daysAgoShort(num count) {
    return Intl.plural(
      count,
      other: '${count}d ago',
      name: 'daysAgoShort',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, other{{count}h ago}}`
  String hoursAgoShort(num count) {
    return Intl.plural(
      count,
      other: '${count}h ago',
      name: 'hoursAgoShort',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, other{{count}m ago}}`
  String minutesAgoShort(num count) {
    return Intl.plural(
      count,
      other: '${count}m ago',
      name: 'minutesAgoShort',
      desc: '',
      args: [count],
    );
  }

  /// `Don't remind me again`
  String get noLongerRemind {
    return Intl.message(
      'Don\'t remind me again',
      name: 'noLongerRemind',
      desc: '',
      args: [],
    );
  }

  /// `Access control settings`
  String get accessControlSettings {
    return Intl.message(
      'Access control settings',
      name: 'accessControlSettings',
      desc: '',
      args: [],
    );
  }

  /// `Turn on`
  String get turnOn {
    return Intl.message('Turn on', name: 'turnOn', desc: '', args: []);
  }

  /// `Turn off`
  String get turnOff {
    return Intl.message('Turn off', name: 'turnOff', desc: '', args: []);
  }

  /// `VPN-related configuration change detected`
  String get vpnConfigChangeDetected {
    return Intl.message(
      'VPN-related configuration change detected',
      name: 'vpnConfigChangeDetected',
      desc: '',
      args: [],
    );
  }

  /// `Restart`
  String get restart {
    return Intl.message('Restart', name: 'restart', desc: '', args: []);
  }

  /// `Speed statistics`
  String get speedStatistics {
    return Intl.message(
      'Speed statistics',
      name: 'speedStatistics',
      desc: '',
      args: [],
    );
  }

  /// `This page has changes. Are you sure you want to reset?`
  String get resetPageChangesTip {
    return Intl.message(
      'This page has changes. Are you sure you want to reset?',
      name: 'resetPageChangesTip',
      desc: '',
      args: [],
    );
  }

  /// `Custom`
  String get customProfile {
    return Intl.message('Custom', name: 'customProfile', desc: '', args: []);
  }

  /// `Assemble proxy groups and rules from app proxies and other profiles`
  String get customProfileDesc {
    return Intl.message(
      'Assemble proxy groups and rules from app proxies and other profiles',
      name: 'customProfileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Custom profile resources`
  String get customProfileResources {
    return Intl.message(
      'Custom profile resources',
      name: 'customProfileResources',
      desc: '',
      args: [],
    );
  }

  /// `Custom profile resources hold proxies, rule providers, filters, and icon sets.`
  String get customProfileResourcesDesc {
    return Intl.message(
      'Custom profile resources hold proxies, rule providers, filters, and icon sets.',
      name: 'customProfileResourcesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Unknown network error`
  String get unknownNetworkError {
    return Intl.message(
      'Unknown network error',
      name: 'unknownNetworkError',
      desc: '',
      args: [],
    );
  }

  /// `This backup comes from a newer version of the app. Update the app before restoring it`
  String get backupFromNewerVersion {
    return Intl.message(
      'This backup comes from a newer version of the app. Update the app before restoring it',
      name: 'backupFromNewerVersion',
      desc: '',
      args: [],
    );
  }

  /// `The request timed out. Check your network or proxy, then try again`
  String get networkTimeoutError {
    return Intl.message(
      'The request timed out. Check your network or proxy, then try again',
      name: 'networkTimeoutError',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't resolve the server address. Check that the URL is correct and DNS is working`
  String get networkHostLookupError {
    return Intl.message(
      'Couldn\'t resolve the server address. Check that the URL is correct and DNS is working',
      name: 'networkHostLookupError',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't connect to the server. Check your network connection or proxy settings`
  String get networkConnectionError {
    return Intl.message(
      'Couldn\'t connect to the server. Check your network connection or proxy settings',
      name: 'networkConnectionError',
      desc: '',
      args: [],
    );
  }

  /// `Secure connection failed. The server's certificate may be invalid, or the connection is being intercepted`
  String get networkTlsError {
    return Intl.message(
      'Secure connection failed. The server\'s certificate may be invalid, or the connection is being intercepted',
      name: 'networkTlsError',
      desc: '',
      args: [],
    );
  }

  /// `The request was cancelled`
  String get networkCancelledError {
    return Intl.message(
      'The request was cancelled',
      name: 'networkCancelledError',
      desc: '',
      args: [],
    );
  }

  /// `The server denied access (HTTP {code}). The link may have expired, or the credentials are wrong`
  String networkAccessDeniedError(Object code) {
    return Intl.message(
      'The server denied access (HTTP $code). The link may have expired, or the credentials are wrong',
      name: 'networkAccessDeniedError',
      desc: '',
      args: [code],
    );
  }

  /// `Nothing was found at this address (HTTP {code}). Check that the URL is correct`
  String networkNotFoundError(Object code) {
    return Intl.message(
      'Nothing was found at this address (HTTP $code). Check that the URL is correct',
      name: 'networkNotFoundError',
      desc: '',
      args: [code],
    );
  }

  /// `Too many requests (HTTP 429). Wait a moment and try again`
  String get networkRateLimitedError {
    return Intl.message(
      'Too many requests (HTTP 429). Wait a moment and try again',
      name: 'networkRateLimitedError',
      desc: '',
      args: [],
    );
  }

  /// `The server ran into a problem (HTTP {code}). Try again later`
  String networkServerError(Object code) {
    return Intl.message(
      'The server ran into a problem (HTTP $code). Try again later',
      name: 'networkServerError',
      desc: '',
      args: [code],
    );
  }

  /// `The server rejected the request (HTTP {code})`
  String networkBadResponseError(Object code) {
    return Intl.message(
      'The server rejected the request (HTTP $code)',
      name: 'networkBadResponseError',
      desc: '',
      args: [code],
    );
  }

  /// `Network request failed: {detail}`
  String networkRequestFailed(Object detail) {
    return Intl.message(
      'Network request failed: $detail',
      name: 'networkRequestFailed',
      desc: '',
      args: [detail],
    );
  }

  /// `Invalid backup file`
  String get invalidBackupFile {
    return Intl.message(
      'Invalid backup file',
      name: 'invalidBackupFile',
      desc: '',
      args: [],
    );
  }

  /// `Prune cache`
  String get pruneCache {
    return Intl.message('Prune cache', name: 'pruneCache', desc: '', args: []);
  }

  /// `Backup and restore`
  String get backupAndRestore {
    return Intl.message(
      'Backup and restore',
      name: 'backupAndRestore',
      desc: '',
      args: [],
    );
  }

  /// `Restore`
  String get restore {
    return Intl.message('Restore', name: 'restore', desc: '', args: []);
  }

  /// `Restore successful`
  String get restoreSuccess {
    return Intl.message(
      'Restore successful',
      name: 'restoreSuccess',
      desc: '',
      args: [],
    );
  }

  /// `Restore profiles only`
  String get restoreOnlyConfig {
    return Intl.message(
      'Restore profiles only',
      name: 'restoreOnlyConfig',
      desc: '',
      args: [],
    );
  }

  /// `Restore all data`
  String get restoreAllData {
    return Intl.message(
      'Restore all data',
      name: 'restoreAllData',
      desc: '',
      args: [],
    );
  }

  /// `Add profile`
  String get addProfile {
    return Intl.message('Add profile', name: 'addProfile', desc: '', args: []);
  }

  /// `Delay test`
  String get delayTest {
    return Intl.message('Delay test', name: 'delayTest', desc: '', args: []);
  }

  /// `Proxy group is empty`
  String get proxyGroupEmpty {
    return Intl.message(
      'Proxy group is empty',
      name: 'proxyGroupEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to exit the current window?`
  String get confirmExitWindow {
    return Intl.message(
      'Are you sure you want to exit the current window?',
      name: 'confirmExitWindow',
      desc: '',
      args: [],
    );
  }

  /// `Optional`
  String get optional {
    return Intl.message('Optional', name: 'optional', desc: '', args: []);
  }

  /// `Max failures`
  String get maxFailedTimes {
    return Intl.message(
      'Max failures',
      name: 'maxFailedTimes',
      desc: '',
      args: [],
    );
  }

  /// `Test interval`
  String get testInterval {
    return Intl.message(
      'Test interval',
      name: 'testInterval',
      desc: '',
      args: [],
    );
  }

  /// `Exclude filter`
  String get excludeFilter {
    return Intl.message(
      'Exclude filter',
      name: 'excludeFilter',
      desc: '',
      args: [],
    );
  }

  /// `Expected status`
  String get expectedStatus {
    return Intl.message(
      'Expected status',
      name: 'expectedStatus',
      desc: '',
      args: [],
    );
  }

  /// `Strategy`
  String get strategy {
    return Intl.message('Strategy', name: 'strategy', desc: '', args: []);
  }

  /// `Tolerance`
  String get tolerance {
    return Intl.message('Tolerance', name: 'tolerance', desc: '', args: []);
  }

  /// `Enter the proxy group name`
  String get inputProxyGroupName {
    return Intl.message(
      'Enter the proxy group name',
      name: 'inputProxyGroupName',
      desc: '',
      args: [],
    );
  }

  /// `Helper service unavailable; TUN mode cannot be enabled. Reinstall ZolNit to restore it.`
  String get helperCorruptTip {
    return Intl.message(
      'Helper service unavailable; TUN mode cannot be enabled. Reinstall ZolNit to restore it.',
      name: 'helperCorruptTip',
      desc: '',
      args: [],
    );
  }

  /// `TUN could not be authorized, so it was turned off.`
  String get tunAuthorizationFailed {
    return Intl.message(
      'TUN could not be authorized, so it was turned off.',
      name: 'tunAuthorizationFailed',
      desc: '',
      args: [],
    );
  }

  /// `Move ZolNit to Applications and reopen it before enabling the virtual network adapter.`
  String get tunRequiresInstalledApp {
    return Intl.message(
      'Move ZolNit to Applications and reopen it before enabling the virtual network adapter.',
      name: 'tunRequiresInstalledApp',
      desc: '',
      args: [],
    );
  }

  /// `Enter your password for sudo`
  String get sudoPasswordTitle {
    return Intl.message(
      'Enter your password for sudo',
      name: 'sudoPasswordTitle',
      desc: '',
      args: [],
    );
  }

  /// `Windows refused to run FlClashCore.exe (error {code}). An app control policy such as Smart App Control or AppLocker only allows programs signed by a trusted publisher or approved by the policy. Contact ZolNit support or your administrator about an approved, signed build.`
  String coreBlockedByPolicyTip(Object code) {
    return Intl.message(
      'Windows refused to run FlClashCore.exe (error $code). An app control policy such as Smart App Control or AppLocker only allows programs signed by a trusted publisher or approved by the policy. Contact ZolNit support or your administrator about an approved, signed build.',
      name: 'coreBlockedByPolicyTip',
      desc: '',
      args: [code],
    );
  }

  /// `Windows Smart App Control blocked FlClashCore.exe because it is not signed by a trusted publisher. Contact ZolNit support about an approved, signed build.`
  String get coreBlockedBySmartAppControlTip {
    return Intl.message(
      'Windows Smart App Control blocked FlClashCore.exe because it is not signed by a trusted publisher. Contact ZolNit support about an approved, signed build.',
      name: 'coreBlockedBySmartAppControlTip',
      desc: '',
      args: [],
    );
  }

  /// `Hide from list`
  String get hideFromList {
    return Intl.message(
      'Hide from list',
      name: 'hideFromList',
      desc: '',
      args: [],
    );
  }

  /// `Test when used`
  String get testWhenUsed {
    return Intl.message(
      'Test when used',
      name: 'testWhenUsed',
      desc: '',
      args: [],
    );
  }

  /// `Disable UDP`
  String get disableUDP {
    return Intl.message('Disable UDP', name: 'disableUDP', desc: '', args: []);
  }

  /// `Are you sure you want to delete this proxy group?`
  String get confirmDeleteProxyGroup {
    return Intl.message(
      'Are you sure you want to delete this proxy group?',
      name: 'confirmDeleteProxyGroup',
      desc: '',
      args: [],
    );
  }

  /// `Rule is empty`
  String get ruleEmpty {
    return Intl.message('Rule is empty', name: 'ruleEmpty', desc: '', args: []);
  }

  /// `Enter the rule content`
  String get inputRuleContent {
    return Intl.message(
      'Enter the rule content',
      name: 'inputRuleContent',
      desc: '',
      args: [],
    );
  }

  /// `Rule set`
  String get ruleSet {
    return Intl.message('Rule set', name: 'ruleSet', desc: '', args: []);
  }

  /// `Please select a rule set`
  String get selectRuleSet {
    return Intl.message(
      'Please select a rule set',
      name: 'selectRuleSet',
      desc: '',
      args: [],
    );
  }

  /// `Split strategy`
  String get splitStrategy {
    return Intl.message(
      'Split strategy',
      name: 'splitStrategy',
      desc: '',
      args: [],
    );
  }

  /// `Please select a split strategy`
  String get selectSplitStrategy {
    return Intl.message(
      'Please select a split strategy',
      name: 'selectSplitStrategy',
      desc: '',
      args: [],
    );
  }

  /// `Don't resolve hostname`
  String get noResolveHostname {
    return Intl.message(
      'Don\'t resolve hostname',
      name: 'noResolveHostname',
      desc: '',
      args: [],
    );
  }

  /// `Match source IP`
  String get matchSourceIp {
    return Intl.message(
      'Match source IP',
      name: 'matchSourceIp',
      desc: '',
      args: [],
    );
  }

  /// `Basic info`
  String get basicInfo {
    return Intl.message('Basic info', name: 'basicInfo', desc: '', args: []);
  }

  /// `Additional parameters`
  String get additionalParameters {
    return Intl.message(
      'Additional parameters',
      name: 'additionalParameters',
      desc: '',
      args: [],
    );
  }

  /// `Proxy type`
  String get proxyType {
    return Intl.message('Proxy type', name: 'proxyType', desc: '', args: []);
  }

  /// `Basic strategies`
  String get basicStrategy {
    return Intl.message(
      'Basic strategies',
      name: 'basicStrategy',
      desc: '',
      args: [],
    );
  }

  /// `Edit proxy`
  String get editProxy {
    return Intl.message('Edit proxy', name: 'editProxy', desc: '', args: []);
  }

  /// `Add nodes`
  String get addNodes {
    return Intl.message('Add nodes', name: 'addNodes', desc: '', args: []);
  }

  /// `Add proxy group`
  String get addProxyGroup {
    return Intl.message(
      'Add proxy group',
      name: 'addProxyGroup',
      desc: '',
      args: [],
    );
  }

  /// `Edit proxy group`
  String get editProxyGroup {
    return Intl.message(
      'Edit proxy group',
      name: 'editProxyGroup',
      desc: '',
      args: [],
    );
  }

  /// `Icon URL`
  String get iconUrl {
    return Intl.message('Icon URL', name: 'iconUrl', desc: '', args: []);
  }

  /// `Icon records`
  String get iconRecords {
    return Intl.message(
      'Icon records',
      name: 'iconRecords',
      desc: '',
      args: [],
    );
  }

  /// `Custom`
  String get custom {
    return Intl.message('Custom', name: 'custom', desc: '', args: []);
  }

  /// `Match the full domain`
  String get ruleActionDomainDesc {
    return Intl.message(
      'Match the full domain',
      name: 'ruleActionDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match a domain suffix`
  String get ruleActionDomainSuffixDesc {
    return Intl.message(
      'Match a domain suffix',
      name: 'ruleActionDomainSuffixDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match a domain keyword`
  String get ruleActionDomainKeywordDesc {
    return Intl.message(
      'Match a domain keyword',
      name: 'ruleActionDomainKeywordDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match a domain regex`
  String get ruleActionDomainRegexDesc {
    return Intl.message(
      'Match a domain regex',
      name: 'ruleActionDomainRegexDesc',
      desc: '',
      args: [],
    );
  }

  /// `Wildcard match; only * and ? are supported`
  String get ruleActionDomainWildcardDesc {
    return Intl.message(
      'Wildcard match; only * and ? are supported',
      name: 'ruleActionDomainWildcardDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match domains in Geosite`
  String get ruleActionGeositeDesc {
    return Intl.message(
      'Match domains in Geosite',
      name: 'ruleActionGeositeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match an IP address range`
  String get ruleActionIpCidrDesc {
    return Intl.message(
      'Match an IP address range',
      name: 'ruleActionIpCidrDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match an IP address range; IP-CIDR6 is just an alias`
  String get ruleActionIpCidr6Desc {
    return Intl.message(
      'Match an IP address range; IP-CIDR6 is just an alias',
      name: 'ruleActionIpCidr6Desc',
      desc: '',
      args: [],
    );
  }

  /// `Match an IP suffix range`
  String get ruleActionIpSuffixDesc {
    return Intl.message(
      'Match an IP suffix range',
      name: 'ruleActionIpSuffixDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the IP's ASN`
  String get ruleActionIpAsnDesc {
    return Intl.message(
      'Match the IP\'s ASN',
      name: 'ruleActionIpAsnDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the IP's country code`
  String get ruleActionGeoipDesc {
    return Intl.message(
      'Match the IP\'s country code',
      name: 'ruleActionGeoipDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the source IP's country code`
  String get ruleActionSrcGeoipDesc {
    return Intl.message(
      'Match the source IP\'s country code',
      name: 'ruleActionSrcGeoipDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the source IP's ASN`
  String get ruleActionSrcIpAsnDesc {
    return Intl.message(
      'Match the source IP\'s ASN',
      name: 'ruleActionSrcIpAsnDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match a source IP address range`
  String get ruleActionSrcIpCidrDesc {
    return Intl.message(
      'Match a source IP address range',
      name: 'ruleActionSrcIpCidrDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match a source IP suffix range`
  String get ruleActionSrcIpSuffixDesc {
    return Intl.message(
      'Match a source IP suffix range',
      name: 'ruleActionSrcIpSuffixDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the destination port range`
  String get ruleActionDstPortDesc {
    return Intl.message(
      'Match the destination port range',
      name: 'ruleActionDstPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the source port range`
  String get ruleActionSrcPortDesc {
    return Intl.message(
      'Match the source port range',
      name: 'ruleActionSrcPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the inbound port`
  String get ruleActionInPortDesc {
    return Intl.message(
      'Match the inbound port',
      name: 'ruleActionInPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the inbound type`
  String get ruleActionInTypeDesc {
    return Intl.message(
      'Match the inbound type',
      name: 'ruleActionInTypeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the inbound username; separate multiple usernames with /`
  String get ruleActionInUserDesc {
    return Intl.message(
      'Match the inbound username; separate multiple usernames with /',
      name: 'ruleActionInUserDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the inbound name`
  String get ruleActionInNameDesc {
    return Intl.message(
      'Match the inbound name',
      name: 'ruleActionInNameDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the rematch name; separate multiple names with /`
  String get ruleActionRematchNameDesc {
    return Intl.message(
      'Match the rematch name; separate multiple names with /',
      name: 'ruleActionRematchNameDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by the full process path`
  String get ruleActionProcessPathDesc {
    return Intl.message(
      'Match by the full process path',
      name: 'ruleActionProcessPathDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by process path regex`
  String get ruleActionProcessPathRegexDesc {
    return Intl.message(
      'Match by process path regex',
      name: 'ruleActionProcessPathRegexDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by process path wildcard; only * and ? are supported`
  String get ruleActionProcessPathWildcardDesc {
    return Intl.message(
      'Match by process path wildcard; only * and ? are supported',
      name: 'ruleActionProcessPathWildcardDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by process name; matches the package name on Android`
  String get ruleActionProcessNameDesc {
    return Intl.message(
      'Match by process name; matches the package name on Android',
      name: 'ruleActionProcessNameDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by process name regex; matches the package name on Android`
  String get ruleActionProcessNameRegexDesc {
    return Intl.message(
      'Match by process name regex; matches the package name on Android',
      name: 'ruleActionProcessNameRegexDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match by process name wildcard; only * and ? are supported`
  String get ruleActionProcessNameWildcardDesc {
    return Intl.message(
      'Match by process name wildcard; only * and ? are supported',
      name: 'ruleActionProcessNameWildcardDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the Linux user ID`
  String get ruleActionUidDesc {
    return Intl.message(
      'Match the Linux user ID',
      name: 'ruleActionUidDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match TCP or UDP`
  String get ruleActionNetworkDesc {
    return Intl.message(
      'Match TCP or UDP',
      name: 'ruleActionNetworkDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match the DSCP mark (tproxy UDP inbound only)`
  String get ruleActionDscpDesc {
    return Intl.message(
      'Match the DSCP mark (tproxy UDP inbound only)',
      name: 'ruleActionDscpDesc',
      desc: '',
      args: [],
    );
  }

  /// `Reference a rule set; requires rule-providers`
  String get ruleActionRuleSetDesc {
    return Intl.message(
      'Reference a rule set; requires rule-providers',
      name: 'ruleActionRuleSetDesc',
      desc: '',
      args: [],
    );
  }

  /// `Logical rule AND`
  String get ruleActionAndDesc {
    return Intl.message(
      'Logical rule AND',
      name: 'ruleActionAndDesc',
      desc: '',
      args: [],
    );
  }

  /// `Logical rule OR`
  String get ruleActionOrDesc {
    return Intl.message(
      'Logical rule OR',
      name: 'ruleActionOrDesc',
      desc: '',
      args: [],
    );
  }

  /// `Logical rule NOT`
  String get ruleActionNotDesc {
    return Intl.message(
      'Logical rule NOT',
      name: 'ruleActionNotDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match into a sub-rule; mind the parentheses`
  String get ruleActionSubRuleDesc {
    return Intl.message(
      'Match into a sub-rule; mind the parentheses',
      name: 'ruleActionSubRuleDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match all requests, no conditions needed`
  String get ruleActionMatchDesc {
    return Intl.message(
      'Match all requests, no conditions needed',
      name: 'ruleActionMatchDesc',
      desc: '',
      args: [],
    );
  }

  /// `Content cannot be empty`
  String get contentNotEmpty {
    return Intl.message(
      'Content cannot be empty',
      name: 'contentNotEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Split strategy cannot be empty`
  String get splitStrategyNotEmpty {
    return Intl.message(
      'Split strategy cannot be empty',
      name: 'splitStrategyNotEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Timeout`
  String get timeout {
    return Intl.message('Timeout', name: 'timeout', desc: '', args: []);
  }

  /// `Failed`
  String get delayFailed {
    return Intl.message('Failed', name: 'delayFailed', desc: '', args: []);
  }

  /// `{subRule} is an invalid SUB_RULE`
  String invalidSubRule(Object subRule) {
    return Intl.message(
      '$subRule is an invalid SUB_RULE',
      name: 'invalidSubRule',
      desc: '',
      args: [subRule],
    );
  }

  /// `{target} is an invalid policy`
  String invalidPolicy(Object target) {
    return Intl.message(
      '$target is an invalid policy',
      name: 'invalidPolicy',
      desc: '',
      args: [target],
    );
  }

  /// `{providerName} is an invalid proxy provider`
  String invalidProxyProvider(Object providerName) {
    return Intl.message(
      '$providerName is an invalid proxy provider',
      name: 'invalidProxyProvider',
      desc: '',
      args: [providerName],
    );
  }

  /// `{ruleSet} is an invalid rule set`
  String invalidRuleSet(Object ruleSet) {
    return Intl.message(
      '$ruleSet is an invalid rule set',
      name: 'invalidRuleSet',
      desc: '',
      args: [ruleSet],
    );
  }

  /// `Only tcp or udp is supported`
  String get invalidNetworkContent {
    return Intl.message(
      'Only tcp or udp is supported',
      name: 'invalidNetworkContent',
      desc: '',
      args: [],
    );
  }

  /// `Enter numbers or ranges such as 80 or 8000-9000, separated by /`
  String get invalidRangeContent {
    return Intl.message(
      'Enter numbers or ranges such as 80 or 8000-9000, separated by /',
      name: 'invalidRangeContent',
      desc: '',
      args: [],
    );
  }

  /// `A DSCP mark cannot exceed 63`
  String get invalidDscpContent {
    return Intl.message(
      'A DSCP mark cannot exceed 63',
      name: 'invalidDscpContent',
      desc: '',
      args: [],
    );
  }

  /// `Enter an IP range in CIDR form such as 192.168.0.0/16`
  String get invalidCidrContent {
    return Intl.message(
      'Enter an IP range in CIDR form such as 192.168.0.0/16',
      name: 'invalidCidrContent',
      desc: '',
      args: [],
    );
  }

  /// `Enter a port or a range such as 443 or 8000-9000`
  String get invalidPortRangeContent {
    return Intl.message(
      'Enter a port or a range such as 443 or 8000-9000',
      name: 'invalidPortRangeContent',
      desc: '',
      args: [],
    );
  }

  /// `Enter a domain or an IP address`
  String get invalidHostContent {
    return Intl.message(
      'Enter a domain or an IP address',
      name: 'invalidHostContent',
      desc: '',
      args: [],
    );
  }

  /// `Enter an address and port such as 0.0.0.0:1053`
  String get invalidListenContent {
    return Intl.message(
      'Enter an address and port such as 0.0.0.0:1053',
      name: 'invalidListenContent',
      desc: '',
      args: [],
    );
  }

  /// `{proxyName} is an invalid proxy`
  String invalidProxy(Object proxyName) {
    return Intl.message(
      '$proxyName is an invalid proxy',
      name: 'invalidProxy',
      desc: '',
      args: [proxyName],
    );
  }

  /// `Location permission required`
  String get locationPermissionRequired {
    return Intl.message(
      'Location permission required',
      name: 'locationPermissionRequired',
      desc: '',
      args: [],
    );
  }

  /// `1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check {appName} in the list\n\nWhen you are done, return to the app to continue. Thank you for your cooperation.`
  String locationPermissionGuide(Object appName) {
    return Intl.message(
      '1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check $appName in the list\n\nWhen you are done, return to the app to continue. Thank you for your cooperation.',
      name: 'locationPermissionGuide',
      desc: '',
      args: [appName],
    );
  }

  /// `Prerequisites`
  String get prerequisites {
    return Intl.message(
      'Prerequisites',
      name: 'prerequisites',
      desc: '',
      args: [],
    );
  }

  /// `Ignore battery optimization`
  String get ignoreBatteryOptimization {
    return Intl.message(
      'Ignore battery optimization',
      name: 'ignoreBatteryOptimization',
      desc: '',
      args: [],
    );
  }

  /// `Ignore battery optimization keeps the app running in the background.`
  String get batteryOptimizationDesc {
    return Intl.message(
      'Ignore battery optimization keeps the app running in the background.',
      name: 'batteryOptimizationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Location permission`
  String get locationPermission {
    return Intl.message(
      'Location permission',
      name: 'locationPermission',
      desc: '',
      args: [],
    );
  }

  /// `The system requires location permission to read the Wi-Fi name. On Android choose "Allow all the time", otherwise the Wi-Fi name cannot be read while the app is in the background.`
  String get locationPermissionDesc {
    return Intl.message(
      'The system requires location permission to read the Wi-Fi name. On Android choose "Allow all the time", otherwise the Wi-Fi name cannot be read while the app is in the background.',
      name: 'locationPermissionDesc',
      desc: '',
      args: [],
    );
  }

  /// `Exclude SSIDs`
  String get excludeSsids {
    return Intl.message(
      'Exclude SSIDs',
      name: 'excludeSsids',
      desc: '',
      args: [],
    );
  }

  /// `When connected to Wi-Fi with an excluded SSID, the app's running state switches automatically.`
  String get excludeSsidsDesc {
    return Intl.message(
      'When connected to Wi-Fi with an excluded SSID, the app\'s running state switches automatically.',
      name: 'excludeSsidsDesc',
      desc: '',
      args: [],
    );
  }

  /// `SSIDs are empty`
  String get ssidsEmpty {
    return Intl.message(
      'SSIDs are empty',
      name: 'ssidsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `On demand`
  String get onDemand {
    return Intl.message('On demand', name: 'onDemand', desc: '', args: []);
  }

  /// `On demand pauses the proxy on excluded Wi-Fi.`
  String get onDemandDesc {
    return Intl.message(
      'On demand pauses the proxy on excluded Wi-Fi.',
      name: 'onDemandDesc',
      desc: '',
      args: [],
    );
  }

  /// `Location permission was denied, so the current Wi-Fi name cannot be read. Please enable location permission manually in system settings.`
  String get locationPermissionDeniedMessage {
    return Intl.message(
      'Location permission was denied, so the current Wi-Fi name cannot be read. Please enable location permission manually in system settings.',
      name: 'locationPermissionDeniedMessage',
      desc: '',
      args: [],
    );
  }

  /// `Add SSID`
  String get addSsid {
    return Intl.message('Add SSID', name: 'addSsid', desc: '', args: []);
  }

  /// `Edit SSID`
  String get editSsid {
    return Intl.message('Edit SSID', name: 'editSsid', desc: '', args: []);
  }

  /// `Authorized`
  String get authorized {
    return Intl.message('Authorized', name: 'authorized', desc: '', args: []);
  }

  /// `Tap to authorize`
  String get tapToAuthorize {
    return Intl.message(
      'Tap to authorize',
      name: 'tapToAuthorize',
      desc: '',
      args: [],
    );
  }

  /// `Suspended…`
  String get suspended {
    return Intl.message('Suspended…', name: 'suspended', desc: '', args: []);
  }

  /// `Auto-update interval`
  String get resourceUpdateInterval {
    return Intl.message(
      'Auto-update interval',
      name: 'resourceUpdateInterval',
      desc: '',
      args: [],
    );
  }

  /// `The auto-update interval must be greater than 0`
  String get resourceUpdateIntervalTip {
    return Intl.message(
      'The auto-update interval must be greater than 0',
      name: 'resourceUpdateIntervalTip',
      desc: '',
      args: [],
    );
  }

  /// `hours`
  String get hours {
    return Intl.message('hours', name: 'hours', desc: '', args: []);
  }

  /// `minutes`
  String get minutes {
    return Intl.message('minutes', name: 'minutes', desc: '', args: []);
  }

  /// `Geo`
  String get geoResources {
    return Intl.message('Geo', name: 'geoResources', desc: '', args: []);
  }

  /// `{name} is already up to date`
  String geoSkipped(Object name) {
    return Intl.message(
      '$name is already up to date',
      name: 'geoSkipped',
      desc: '',
      args: [name],
    );
  }

  /// `{name} updated`
  String geoUpdated(Object name) {
    return Intl.message(
      '$name updated',
      name: 'geoUpdated',
      desc: '',
      args: [name],
    );
  }

  /// `{count, plural, =1{1 second} other{{count} seconds}}`
  String secondsCount(num count) {
    return Intl.plural(
      count,
      one: '1 second',
      other: '$count seconds',
      name: 'secondsCount',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 proxy} other{{label} proxies}}`
  String proxiesCount(num count, Object label) {
    return Intl.plural(
      count,
      one: '1 proxy',
      other: '$label proxies',
      name: 'proxiesCount',
      desc: '',
      args: [count, label],
    );
  }

  /// `{count, plural, =1{1 rule} other{{label} rules}}`
  String rulesCount(num count, Object label) {
    return Intl.plural(
      count,
      one: '1 rule',
      other: '$label rules',
      name: 'rulesCount',
      desc: '',
      args: [count, label],
    );
  }

  /// `{count, plural, =1{1 proxy group} other{{label} proxy groups}}`
  String proxyGroupsCount(num count, Object label) {
    return Intl.plural(
      count,
      one: '1 proxy group',
      other: '$label proxy groups',
      name: 'proxyGroupsCount',
      desc: '',
      args: [count, label],
    );
  }

  /// `Breaking changes`
  String get changelogBreaking {
    return Intl.message(
      'Breaking changes',
      name: 'changelogBreaking',
      desc: '',
      args: [],
    );
  }

  /// `New features`
  String get changelogFeatures {
    return Intl.message(
      'New features',
      name: 'changelogFeatures',
      desc: '',
      args: [],
    );
  }

  /// `Bug fixes`
  String get changelogFixes {
    return Intl.message(
      'Bug fixes',
      name: 'changelogFixes',
      desc: '',
      args: [],
    );
  }

  /// `Performance`
  String get changelogPerformance {
    return Intl.message(
      'Performance',
      name: 'changelogPerformance',
      desc: '',
      args: [],
    );
  }

  /// `Reverts`
  String get changelogReverts {
    return Intl.message(
      'Reverts',
      name: 'changelogReverts',
      desc: '',
      args: [],
    );
  }

  /// `Close`
  String get close {
    return Intl.message('Close', name: 'close', desc: '', args: []);
  }

  /// `Back`
  String get back {
    return Intl.message('Back', name: 'back', desc: '', args: []);
  }

  /// `Minimize`
  String get minimize {
    return Intl.message('Minimize', name: 'minimize', desc: '', args: []);
  }

  /// `Maximize`
  String get maximize {
    return Intl.message('Maximize', name: 'maximize', desc: '', args: []);
  }

  /// `Restore down`
  String get unmaximize {
    return Intl.message('Restore down', name: 'unmaximize', desc: '', args: []);
  }

  /// `Pin window`
  String get pinWindow {
    return Intl.message('Pin window', name: 'pinWindow', desc: '', args: []);
  }

  /// `Unpin window`
  String get unpinWindow {
    return Intl.message(
      'Unpin window',
      name: 'unpinWindow',
      desc: '',
      args: [],
    );
  }

  /// `Exit full screen`
  String get exitFullScreen {
    return Intl.message(
      'Exit full screen',
      name: 'exitFullScreen',
      desc: '',
      args: [],
    );
  }

  /// `Flashlight`
  String get torch {
    return Intl.message('Flashlight', name: 'torch', desc: '', args: []);
  }

  /// `Choose from album`
  String get pickFromAlbum {
    return Intl.message(
      'Choose from album',
      name: 'pickFromAlbum',
      desc: '',
      args: [],
    );
  }

  /// `Block connection`
  String get blockConnection {
    return Intl.message(
      'Block connection',
      name: 'blockConnection',
      desc: '',
      args: [],
    );
  }

  /// `Close connections`
  String get closeConnections {
    return Intl.message(
      'Close connections',
      name: 'closeConnections',
      desc: '',
      args: [],
    );
  }

  /// `Scroll to selected`
  String get scrollToSelected {
    return Intl.message(
      'Scroll to selected',
      name: 'scrollToSelected',
      desc: '',
      args: [],
    );
  }

  /// `Expand`
  String get showMore {
    return Intl.message('Expand', name: 'showMore', desc: '', args: []);
  }

  /// `Collapse`
  String get showLess {
    return Intl.message('Collapse', name: 'showLess', desc: '', args: []);
  }

  /// `Previous match`
  String get previousMatch {
    return Intl.message(
      'Previous match',
      name: 'previousMatch',
      desc: '',
      args: [],
    );
  }

  /// `Next match`
  String get nextMatch {
    return Intl.message('Next match', name: 'nextMatch', desc: '', args: []);
  }

  /// `Clear search`
  String get clearSearch {
    return Intl.message(
      'Clear search',
      name: 'clearSearch',
      desc: '',
      args: [],
    );
  }

  /// `No matching results`
  String get noSearchResults {
    return Intl.message(
      'No matching results',
      name: 'noSearchResults',
      desc: '',
      args: [],
    );
  }

  /// `Show password`
  String get showPassword {
    return Intl.message(
      'Show password',
      name: 'showPassword',
      desc: '',
      args: [],
    );
  }

  /// `Hide password`
  String get hidePassword {
    return Intl.message(
      'Hide password',
      name: 'hidePassword',
      desc: '',
      args: [],
    );
  }

  /// `Authorize`
  String get authorize {
    return Intl.message('Authorize', name: 'authorize', desc: '', args: []);
  }

  /// `App list permission required`
  String get installedAppsPermissionRequired {
    return Intl.message(
      'App list permission required',
      name: 'installedAppsPermissionRequired',
      desc: '',
      args: [],
    );
  }

  /// `This system hides the installed app list until the permission is granted. Authorize it to configure the per-app proxy.`
  String get installedAppsPermissionDesc {
    return Intl.message(
      'This system hides the installed app list until the permission is granted. Authorize it to configure the per-app proxy.',
      name: 'installedAppsPermissionDesc',
      desc: '',
      args: [],
    );
  }

  /// `The app list permission was denied, so installed apps cannot be listed. Please grant it manually in system settings.`
  String get installedAppsPermissionDeniedMessage {
    return Intl.message(
      'The app list permission was denied, so installed apps cannot be listed. Please grant it manually in system settings.',
      name: 'installedAppsPermissionDeniedMessage',
      desc: '',
      args: [],
    );
  }

  /// `Outbound IP`
  String get outboundIp {
    return Intl.message('Outbound IP', name: 'outboundIp', desc: '', args: []);
  }

  /// `IP address`
  String get ipAddress {
    return Intl.message('IP address', name: 'ipAddress', desc: '', args: []);
  }

  /// `Level`
  String get ipQualityLevel {
    return Intl.message('Level', name: 'ipQualityLevel', desc: '', args: []);
  }

  /// `Good`
  String get ipQualityGood {
    return Intl.message('Good', name: 'ipQualityGood', desc: '', args: []);
  }

  /// `Normal`
  String get ipQualityNormal {
    return Intl.message('Normal', name: 'ipQualityNormal', desc: '', args: []);
  }

  /// `Risky`
  String get ipQualityRisky {
    return Intl.message('Risky', name: 'ipQualityRisky', desc: '', args: []);
  }

  /// `Type`
  String get ipType {
    return Intl.message('Type', name: 'ipType', desc: '', args: []);
  }

  /// `Residential`
  String get ipTypeResidential {
    return Intl.message(
      'Residential',
      name: 'ipTypeResidential',
      desc: '',
      args: [],
    );
  }

  /// `Mobile network`
  String get ipTypeMobile {
    return Intl.message(
      'Mobile network',
      name: 'ipTypeMobile',
      desc: '',
      args: [],
    );
  }

  /// `Business`
  String get ipTypeBusiness {
    return Intl.message('Business', name: 'ipTypeBusiness', desc: '', args: []);
  }

  /// `Data center`
  String get ipTypeHosting {
    return Intl.message(
      'Data center',
      name: 'ipTypeHosting',
      desc: '',
      args: [],
    );
  }

  /// `Flags`
  String get ipFlags {
    return Intl.message('Flags', name: 'ipFlags', desc: '', args: []);
  }

  /// `Proxy`
  String get ipFlagProxy {
    return Intl.message('Proxy', name: 'ipFlagProxy', desc: '', args: []);
  }

  /// `VPN`
  String get ipFlagVpn {
    return Intl.message('VPN', name: 'ipFlagVpn', desc: '', args: []);
  }

  /// `Tor`
  String get ipFlagTor {
    return Intl.message('Tor', name: 'ipFlagTor', desc: '', args: []);
  }

  /// `Abuse history`
  String get ipFlagAbuser {
    return Intl.message(
      'Abuse history',
      name: 'ipFlagAbuser',
      desc: '',
      args: [],
    );
  }

  /// `Organization`
  String get ipOrganization {
    return Intl.message(
      'Organization',
      name: 'ipOrganization',
      desc: '',
      args: [],
    );
  }

  /// `ASN`
  String get ipAsn {
    return Intl.message('ASN', name: 'ipAsn', desc: '', args: []);
  }

  /// `Answered by`
  String get ipQualitySource {
    return Intl.message(
      'Answered by',
      name: 'ipQualitySource',
      desc: '',
      args: [],
    );
  }

  /// `Sources`
  String get ipQualitySources {
    return Intl.message(
      'Sources',
      name: 'ipQualitySources',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't determine the IP type`
  String get ipQualityFailed {
    return Intl.message(
      'Couldn\'t determine the IP type',
      name: 'ipQualityFailed',
      desc: '',
      args: [],
    );
  }

  /// `Check again`
  String get ipQualityRetry {
    return Intl.message(
      'Check again',
      name: 'ipQualityRetry',
      desc: '',
      args: [],
    );
  }

  /// `No type`
  String get ipSourceNoType {
    return Intl.message('No type', name: 'ipSourceNoType', desc: '', args: []);
  }

  /// `Rate limited`
  String get ipSourceRateLimited {
    return Intl.message(
      'Rate limited',
      name: 'ipSourceRateLimited',
      desc: '',
      args: [],
    );
  }

  /// `Different outbound IP`
  String get ipSourceIpMismatch {
    return Intl.message(
      'Different outbound IP',
      name: 'ipSourceIpMismatch',
      desc: '',
      args: [],
    );
  }

  /// `Hide IP`
  String get hideIp {
    return Intl.message('Hide IP', name: 'hideIp', desc: '', args: []);
  }

  /// `Editor unavailable`
  String get editorUnavailable {
    return Intl.message(
      'Editor unavailable',
      name: 'editorUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Replace`
  String get replace {
    return Intl.message('Replace', name: 'replace', desc: '', args: []);
  }

  /// `Replace all`
  String get replaceAll {
    return Intl.message('Replace all', name: 'replaceAll', desc: '', args: []);
  }

  /// `Camera permission required`
  String get cameraPermissionRequired {
    return Intl.message(
      'Camera permission required',
      name: 'cameraPermissionRequired',
      desc: '',
      args: [],
    );
  }

  /// `Allow camera access in system settings to scan QR codes, or choose a QR code image from the album.`
  String get cameraPermissionDesc {
    return Intl.message(
      'Allow camera access in system settings to scan QR codes, or choose a QR code image from the album.',
      name: 'cameraPermissionDesc',
      desc: '',
      args: [],
    );
  }

  /// `Camera unavailable`
  String get cameraUnavailable {
    return Intl.message(
      'Camera unavailable',
      name: 'cameraUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Retry`
  String get retry {
    return Intl.message('Retry', name: 'retry', desc: '', args: []);
  }

  /// `This QR code doesn't contain a profile link`
  String get invalidProfileQrcode {
    return Intl.message(
      'This QR code doesn\'t contain a profile link',
      name: 'invalidProfileQrcode',
      desc: '',
      args: [],
    );
  }

  /// `DNS queries`
  String get dnsQueries {
    return Intl.message('DNS queries', name: 'dnsQueries', desc: '', args: []);
  }

  /// `Record type`
  String get recordType {
    return Intl.message('Record type', name: 'recordType', desc: '', args: []);
  }

  /// `Answers`
  String get answers {
    return Intl.message('Answers', name: 'answers', desc: '', args: []);
  }

  /// `Response code`
  String get responseCode {
    return Intl.message(
      'Response code',
      name: 'responseCode',
      desc: '',
      args: [],
    );
  }

  /// `Error`
  String get error {
    return Intl.message('Error', name: 'error', desc: '', args: []);
  }

  /// `Initiator`
  String get initiator {
    return Intl.message('Initiator', name: 'initiator', desc: '', args: []);
  }

  /// `Cache`
  String get cache {
    return Intl.message('Cache', name: 'cache', desc: '', args: []);
  }

  /// `Yes`
  String get yes {
    return Intl.message('Yes', name: 'yes', desc: '', args: []);
  }

  /// `No`
  String get no {
    return Intl.message('No', name: 'no', desc: '', args: []);
  }

  /// `This external resource is not a text file`
  String get nonTextProviderFile {
    return Intl.message(
      'This external resource is not a text file',
      name: 'nonTextProviderFile',
      desc: '',
      args: [],
    );
  }

  /// `Add proxy`
  String get addCustomProxy {
    return Intl.message(
      'Add proxy',
      name: 'addCustomProxy',
      desc: '',
      args: [],
    );
  }

  /// `The configuration must be a YAML mapping with a name and a type`
  String get definitionNotMap {
    return Intl.message(
      'The configuration must be a YAML mapping with a name and a type',
      name: 'definitionNotMap',
      desc: '',
      args: [],
    );
  }

  /// `The rule must start with a supported type, such as DOMAIN,example.com,DIRECT`
  String get ruleTextInvalid {
    return Intl.message(
      'The rule must start with a supported type, such as DOMAIN,example.com,DIRECT',
      name: 'ruleTextInvalid',
      desc: '',
      args: [],
    );
  }

  /// `The rules must be a YAML list with one rule per item, such as - DOMAIN,example.com,DIRECT`
  String get ruleListInvalid {
    return Intl.message(
      'The rules must be a YAML list with one rule per item, such as - DOMAIN,example.com,DIRECT',
      name: 'ruleListInvalid',
      desc: '',
      args: [],
    );
  }

  /// `No proxy could be read from the links`
  String get shareLinksInvalid {
    return Intl.message(
      'No proxy could be read from the links',
      name: 'shareLinksInvalid',
      desc: '',
      args: [],
    );
  }

  /// `No proxy could be read from {link}`
  String shareLinkUnreadable(Object link) {
    return Intl.message(
      'No proxy could be read from $link',
      name: 'shareLinkUnreadable',
      desc: '',
      args: [link],
    );
  }

  /// `{name} and others ({count} proxies)`
  String proxiesProfileLabel(Object name, Object count) {
    return Intl.message(
      '$name and others ($count proxies)',
      name: 'proxiesProfileLabel',
      desc: '',
      args: [name, count],
    );
  }

  /// `Enter one link here; edit several from the quick edit of the list`
  String get singleShareLinkOnly {
    return Intl.message(
      'Enter one link here; edit several from the quick edit of the list',
      name: 'singleShareLinkOnly',
      desc: '',
      args: [],
    );
  }

  /// `Username`
  String get username {
    return Intl.message('Username', name: 'username', desc: '', args: []);
  }

  /// `Empty fallback`
  String get emptyFallback {
    return Intl.message(
      'Empty fallback',
      name: 'emptyFallback',
      desc: '',
      args: [],
    );
  }

  /// `Default selection`
  String get defaultSelected {
    return Intl.message(
      'Default selection',
      name: 'defaultSelected',
      desc: '',
      args: [],
    );
  }

  /// `Hash by inbound user`
  String get hashByInUser {
    return Intl.message(
      'Hash by inbound user',
      name: 'hashByInUser',
      desc: '',
      args: [],
    );
  }

  /// `No local proxies`
  String get appProxiesEmpty {
    return Intl.message(
      'No local proxies',
      name: 'appProxiesEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Nodes`
  String get nodes {
    return Intl.message('Nodes', name: 'nodes', desc: '', args: []);
  }

  /// `Local proxies`
  String get localProxies {
    return Intl.message(
      'Local proxies',
      name: 'localProxies',
      desc: '',
      args: [],
    );
  }

  /// `The name is empty`
  String get customIssueEmptyName {
    return Intl.message(
      'The name is empty',
      name: 'customIssueEmptyName',
      desc: '',
      args: [],
    );
  }

  /// `{name} is a built-in policy name and cannot be used here`
  String customIssueReservedName(Object name) {
    return Intl.message(
      '$name is a built-in policy name and cannot be used here',
      name: 'customIssueReservedName',
      desc: '',
      args: [name],
    );
  }

  /// `The name {name} is already used by another proxy or proxy group`
  String customIssueDuplicateName(Object name) {
    return Intl.message(
      'The name $name is already used by another proxy or proxy group',
      name: 'customIssueDuplicateName',
      desc: '',
      args: [name],
    );
  }

  /// `The core cannot parse this proxy: {message}`
  String customIssueCoreRejected(Object message) {
    return Intl.message(
      'The core cannot parse this proxy: $message',
      name: 'customIssueCoreRejected',
      desc: '',
      args: [message],
    );
  }

  /// `These proxies or policies do not exist: {names}`
  String customIssueMissingProxies(Object names) {
    return Intl.message(
      'These proxies or policies do not exist: $names',
      name: 'customIssueMissingProxies',
      desc: '',
      args: [names],
    );
  }

  /// `These proxy providers do not exist: {names}`
  String customIssueMissingProviders(Object names) {
    return Intl.message(
      'These proxy providers do not exist: $names',
      name: 'customIssueMissingProviders',
      desc: '',
      args: [names],
    );
  }

  /// `No proxies or proxy providers are selected, so the core rejects this group`
  String get customIssueNoProxySource {
    return Intl.message(
      'No proxies or proxy providers are selected, so the core rejects this group',
      name: 'customIssueNoProxySource',
      desc: '',
      args: [],
    );
  }

  /// `Proxy groups reference each other in a loop: {path}`
  String customIssueGroupLoop(Object path) {
    return Intl.message(
      'Proxy groups reference each other in a loop: $path',
      name: 'customIssueGroupLoop',
      desc: '',
      args: [path],
    );
  }

  /// `The empty fallback must be a proxy, but {name} does not exist or is a proxy group`
  String customIssueInvalidEmptyFallback(Object name) {
    return Intl.message(
      'The empty fallback must be a proxy, but $name does not exist or is a proxy group',
      name: 'customIssueInvalidEmptyFallback',
      desc: '',
      args: [name],
    );
  }

  /// `{name} is not a valid regex: {message}`
  String customIssueInvalidFilter(Object name, Object message) {
    return Intl.message(
      '$name is not a valid regex: $message',
      name: 'customIssueInvalidFilter',
      desc: '',
      args: [name, message],
    );
  }

  /// `The dialer proxy {name} does not exist`
  String customIssueMissingDialer(Object name) {
    return Intl.message(
      'The dialer proxy $name does not exist',
      name: 'customIssueMissingDialer',
      desc: '',
      args: [name],
    );
  }

  /// `{proxy} dials through {target}, which leads back to {proxy}, so the dial loops`
  String customIssueDialerLoop(Object proxy, Object target) {
    return Intl.message(
      '$proxy dials through $target, which leads back to $proxy, so the dial loops',
      name: 'customIssueDialerLoop',
      desc: '',
      args: [proxy, target],
    );
  }

  /// `Dialing through {name} leads back to the proxy that uses it, so the connection was stopped`
  String dialerProxyLoopStopped(Object name) {
    return Intl.message(
      'Dialing through $name leads back to the proxy that uses it, so the connection was stopped',
      name: 'dialerProxyLoopStopped',
      desc: '',
      args: [name],
    );
  }

  /// `{count} items have problems, and applying this profile may fail`
  String customIssuesSummary(Object count) {
    return Intl.message(
      '$count items have problems, and applying this profile may fail',
      name: 'customIssuesSummary',
      desc: '',
      args: [count],
    );
  }

  /// `{label} is still used by {profiles}, which will not work properly once it is deleted. Are you sure you want to delete it?`
  String providerInUse(Object label, Object profiles) {
    return Intl.message(
      '$label is still used by $profiles, which will not work properly once it is deleted. Are you sure you want to delete it?',
      name: 'providerInUse',
      desc: '',
      args: [label, profiles],
    );
  }

  /// `{label} is still named by rules, proxy groups, dialer proxies, DNS or NTP in this profile, which stop working once it is deleted. Are you sure you want to delete it?`
  String proxyGroupInUse(Object label) {
    return Intl.message(
      '$label is still named by rules, proxy groups, dialer proxies, DNS or NTP in this profile, which stop working once it is deleted. Are you sure you want to delete it?',
      name: 'proxyGroupInUse',
      desc: '',
      args: [label],
    );
  }

  /// `These proxies will be deleted: {removed}. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?`
  String proxiesRemovedTip(Object removed) {
    return Intl.message(
      'These proxies will be deleted: $removed. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?',
      name: 'proxiesRemovedTip',
      desc: '',
      args: [removed],
    );
  }

  /// `These proxies will be deleted: {removed}. These will be added: {added}. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?`
  String proxiesReplacedTip(Object removed, Object added) {
    return Intl.message(
      'These proxies will be deleted: $removed. These will be added: $added. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?',
      name: 'proxiesReplacedTip',
      desc: '',
      args: [removed, added],
    );
  }

  /// `Size`
  String get fontSize {
    return Intl.message('Size', name: 'fontSize', desc: '', args: []);
  }

  /// `Large`
  String get large {
    return Intl.message('Large', name: 'large', desc: '', args: []);
  }

  /// `Extra large`
  String get extraLarge {
    return Intl.message('Extra large', name: 'extraLarge', desc: '', args: []);
  }

  /// `Switch profile`
  String get switchProfile {
    return Intl.message(
      'Switch profile',
      name: 'switchProfile',
      desc: '',
      args: [],
    );
  }

  /// `Last updated`
  String get lastUpdated {
    return Intl.message(
      'Last updated',
      name: 'lastUpdated',
      desc: '',
      args: [],
    );
  }

  /// `Filters`
  String get filters {
    return Intl.message('Filters', name: 'filters', desc: '', args: []);
  }

  /// `Label`
  String get label {
    return Intl.message('Label', name: 'label', desc: '', args: []);
  }

  /// `Regex`
  String get regex {
    return Intl.message('Regex', name: 'regex', desc: '', args: []);
  }

  /// `Match case`
  String get matchCase {
    return Intl.message('Match case', name: 'matchCase', desc: '', args: []);
  }

  /// `Icon sets`
  String get iconSets {
    return Intl.message('Icon sets', name: 'iconSets', desc: '', args: []);
  }

  /// `Not a valid icon set`
  String get invalidIconSet {
    return Intl.message(
      'Not a valid icon set',
      name: 'invalidIconSet',
      desc: '',
      args: [],
    );
  }

  /// `Suggested`
  String get recommendedIcons {
    return Intl.message(
      'Suggested',
      name: 'recommendedIcons',
      desc: '',
      args: [],
    );
  }

  /// `Local image`
  String get localImage {
    return Intl.message('Local image', name: 'localImage', desc: '', args: []);
  }

  /// `No icon sets yet. Add them in Custom profile resources → Icon sets`
  String get iconSetsEmptyTip {
    return Intl.message(
      'No icon sets yet. Add them in Custom profile resources → Icon sets',
      name: 'iconSetsEmptyTip',
      desc: '',
      args: [],
    );
  }

  /// `Outbound`
  String get outbound {
    return Intl.message('Outbound', name: 'outbound', desc: '', args: []);
  }

  /// `Strict route`
  String get strictRoute {
    return Intl.message(
      'Strict route',
      name: 'strictRoute',
      desc: '',
      args: [],
    );
  }

  /// `TCP congestion control`
  String get congestionController {
    return Intl.message(
      'TCP congestion control',
      name: 'congestionController',
      desc: '',
      args: [],
    );
  }

  /// `TCP congestion control works only with the mips stack.`
  String get congestionControllerDesc {
    return Intl.message(
      'TCP congestion control works only with the mips stack.',
      name: 'congestionControllerDesc',
      desc: '',
      args: [],
    );
  }

  /// `Route exclude addresses`
  String get routeExcludeAddress {
    return Intl.message(
      'Route exclude addresses',
      name: 'routeExcludeAddress',
      desc: '',
      args: [],
    );
  }

  /// `TCP keep-alive idle`
  String get keepAliveIdle {
    return Intl.message(
      'TCP keep-alive idle',
      name: 'keepAliveIdle',
      desc: '',
      args: [],
    );
  }

  /// `Disable TCP keep-alive`
  String get disableKeepAlive {
    return Intl.message(
      'Disable TCP keep-alive',
      name: 'disableKeepAlive',
      desc: '',
      args: [],
    );
  }

  /// `Routing mark`
  String get routingMark {
    return Intl.message(
      'Routing mark',
      name: 'routingMark',
      desc: '',
      args: [],
    );
  }

  /// `Strict route keeps traffic such as DNS from bypassing TUN, and with IPv6 off it blocks this device's IPv6 connections.`
  String get strictRouteDesc {
    return Intl.message(
      'Strict route keeps traffic such as DNS from bypassing TUN, and with IPv6 off it blocks this device\'s IPv6 connections.',
      name: 'strictRouteDesc',
      desc: '',
      args: [],
    );
  }

  /// `Startup failed`
  String get initFailed {
    return Intl.message(
      'Startup failed',
      name: 'initFailed',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit ran into an error while starting and can't continue. Copy the details to report the problem. If it keeps happening, clearing the data usually lets the app start again.`
  String get initFailedTip {
    return Intl.message(
      'ZolNit ran into an error while starting and can\'t continue. Copy the details to report the problem. If it keeps happening, clearing the data usually lets the app start again.',
      name: 'initFailedTip',
      desc: '',
      args: [],
    );
  }

  /// `Error details`
  String get errorDetails {
    return Intl.message(
      'Error details',
      name: 'errorDetails',
      desc: '',
      args: [],
    );
  }

  /// `Stack trace`
  String get stackTrace {
    return Intl.message('Stack trace', name: 'stackTrace', desc: '', args: []);
  }

  /// `This deletes all profiles, settings, and local data, then closes the app. Open it again to start fresh.`
  String get clearDataAndExitTip {
    return Intl.message(
      'This deletes all profiles, settings, and local data, then closes the app. Open it again to start fresh.',
      name: 'clearDataAndExitTip',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't clear the data: {detail}`
  String clearDataFailed(Object detail) {
    return Intl.message(
      'Couldn\'t clear the data: $detail',
      name: 'clearDataFailed',
      desc: '',
      args: [detail],
    );
  }

  /// `Bypass private addresses`
  String get bypassPrivateRoute {
    return Intl.message(
      'Bypass private addresses',
      name: 'bypassPrivateRoute',
      desc: '',
      args: [],
    );
  }

  /// `With Bypass private addresses on, LAN, loopback and multicast addresses skip TUN.`
  String get bypassPrivateRouteDesc {
    return Intl.message(
      'With Bypass private addresses on, LAN, loopback and multicast addresses skip TUN.',
      name: 'bypassPrivateRouteDesc',
      desc: '',
      args: [],
    );
  }

  /// `Disable ICMP forwarding`
  String get disableIcmpForwarding {
    return Intl.message(
      'Disable ICMP forwarding',
      name: 'disableIcmpForwarding',
      desc: '',
      args: [],
    );
  }

  /// `With ICMP forwarding disabled, TUN answers ping itself, so ping no longer shows the real latency.`
  String get disableIcmpForwardingDesc {
    return Intl.message(
      'With ICMP forwarding disabled, TUN answers ping itself, so ping no longer shows the real latency.',
      name: 'disableIcmpForwardingDesc',
      desc: '',
      args: [],
    );
  }

  /// `Excluded interfaces`
  String get excludeInterface {
    return Intl.message(
      'Excluded interfaces',
      name: 'excludeInterface',
      desc: '',
      args: [],
    );
  }

  /// `Traffic arriving on excluded interfaces, such as docker0, skips TUN.`
  String get excludeInterfaceDesc {
    return Intl.message(
      'Traffic arriving on excluded interfaces, such as docker0, skips TUN.',
      name: 'excludeInterfaceDesc',
      desc: '',
      args: [],
    );
  }

  /// `Included interfaces`
  String get includeInterface {
    return Intl.message(
      'Included interfaces',
      name: 'includeInterface',
      desc: '',
      args: [],
    );
  }

  /// `Only traffic arriving on included interfaces goes through TUN, and excluded interfaces no longer apply.`
  String get includeInterfaceDesc {
    return Intl.message(
      'Only traffic arriving on included interfaces goes through TUN, and excluded interfaces no longer apply.',
      name: 'includeInterfaceDesc',
      desc: '',
      args: [],
    );
  }

  /// `Included user IDs`
  String get includeUid {
    return Intl.message(
      'Included user IDs',
      name: 'includeUid',
      desc: '',
      args: [],
    );
  }

  /// `Only traffic from processes of included user IDs goes through TUN.`
  String get includeUidDesc {
    return Intl.message(
      'Only traffic from processes of included user IDs goes through TUN.',
      name: 'includeUidDesc',
      desc: '',
      args: [],
    );
  }

  /// `Excluded user IDs`
  String get excludeUid {
    return Intl.message(
      'Excluded user IDs',
      name: 'excludeUid',
      desc: '',
      args: [],
    );
  }

  /// `Traffic from processes of excluded user IDs skips TUN.`
  String get excludeUidDesc {
    return Intl.message(
      'Traffic from processes of excluded user IDs skips TUN.',
      name: 'excludeUidDesc',
      desc: '',
      args: [],
    );
  }

  /// `Excluded source ports`
  String get excludeSrcPort {
    return Intl.message(
      'Excluded source ports',
      name: 'excludeSrcPort',
      desc: '',
      args: [],
    );
  }

  /// `Traffic from excluded source ports skips TUN.`
  String get excludeSrcPortDesc {
    return Intl.message(
      'Traffic from excluded source ports skips TUN.',
      name: 'excludeSrcPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `Excluded destination ports`
  String get excludeDstPort {
    return Intl.message(
      'Excluded destination ports',
      name: 'excludeDstPort',
      desc: '',
      args: [],
    );
  }

  /// `Traffic to excluded destination ports skips TUN.`
  String get excludeDstPortDesc {
    return Intl.message(
      'Traffic to excluded destination ports skips TUN.',
      name: 'excludeDstPortDesc',
      desc: '',
      args: [],
    );
  }

  /// `UDP timeout`
  String get udpTimeout {
    return Intl.message('UDP timeout', name: 'udpTimeout', desc: '', args: []);
  }

  /// `The UDP timeout is in seconds and works only with the gvisor, system and mixed stacks.`
  String get udpTimeoutDesc {
    return Intl.message(
      'The UDP timeout is in seconds and works only with the gvisor, system and mixed stacks.',
      name: 'udpTimeoutDesc',
      desc: '',
      args: [],
    );
  }

  /// `Without this entry, TUN hijacks every DNS query to port 53 (any:53).`
  String get dnsHijackDesc {
    return Intl.message(
      'Without this entry, TUN hijacks every DNS query to port 53 (any:53).',
      name: 'dnsHijackDesc',
      desc: '',
      args: [],
    );
  }

  /// `Entries added here replace the TUN settings of every profile; anything not added keeps the profile's own setting. Entries a custom profile adds itself take precedence.`
  String get tunOverrideDesc {
    return Intl.message(
      'Entries added here replace the TUN settings of every profile; anything not added keeps the profile\'s own setting. Entries a custom profile adds itself take precedence.',
      name: 'tunOverrideDesc',
      desc: '',
      args: [],
    );
  }

  /// `Applies to this profile only and takes precedence over the TUN override entries in the network settings.`
  String get profileTunSettingsDesc {
    return Intl.message(
      'Applies to this profile only and takes precedence over the TUN override entries in the network settings.',
      name: 'profileTunSettingsDesc',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 setting} other{{count} settings}}`
  String settingsCount(num count) {
    return Intl.plural(
      count,
      one: '1 setting',
      other: '$count settings',
      name: 'settingsCount',
      desc: '',
      args: [count],
    );
  }

  /// `{count} in effect`
  String sectionsInEffect(Object count) {
    return Intl.message(
      '$count in effect',
      name: 'sectionsInEffect',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 item} other{{count} items}}`
  String itemsCount(num count) {
    return Intl.plural(
      count,
      one: '1 item',
      other: '$count items',
      name: 'itemsCount',
      desc: '',
      args: [count],
    );
  }

  /// `Name prefix`
  String get additionalPrefix {
    return Intl.message(
      'Name prefix',
      name: 'additionalPrefix',
      desc: '',
      args: [],
    );
  }

  /// `Name suffix`
  String get additionalSuffix {
    return Intl.message(
      'Name suffix',
      name: 'additionalSuffix',
      desc: '',
      args: [],
    );
  }

  /// `Skip certificate verification`
  String get skipCertVerify {
    return Intl.message(
      'Skip certificate verification',
      name: 'skipCertVerify',
      desc: '',
      args: [],
    );
  }

  /// `IP version`
  String get ipVersion {
    return Intl.message('IP version', name: 'ipVersion', desc: '', args: []);
  }

  /// `Add filters`
  String get addFilters {
    return Intl.message('Add filters', name: 'addFilters', desc: '', args: []);
  }

  /// `{label}: {message}`
  String failedItem(Object label, Object message) {
    return Intl.message(
      '$label: $message',
      name: 'failedItem',
      desc: '',
      args: [label, message],
    );
  }

  /// `{count} items failed`
  String failedCount(Object count) {
    return Intl.message(
      '$count items failed',
      name: 'failedCount',
      desc: '',
      args: [count],
    );
  }

  /// `This file is not a config that can be imported`
  String get importConfigInvalid {
    return Intl.message(
      'This file is not a config that can be imported',
      name: 'importConfigInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Importing replaces the proxy groups, rules and settings this profile has now`
  String get importConfigReplaceTip {
    return Intl.message(
      'Importing replaces the proxy groups, rules and settings this profile has now',
      name: 'importConfigReplaceTip',
      desc: '',
      args: [],
    );
  }

  /// `Network name`
  String get networkName {
    return Intl.message(
      'Network name',
      name: 'networkName',
      desc: '',
      args: [],
    );
  }

  /// `Network secret`
  String get networkSecret {
    return Intl.message(
      'Network secret',
      name: 'networkSecret',
      desc: '',
      args: [],
    );
  }

  /// `Peers`
  String get peers {
    return Intl.message('Peers', name: 'peers', desc: '', args: []);
  }

  /// `Virtual IPv4`
  String get virtualIpv4 {
    return Intl.message(
      'Virtual IPv4',
      name: 'virtualIpv4',
      desc: '',
      args: [],
    );
  }

  /// `Hostname`
  String get hostname {
    return Intl.message('Hostname', name: 'hostname', desc: '', args: []);
  }

  /// `Exit nodes`
  String get exitNodes {
    return Intl.message('Exit nodes', name: 'exitNodes', desc: '', args: []);
  }

  /// `Cipher`
  String get cipher {
    return Intl.message('Cipher', name: 'cipher', desc: '', args: []);
  }

  /// `Protocol`
  String get protocol {
    return Intl.message('Protocol', name: 'protocol', desc: '', args: []);
  }

  /// `Protocol parameter`
  String get protocolParam {
    return Intl.message(
      'Protocol parameter',
      name: 'protocolParam',
      desc: '',
      args: [],
    );
  }

  /// `Obfuscation`
  String get obfs {
    return Intl.message('Obfuscation', name: 'obfs', desc: '', args: []);
  }

  /// `Obfuscation parameter`
  String get obfsParam {
    return Intl.message(
      'Obfuscation parameter',
      name: 'obfsParam',
      desc: '',
      args: [],
    );
  }

  /// `Obfuscation password`
  String get obfsPassword {
    return Intl.message(
      'Obfuscation password',
      name: 'obfsPassword',
      desc: '',
      args: [],
    );
  }

  /// `Obfuscation mode`
  String get obfsMode {
    return Intl.message(
      'Obfuscation mode',
      name: 'obfsMode',
      desc: '',
      args: [],
    );
  }

  /// `Obfuscation host`
  String get obfsHost {
    return Intl.message(
      'Obfuscation host',
      name: 'obfsHost',
      desc: '',
      args: [],
    );
  }

  /// `Plugin`
  String get plugin {
    return Intl.message('Plugin', name: 'plugin', desc: '', args: []);
  }

  /// `Plugin mode`
  String get pluginMode {
    return Intl.message('Plugin mode', name: 'pluginMode', desc: '', args: []);
  }

  /// `Plugin host`
  String get pluginHost {
    return Intl.message('Plugin host', name: 'pluginHost', desc: '', args: []);
  }

  /// `Private key`
  String get privateKey {
    return Intl.message('Private key', name: 'privateKey', desc: '', args: []);
  }

  /// `Public key`
  String get publicKey {
    return Intl.message('Public key', name: 'publicKey', desc: '', args: []);
  }

  /// `Private key passphrase`
  String get privateKeyPassphrase {
    return Intl.message(
      'Private key passphrase',
      name: 'privateKeyPassphrase',
      desc: '',
      args: [],
    );
  }

  /// `Pre-shared key`
  String get preSharedKey {
    return Intl.message(
      'Pre-shared key',
      name: 'preSharedKey',
      desc: '',
      args: [],
    );
  }

  /// `Key`
  String get secretKey {
    return Intl.message('Key', name: 'secretKey', desc: '', args: []);
  }

  /// `Transport`
  String get transport {
    return Intl.message('Transport', name: 'transport', desc: '', args: []);
  }

  /// `Upload bandwidth`
  String get uploadBandwidth {
    return Intl.message(
      'Upload bandwidth',
      name: 'uploadBandwidth',
      desc: '',
      args: [],
    );
  }

  /// `Download bandwidth`
  String get downloadBandwidth {
    return Intl.message(
      'Download bandwidth',
      name: 'downloadBandwidth',
      desc: '',
      args: [],
    );
  }

  /// `Protocol version`
  String get protocolVersion {
    return Intl.message(
      'Protocol version',
      name: 'protocolVersion',
      desc: '',
      args: [],
    );
  }

  /// `Port hopping`
  String get portHopping {
    return Intl.message(
      'Port hopping',
      name: 'portHopping',
      desc: '',
      args: [],
    );
  }

  /// `Hop interval`
  String get hopInterval {
    return Intl.message(
      'Hop interval',
      name: 'hopInterval',
      desc: '',
      args: [],
    );
  }

  /// `Congestion control`
  String get congestionControl {
    return Intl.message(
      'Congestion control',
      name: 'congestionControl',
      desc: '',
      args: [],
    );
  }

  /// `UDP relay mode`
  String get udpRelayMode {
    return Intl.message(
      'UDP relay mode',
      name: 'udpRelayMode',
      desc: '',
      args: [],
    );
  }

  /// `Allowed IPs`
  String get allowedIps {
    return Intl.message('Allowed IPs', name: 'allowedIps', desc: '', args: []);
  }

  /// `Remote DNS resolution`
  String get remoteDnsResolve {
    return Intl.message(
      'Remote DNS resolution',
      name: 'remoteDnsResolve',
      desc: '',
      args: [],
    );
  }

  /// `Client fingerprint`
  String get clientFingerprint {
    return Intl.message(
      'Client fingerprint',
      name: 'clientFingerprint',
      desc: '',
      args: [],
    );
  }

  /// `Required`
  String get required {
    return Intl.message('Required', name: 'required', desc: '', args: []);
  }

  /// `Age secret key`
  String get ageSecretKey {
    return Intl.message(
      'Age secret key',
      name: 'ageSecretKey',
      desc: '',
      args: [],
    );
  }

  /// `Encrypted profile`
  String get ageEncryptedProfile {
    return Intl.message(
      'Encrypted profile',
      name: 'ageEncryptedProfile',
      desc: '',
      args: [],
    );
  }

  /// `This profile is encrypted with age and needs an age secret key to decrypt`
  String get ageSecretKeyRequiredTip {
    return Intl.message(
      'This profile is encrypted with age and needs an age secret key to decrypt',
      name: 'ageSecretKeyRequiredTip',
      desc: '',
      args: [],
    );
  }

  /// `Holds the start button and can't be removed`
  String get currentOutboundDesc {
    return Intl.message(
      'Holds the start button and can\'t be removed',
      name: 'currentOutboundDesc',
      desc: '',
      args: [],
    );
  }

  /// `Running`
  String get running {
    return Intl.message('Running', name: 'running', desc: '', args: []);
  }

  /// `Not running`
  String get notRunning {
    return Intl.message('Not running', name: 'notRunning', desc: '', args: []);
  }

  /// `Peak {value}`
  String trafficPeak(Object value) {
    return Intl.message(
      'Peak $value',
      name: 'trafficPeak',
      desc: '',
      args: [value],
    );
  }

  /// `Total {value}`
  String trafficTotal(Object value) {
    return Intl.message(
      'Total $value',
      name: 'trafficTotal',
      desc: '',
      args: [value],
    );
  }

  /// `Quality`
  String get ipQualityShort {
    return Intl.message('Quality', name: 'ipQualityShort', desc: '', args: []);
  }

  /// `Unknown type`
  String get ipTypeUnknown {
    return Intl.message(
      'Unknown type',
      name: 'ipTypeUnknown',
      desc: '',
      args: [],
    );
  }

  /// `Tap the icon to retry`
  String get tapIconToRetry {
    return Intl.message(
      'Tap the icon to retry',
      name: 'tapIconToRetry',
      desc: '',
      args: [],
    );
  }

  /// `Traffic takeover`
  String get networkTakeover {
    return Intl.message(
      'Traffic takeover',
      name: 'networkTakeover',
      desc: '',
      args: [],
    );
  }

  /// `Port {port}`
  String portValue(Object port) {
    return Intl.message(
      'Port $port',
      name: 'portValue',
      desc: '',
      args: [port],
    );
  }

  /// `{count, plural, =1{1 issue} other{{count} issues}}`
  String serviceAbnormalCount(num count) {
    return Intl.plural(
      count,
      one: '1 issue',
      other: '$count issues',
      name: 'serviceAbnormalCount',
      desc: '',
      args: [count],
    );
  }

  /// `All available`
  String get serviceAllAvailable {
    return Intl.message(
      'All available',
      name: 'serviceAllAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Shown on the dashboard`
  String get serviceShownOnDashboard {
    return Intl.message(
      'Shown on the dashboard',
      name: 'serviceShownOnDashboard',
      desc: '',
      args: [],
    );
  }

  /// `{count} timed out`
  String groupTimeoutCount(Object count) {
    return Intl.message(
      '$count timed out',
      name: 'groupTimeoutCount',
      desc: '',
      args: [count],
    );
  }

  /// `groups`
  String get groupCountUnit {
    return Intl.message('groups', name: 'groupCountUnit', desc: '', args: []);
  }

  /// `{count, plural, =1{1 group} other{{count} groups}}`
  String groupCount(num count) {
    return Intl.plural(
      count,
      one: '1 group',
      other: '$count groups',
      name: 'groupCount',
      desc: '',
      args: [count],
    );
  }

  /// `Groups show up here once the core starts`
  String get proxyGroupsAfterStart {
    return Intl.message(
      'Groups show up here once the core starts',
      name: 'proxyGroupsAfterStart',
      desc: '',
      args: [],
    );
  }

  /// `used`
  String get usedShort {
    return Intl.message('used', name: 'usedShort', desc: '', args: []);
  }

  /// `Updated {time}`
  String profileUpdatedAt(Object time) {
    return Intl.message(
      'Updated $time',
      name: 'profileUpdatedAt',
      desc: '',
      args: [time],
    );
  }

  /// `Expires {date}, {days, plural, =1{1 day} other{{days} days}} left`
  String profileExpiresIn(Object date, num days) {
    return Intl.message(
      'Expires $date, ${Intl.plural(days, one: '1 day', other: '$days days')} left',
      name: 'profileExpiresIn',
      desc: '',
      args: [date, days],
    );
  }

  /// `{days, plural, =1{1 day left} other{{days} days left}}`
  String profileDaysLeft(num days) {
    return Intl.plural(
      days,
      one: '1 day left',
      other: '$days days left',
      name: 'profileDaysLeft',
      desc: '',
      args: [days],
    );
  }

  /// `Target`
  String get target {
    return Intl.message('Target', name: 'target', desc: '', args: []);
  }

  /// `Exit`
  String get outboundExit {
    return Intl.message('Exit', name: 'outboundExit', desc: '', args: []);
  }

  /// `Duration`
  String get duration {
    return Intl.message('Duration', name: 'duration', desc: '', args: []);
  }

  /// `Traffic`
  String get traffic {
    return Intl.message('Traffic', name: 'traffic', desc: '', args: []);
  }

  /// `Downloaded`
  String get totalDownload {
    return Intl.message(
      'Downloaded',
      name: 'totalDownload',
      desc: '',
      args: [],
    );
  }

  /// `Uploaded`
  String get totalUpload {
    return Intl.message('Uploaded', name: 'totalUpload', desc: '', args: []);
  }

  /// `From`
  String get initiatorShort {
    return Intl.message('From', name: 'initiatorShort', desc: '', args: []);
  }

  /// `Result`
  String get result {
    return Intl.message('Result', name: 'result', desc: '', args: []);
  }

  /// `Took`
  String get elapsed {
    return Intl.message('Took', name: 'elapsed', desc: '', args: []);
  }

  /// `Connection stats`
  String get connectionStats {
    return Intl.message(
      'Connection stats',
      name: 'connectionStats',
      desc: '',
      args: [],
    );
  }

  /// `Live connections, recent requests and DNS queries`
  String get connectionStatsDesc {
    return Intl.message(
      'Live connections, recent requests and DNS queries',
      name: 'connectionStatsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Memory the app and the core use`
  String get memoryInfoDesc {
    return Intl.message(
      'Memory the app and the core use',
      name: 'memoryInfoDesc',
      desc: '',
      args: [],
    );
  }

  /// `Edit dashboard`
  String get editDashboard {
    return Intl.message(
      'Edit dashboard',
      name: 'editDashboard',
      desc: '',
      args: [],
    );
  }

  /// `Done`
  String get done {
    return Intl.message('Done', name: 'done', desc: '', args: []);
  }

  /// `Available to add`
  String get dashboardAddableSection {
    return Intl.message(
      'Available to add',
      name: 'dashboardAddableSection',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 SUB-RULE rule was dropped, since custom profiles do not support sub-rules} other{{label} SUB-RULE rules were dropped, since custom profiles do not support sub-rules}}`
  String customImportDroppedSubRules(num count, Object label) {
    return Intl.plural(
      count,
      one:
          '1 SUB-RULE rule was dropped, since custom profiles do not support sub-rules',
      other:
          '$label SUB-RULE rules were dropped, since custom profiles do not support sub-rules',
      name: 'customImportDroppedSubRules',
      desc: '',
      args: [count, label],
    );
  }

  /// `Auto-include`
  String get autoInclude {
    return Intl.message(
      'Auto-include',
      name: 'autoInclude',
      desc: '',
      args: [],
    );
  }

  /// `All referenced proxies`
  String get allReferencedProxies {
    return Intl.message(
      'All referenced proxies',
      name: 'allReferencedProxies',
      desc: '',
      args: [],
    );
  }

  /// `All referenced proxy providers`
  String get allReferencedProxyProviders {
    return Intl.message(
      'All referenced proxy providers',
      name: 'allReferencedProxyProviders',
      desc: '',
      args: [],
    );
  }

  /// `Source port`
  String get ruleQuerySourcePort {
    return Intl.message(
      'Source port',
      name: 'ruleQuerySourcePort',
      desc: '',
      args: [],
    );
  }

  /// `Destination IP`
  String get ruleQueryDestinationIP {
    return Intl.message(
      'Destination IP',
      name: 'ruleQueryDestinationIP',
      desc: '',
      args: [],
    );
  }

  /// `Process path`
  String get ruleQueryProcessPath {
    return Intl.message(
      'Process path',
      name: 'ruleQueryProcessPath',
      desc: '',
      args: [],
    );
  }

  /// `Inbound name`
  String get ruleQueryInboundName {
    return Intl.message(
      'Inbound name',
      name: 'ruleQueryInboundName',
      desc: '',
      args: [],
    );
  }

  /// `Inbound user`
  String get ruleQueryInboundUser {
    return Intl.message(
      'Inbound user',
      name: 'ruleQueryInboundUser',
      desc: '',
      args: [],
    );
  }

  /// `Sniffed domain`
  String get ruleQuerySniffHost {
    return Intl.message(
      'Sniffed domain',
      name: 'ruleQuerySniffHost',
      desc: '',
      args: [],
    );
  }

  /// `Enter a valid IP address.`
  String get ruleQueryInvalidIP {
    return Intl.message(
      'Enter a valid IP address.',
      name: 'ruleQueryInvalidIP',
      desc: '',
      args: [],
    );
  }

  /// `Enter an integer between 0 and {maximum}.`
  String ruleQueryNumberRange(Object maximum) {
    return Intl.message(
      'Enter an integer between 0 and $maximum.',
      name: 'ruleQueryNumberRange',
      desc: '',
      args: [maximum],
    );
  }

  /// `Query rules`
  String get queryRule {
    return Intl.message('Query rules', name: 'queryRule', desc: '', args: []);
  }

  /// `Domain or IP address`
  String get ruleQueryTarget {
    return Intl.message(
      'Domain or IP address',
      name: 'ruleQueryTarget',
      desc: '',
      args: [],
    );
  }

  /// `Enter a port between 1 and 65535.`
  String get ruleQueryPortInvalid {
    return Intl.message(
      'Enter a port between 1 and 65535.',
      name: 'ruleQueryPortInvalid',
      desc: '',
      args: [],
    );
  }

  /// `No rule matched (mode policy or DIRECT fallback)`
  String get ruleQueryNoMatch {
    return Intl.message(
      'No rule matched (mode policy or DIRECT fallback)',
      name: 'ruleQueryNoMatch',
      desc: '',
      args: [],
    );
  }

  /// `Captured log records`
  String get logsDesc {
    return Intl.message(
      'Captured log records',
      name: 'logsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Information about external resources`
  String get resourcesDesc {
    return Intl.message(
      'Information about external resources',
      name: 'resourcesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Node traffic`
  String get nodeTrafficUsage {
    return Intl.message(
      'Node traffic',
      name: 'nodeTrafficUsage',
      desc: '',
      args: [],
    );
  }

  /// `Both`
  String get trafficBoth {
    return Intl.message('Both', name: 'trafficBoth', desc: '', args: []);
  }

  /// `Unable to read traffic. Retrying…`
  String get nodeTrafficReadFailed {
    return Intl.message(
      'Unable to read traffic. Retrying…',
      name: 'nodeTrafficReadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Traditional Chinese`
  String get zhTW {
    return Intl.message(
      'Traditional Chinese',
      name: 'zhTW',
      desc: '',
      args: [],
    );
  }

  /// `Override`
  String get override {
    return Intl.message('Override', name: 'override', desc: '', args: []);
  }

  /// `Allow proxy access over the LAN`
  String get allowLanDesc {
    return Intl.message(
      'Allow proxy access over the LAN',
      name: 'allowLanDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override the default system exit behavior`
  String get minimizeOnExitDesc {
    return Intl.message(
      'Override the default system exit behavior',
      name: 'minimizeOnExitDesc',
      desc: '',
      args: [],
    );
  }

  /// `Back to dashboard`
  String get backToDashboard {
    return Intl.message(
      'Back to dashboard',
      name: 'backToDashboard',
      desc: '',
      args: [],
    );
  }

  /// `Return to the dashboard before exiting`
  String get backToDashboardDesc {
    return Intl.message(
      'Return to the dashboard before exiting',
      name: 'backToDashboardDesc',
      desc: '',
      args: [],
    );
  }

  /// `TV mode`
  String get tvMode {
    return Intl.message('TV mode', name: 'tvMode', desc: '', args: []);
  }

  /// `Use the remote-friendly layout on this device`
  String get tvModeDesc {
    return Intl.message(
      'Use the remote-friendly layout on this device',
      name: 'tvModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Launch automatically at system startup`
  String get autoLaunchDesc {
    return Intl.message(
      'Launch automatically at system startup',
      name: 'autoLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `Check for updates automatically when the app starts`
  String get autoCheckUpdateDesc {
    return Intl.message(
      'Check for updates automatically when the app starts',
      name: 'autoCheckUpdateDesc',
      desc: '',
      args: [],
    );
  }

  /// `Application`
  String get application {
    return Intl.message('Application', name: 'application', desc: '', args: []);
  }

  /// `Adjust application settings`
  String get applicationDesc {
    return Intl.message(
      'Adjust application settings',
      name: 'applicationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Obtain a profile from a URL`
  String get urlDesc {
    return Intl.message(
      'Obtain a profile from a URL',
      name: 'urlDesc',
      desc: '',
      args: [],
    );
  }

  /// `Unknown variable. Choose one of the variables below.`
  String get unknownBackupVariable {
    return Intl.message(
      'Unknown variable. Choose one of the variables below.',
      name: 'unknownBackupVariable',
      desc: '',
      args: [],
    );
  }

  /// `Enter a valid file name without path separators or special characters, within 255 bytes.`
  String get invalidBackupFileName {
    return Intl.message(
      'Enter a valid file name without path separators or special characters, within 255 bytes.',
      name: 'invalidBackupFileName',
      desc: '',
      args: [],
    );
  }

  /// `Select a backup`
  String get selectRemoteBackup {
    return Intl.message(
      'Select a backup',
      name: 'selectRemoteBackup',
      desc: '',
      args: [],
    );
  }

  /// `No remote backups found`
  String get noRemoteBackups {
    return Intl.message(
      'No remote backups found',
      name: 'noRemoteBackups',
      desc: '',
      args: [],
    );
  }

  /// `Browse`
  String get browse {
    return Intl.message('Browse', name: 'browse', desc: '', args: []);
  }

  /// `Parent directory`
  String get parentDirectory {
    return Intl.message(
      'Parent directory',
      name: 'parentDirectory',
      desc: '',
      args: [],
    );
  }

  /// `No subdirectories`
  String get noDirectories {
    return Intl.message(
      'No subdirectories',
      name: 'noDirectories',
      desc: '',
      args: [],
    );
  }

  /// `Directory`
  String get davDirectory {
    return Intl.message('Directory', name: 'davDirectory', desc: '', args: []);
  }

  /// `Enter a valid directory without . or .. segments, backslashes, or special characters.`
  String get invalidDavDirectory {
    return Intl.message(
      'Enter a valid directory without . or .. segments, backslashes, or special characters.',
      name: 'invalidDavDirectory',
      desc: '',
      args: [],
    );
  }

  /// `Text replacement:`
  String get textReplacement {
    return Intl.message(
      'Text replacement:',
      name: 'textReplacement',
      desc: '',
      args: [],
    );
  }

  /// `Application version`
  String get backupVersionDescription {
    return Intl.message(
      'Application version',
      name: 'backupVersionDescription',
      desc: '',
      args: [],
    );
  }

  /// `Local date (YYYY-MM-DD)`
  String get backupDateDescription {
    return Intl.message(
      'Local date (YYYY-MM-DD)',
      name: 'backupDateDescription',
      desc: '',
      args: [],
    );
  }

  /// `Local time (HHmmss)`
  String get backupTimeDescription {
    return Intl.message(
      'Local time (HHmmss)',
      name: 'backupTimeDescription',
      desc: '',
      args: [],
    );
  }

  /// `Current platform`
  String get backupPlatformDescription {
    return Intl.message(
      'Current platform',
      name: 'backupPlatformDescription',
      desc: '',
      args: [],
    );
  }

  /// `File name`
  String get fileName {
    return Intl.message('File name', name: 'fileName', desc: '', args: []);
  }

  /// `Import from URL`
  String get importFromURL {
    return Intl.message(
      'Import from URL',
      name: 'importFromURL',
      desc: '',
      args: [],
    );
  }

  /// `New`
  String get newProfile {
    return Intl.message('New', name: 'newProfile', desc: '', args: []);
  }

  /// `Write a profile manually`
  String get newProfileDesc {
    return Intl.message(
      'Write a profile manually',
      name: 'newProfileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Update now`
  String get updateNow {
    return Intl.message('Update now', name: 'updateNow', desc: '', args: []);
  }

  /// `Downloading update`
  String get updateDownloading {
    return Intl.message(
      'Downloading update',
      name: 'updateDownloading',
      desc: '',
      args: [],
    );
  }

  /// `Open in GitHub`
  String get openInGitHub {
    return Intl.message(
      'Open in GitHub',
      name: 'openInGitHub',
      desc: '',
      args: [],
    );
  }

  /// `The downloaded file does not match the published checksum and was discarded.`
  String get updateChecksumMismatch {
    return Intl.message(
      'The downloaded file does not match the published checksum and was discarded.',
      name: 'updateChecksumMismatch',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit cannot write to the folder it is installed in. Download the update manually.`
  String get updateNotWritable {
    return Intl.message(
      'ZolNit cannot write to the folder it is installed in. Download the update manually.',
      name: 'updateNotWritable',
      desc: '',
      args: [],
    );
  }

  /// `Installation permission`
  String get updatePermissionTitle {
    return Intl.message(
      'Installation permission',
      name: 'updatePermissionTitle',
      desc: '',
      args: [],
    );
  }

  /// `Allow ZolNit to install this downloaded update in Android settings. You will still confirm the installation.`
  String get updatePermissionPrompt {
    return Intl.message(
      'Allow ZolNit to install this downloaded update in Android settings. You will still confirm the installation.',
      name: 'updatePermissionPrompt',
      desc: '',
      args: [],
    );
  }

  /// `Go authorize`
  String get updateGoAuthorize {
    return Intl.message(
      'Go authorize',
      name: 'updateGoAuthorize',
      desc: '',
      args: [],
    );
  }

  /// `Install later`
  String get updateInstallLater {
    return Intl.message(
      'Install later',
      name: 'updateInstallLater',
      desc: '',
      args: [],
    );
  }

  /// `Installation was cancelled. You can retry or open the download page.`
  String get updateInstallCancelled {
    return Intl.message(
      'Installation was cancelled. You can retry or open the download page.',
      name: 'updateInstallCancelled',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit was not allowed to install apps, so the update was not installed.`
  String get updateInstallPermission {
    return Intl.message(
      'ZolNit was not allowed to install apps, so the update was not installed.',
      name: 'updateInstallPermission',
      desc: '',
      args: [],
    );
  }

  /// `The installer could not be started.`
  String get updateInstallFailed {
    return Intl.message(
      'The installer could not be started.',
      name: 'updateInstallFailed',
      desc: '',
      args: [],
    );
  }

  /// `When enabled, some apps can bypass the VPN`
  String get allowBypassDesc {
    return Intl.message(
      'When enabled, some apps can bypass the VPN',
      name: 'allowBypassDesc',
      desc: '',
      args: [],
    );
  }

  /// `General settings for the app and core`
  String get generalDesc {
    return Intl.message(
      'General settings for the app and core',
      name: 'generalDesc',
      desc: '',
      args: [],
    );
  }

  /// `Set the system HTTP proxy`
  String get systemProxyDesc {
    return Intl.message(
      'Set the system HTTP proxy',
      name: 'systemProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Remove extra delays such as handshakes`
  String get unifiedDelayDesc {
    return Intl.message(
      'Remove extra delays such as handshakes',
      name: 'unifiedDelayDesc',
      desc: '',
      args: [],
    );
  }

  /// `Allow concurrent TCP connections`
  String get tcpConcurrentDesc {
    return Intl.message(
      'Allow concurrent TCP connections',
      name: 'tcpConcurrentDesc',
      desc: '',
      args: [],
    );
  }

  /// `Use the low-memory Geo loader`
  String get geodataLoaderDesc {
    return Intl.message(
      'Use the low-memory Geo loader',
      name: 'geodataLoaderDesc',
      desc: '',
      args: [],
    );
  }

  /// `View recent request records`
  String get requestsDesc {
    return Intl.message(
      'View recent request records',
      name: 'requestsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Core DNS resolution records`
  String get dnsQueriesDesc {
    return Intl.message(
      'Core DNS resolution records',
      name: 'dnsQueriesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Query DNS`
  String get queryDns {
    return Intl.message('Query DNS', name: 'queryDns', desc: '', args: []);
  }

  /// `Query`
  String get query {
    return Intl.message('Query', name: 'query', desc: '', args: []);
  }

  /// `Manual`
  String get manual {
    return Intl.message('Manual', name: 'manual', desc: '', args: []);
  }

  /// `Proxy`
  String get proxy {
    return Intl.message('Proxy', name: 'proxy', desc: '', args: []);
  }

  /// `View current connection data`
  String get connectionsDesc {
    return Intl.message(
      'View current connection data',
      name: 'connectionsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Ascending`
  String get ascending {
    return Intl.message('Ascending', name: 'ascending', desc: '', args: []);
  }

  /// `Descending`
  String get descending {
    return Intl.message('Descending', name: 'descending', desc: '', args: []);
  }

  /// `Hide`
  String get hide {
    return Intl.message('Hide', name: 'hide', desc: '', args: []);
  }

  /// `Hide the app from recent tasks while it is in the background`
  String get excludeDesc {
    return Intl.message(
      'Hide the app from recent tasks while it is in the background',
      name: 'excludeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Collapse Quick Settings panel`
  String get collapseQuickSettingsPanel {
    return Intl.message(
      'Collapse Quick Settings panel',
      name: 'collapseQuickSettingsPanel',
      desc: '',
      args: [],
    );
  }

  /// `Collapse after tapping the tile`
  String get collapseQuickSettingsPanelDesc {
    return Intl.message(
      'Collapse after tapping the tile',
      name: 'collapseQuickSettingsPanelDesc',
      desc: '',
      args: [],
    );
  }

  /// `Show current profile name`
  String get showQuickSettingsProfileName {
    return Intl.message(
      'Show current profile name',
      name: 'showQuickSettingsProfileName',
      desc: '',
      args: [],
    );
  }

  /// `Show profile name on the quick toggle when connected`
  String get showQuickSettingsProfileNameDesc {
    return Intl.message(
      'Show profile name on the quick toggle when connected',
      name: 'showQuickSettingsProfileNameDesc',
      desc: '',
      args: [],
    );
  }

  /// `When enabled, only proxy traffic is counted`
  String get onlyStatisticsProxyDesc {
    return Intl.message(
      'When enabled, only proxy traffic is counted',
      name: 'onlyStatisticsProxyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Show a stop button on the persistent notification. Turn it off if your system keeps the notification expanded because of it`
  String get showNotificationStopActionDesc {
    return Intl.message(
      'Show a stop button on the persistent notification. Turn it off if your system keeps the notification expanded because of it',
      name: 'showNotificationStopActionDesc',
      desc: '',
      args: [],
    );
  }

  /// `Back up data to WebDAV`
  String get remoteBackupDesc {
    return Intl.message(
      'Back up data to WebDAV',
      name: 'remoteBackupDesc',
      desc: '',
      args: [],
    );
  }

  /// `Back up data locally`
  String get localBackupDesc {
    return Intl.message(
      'Back up data locally',
      name: 'localBackupDesc',
      desc: '',
      args: [],
    );
  }

  /// `Update DNS-related settings`
  String get dnsDesc {
    return Intl.message(
      'Update DNS-related settings',
      name: 'dnsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Append hosts`
  String get hostsDesc {
    return Intl.message('Append hosts', name: 'hostsDesc', desc: '', args: []);
  }

  /// `Used for UWP loopback exemption`
  String get loopbackDesc {
    return Intl.message(
      'Used for UWP loopback exemption',
      name: 'loopbackDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override DNS`
  String get overrideDns {
    return Intl.message(
      'Override DNS',
      name: 'overrideDns',
      desc: '',
      args: [],
    );
  }

  /// `When enabled, the DNS options in the profile are overridden`
  String get overrideDnsDesc {
    return Intl.message(
      'When enabled, the DNS options in the profile are overridden',
      name: 'overrideDnsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Override NTP`
  String get overrideNtp {
    return Intl.message(
      'Override NTP',
      name: 'overrideNtp',
      desc: '',
      args: [],
    );
  }

  /// `When enabled, the NTP options in the profile are overridden`
  String get overrideNtpDesc {
    return Intl.message(
      'When enabled, the NTP options in the profile are overridden',
      name: 'overrideNtpDesc',
      desc: '',
      args: [],
    );
  }

  /// `Update NTP-related settings`
  String get ntpDesc {
    return Intl.message(
      'Update NTP-related settings',
      name: 'ntpDesc',
      desc: '',
      args: [],
    );
  }

  /// `Prefer HTTP/3 for DoH`
  String get preferH3Desc {
    return Intl.message(
      'Prefer HTTP/3 for DoH',
      name: 'preferH3Desc',
      desc: '',
      args: [],
    );
  }

  /// `Default nameserver`
  String get defaultNameserver {
    return Intl.message(
      'Default nameserver',
      name: 'defaultNameserver',
      desc: '',
      args: [],
    );
  }

  /// `Used to resolve DNS servers`
  String get defaultNameserverDesc {
    return Intl.message(
      'Used to resolve DNS servers',
      name: 'defaultNameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Nameserver`
  String get nameserver {
    return Intl.message('Nameserver', name: 'nameserver', desc: '', args: []);
  }

  /// `Used to resolve domains`
  String get nameserverDesc {
    return Intl.message(
      'Used to resolve domains',
      name: 'nameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Nameserver policy`
  String get nameserverPolicy {
    return Intl.message(
      'Nameserver policy',
      name: 'nameserverPolicy',
      desc: '',
      args: [],
    );
  }

  /// `Assigns specific DNS servers to matching domains, geosite categories, or rule sets`
  String get nameserverPolicyDesc {
    return Intl.message(
      'Assigns specific DNS servers to matching domains, geosite categories, or rule sets',
      name: 'nameserverPolicyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Proxy nameserver`
  String get proxyNameserver {
    return Intl.message(
      'Proxy nameserver',
      name: 'proxyNameserver',
      desc: '',
      args: [],
    );
  }

  /// `Used to resolve proxy node domains`
  String get proxyNameserverDesc {
    return Intl.message(
      'Used to resolve proxy node domains',
      name: 'proxyNameserverDesc',
      desc: '',
      args: [],
    );
  }

  /// `Fallback`
  String get fallback {
    return Intl.message('Fallback', name: 'fallback', desc: '', args: []);
  }

  /// `Usually an overseas DNS`
  String get fallbackDesc {
    return Intl.message(
      'Usually an overseas DNS',
      name: 'fallbackDesc',
      desc: '',
      args: [],
    );
  }

  /// `GeoIP code`
  String get geoipCode {
    return Intl.message('GeoIP code', name: 'geoipCode', desc: '', args: []);
  }

  /// `IP CIDR`
  String get ipcidr {
    return Intl.message('IP CIDR', name: 'ipcidr', desc: '', args: []);
  }

  /// `Control the app with the keyboard`
  String get hotkeyManagementDesc {
    return Intl.message(
      'Control the app with the keyboard',
      name: 'hotkeyManagementDesc',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid hotkey`
  String get inputCorrectHotkey {
    return Intl.message(
      'Please enter a valid hotkey',
      name: 'inputCorrectHotkey',
      desc: '',
      args: [],
    );
  }

  /// `Hotkey conflict`
  String get hotkeyConflict {
    return Intl.message(
      'Hotkey conflict',
      name: 'hotkeyConflict',
      desc: '',
      args: [],
    );
  }

  /// `No hotkeys yet`
  String get noHotKey {
    return Intl.message('No hotkeys yet', name: 'noHotKey', desc: '', args: []);
  }

  /// `Icon only`
  String get onlyIcon {
    return Intl.message('Icon only', name: 'onlyIcon', desc: '', args: []);
  }

  /// `Adjust network-related settings`
  String get networkDesc {
    return Intl.message(
      'Adjust network-related settings',
      name: 'networkDesc',
      desc: '',
      args: [],
    );
  }

  /// `Route mode`
  String get routeMode {
    return Intl.message('Route mode', name: 'routeMode', desc: '', args: []);
  }

  /// `Bypass private addresses`
  String get routeModeBypassPrivate {
    return Intl.message(
      'Bypass private addresses',
      name: 'routeModeBypassPrivate',
      desc: '',
      args: [],
    );
  }

  /// `Use config`
  String get routeModeConfig {
    return Intl.message(
      'Use config',
      name: 'routeModeConfig',
      desc: '',
      args: [],
    );
  }

  /// `Configure the listened route addresses`
  String get routeAddressDesc {
    return Intl.message(
      'Configure the listened route addresses',
      name: 'routeAddressDesc',
      desc: '',
      args: [],
    );
  }

  /// `Line spacing`
  String get lineHeight {
    return Intl.message('Line spacing', name: 'lineHeight', desc: '', args: []);
  }

  /// `Small`
  String get small {
    return Intl.message('Small', name: 'small', desc: '', args: []);
  }

  /// `Basic configuration`
  String get basicConfig {
    return Intl.message(
      'Basic configuration',
      name: 'basicConfig',
      desc: '',
      args: [],
    );
  }

  /// `Modify the basic configuration globally`
  String get basicConfigDesc {
    return Intl.message(
      'Modify the basic configuration globally',
      name: 'basicConfigDesc',
      desc: '',
      args: [],
    );
  }

  /// `Match target`
  String get matchTargetTitle {
    return Intl.message(
      'Match target',
      name: 'matchTargetTitle',
      desc: '',
      args: [],
    );
  }

  /// `Where rules targeting MATCH-TARGET go. Defaults to the target of the final MATCH rule in this profile.`
  String get matchTargetDesc {
    return Intl.message(
      'Where rules targeting MATCH-TARGET go. Defaults to the target of the final MATCH rule in this profile.',
      name: 'matchTargetDesc',
      desc: '',
      args: [],
    );
  }

  /// `Select MATCH-TARGET`
  String get selectMatchTarget {
    return Intl.message(
      'Select MATCH-TARGET',
      name: 'selectMatchTarget',
      desc: '',
      args: [],
    );
  }

  /// `Enabling causes some performance loss`
  String get findProcessModeDesc {
    return Intl.message(
      'Enabling causes some performance loss',
      name: 'findProcessModeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Only effective in mobile view`
  String get tabAnimationDesc {
    return Intl.message(
      'Only effective in mobile view',
      name: 'tabAnimationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Separate multiple values with commas`
  String get multipleValuesTip {
    return Intl.message(
      'Separate multiple values with commas',
      name: 'multipleValuesTip',
      desc: '',
      args: [],
    );
  }

  /// `Collapse proxy chains`
  String get collapseProxyChains {
    return Intl.message(
      'Collapse proxy chains',
      name: 'collapseProxyChains',
      desc: '',
      args: [],
    );
  }

  /// `Hide middle nodes when a proxy chain has more than three nodes`
  String get collapseProxyChainsDesc {
    return Intl.message(
      'Hide middle nodes when a proxy chain has more than three nodes',
      name: 'collapseProxyChainsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Force-append the system DNS to the configuration`
  String get appendSystemDnsTip {
    return Intl.message(
      'Force-append the system DNS to the configuration',
      name: 'appendSystemDnsTip',
      desc: '',
      args: [],
    );
  }

  /// `Override mode`
  String get overrideMode {
    return Intl.message(
      'Override mode',
      name: 'overrideMode',
      desc: '',
      args: [],
    );
  }

  /// `Override script`
  String get overrideScript {
    return Intl.message(
      'Override script',
      name: 'overrideScript',
      desc: '',
      args: [],
    );
  }

  /// `External fetch`
  String get externalFetch {
    return Intl.message(
      'External fetch',
      name: 'externalFetch',
      desc: '',
      args: [],
    );
  }

  /// `Custom`
  String get overwriteTypeCustom {
    return Intl.message(
      'Custom',
      name: 'overwriteTypeCustom',
      desc: '',
      args: [],
    );
  }

  /// `Custom mode: fully customize proxy groups and rules`
  String get overwriteTypeCustomDesc {
    return Intl.message(
      'Custom mode: fully customize proxy groups and rules',
      name: 'overwriteTypeCustomDesc',
      desc: '',
      args: [],
    );
  }

  /// `Restore error`
  String get restoreException {
    return Intl.message(
      'Restore error',
      name: 'restoreException',
      desc: '',
      args: [],
    );
  }

  /// `Network error, please check your connection and try again`
  String get networkException {
    return Intl.message(
      'Network error, please check your connection and try again',
      name: 'networkException',
      desc: '',
      args: [],
    );
  }

  /// `Restore data from WebDAV`
  String get restoreFromWebDAVDesc {
    return Intl.message(
      'Restore data from WebDAV',
      name: 'restoreFromWebDAVDesc',
      desc: '',
      args: [],
    );
  }

  /// `Restore data from a file`
  String get restoreFromFileDesc {
    return Intl.message(
      'Restore data from a file',
      name: 'restoreFromFileDesc',
      desc: '',
      args: [],
    );
  }

  /// `Proxy group name cannot be empty`
  String get proxyGroupNameEmpty {
    return Intl.message(
      'Proxy group name cannot be empty',
      name: 'proxyGroupNameEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Data changes detected. Save them?`
  String get dataChangedSave {
    return Intl.message(
      'Data changes detected. Save them?',
      name: 'dataChangedSave',
      desc: '',
      args: [],
    );
  }

  /// `Proxy filter`
  String get proxyFilter {
    return Intl.message(
      'Proxy filter',
      name: 'proxyFilter',
      desc: '',
      args: [],
    );
  }

  /// `Exclude proxy filter`
  String get excludeProxyFilter {
    return Intl.message(
      'Exclude proxy filter',
      name: 'excludeProxyFilter',
      desc: '',
      args: [],
    );
  }

  /// `Exclude type`
  String get excludeType {
    return Intl.message(
      'Exclude type',
      name: 'excludeType',
      desc: '',
      args: [],
    );
  }

  /// `Include all proxy providers`
  String get includeAllProxyProviders {
    return Intl.message(
      'Include all proxy providers',
      name: 'includeAllProxyProviders',
      desc: '',
      args: [],
    );
  }

  /// `When enabled, the imported proxy providers are overridden`
  String get includeAllProxyProvidersTip {
    return Intl.message(
      'When enabled, the imported proxy providers are overridden',
      name: 'includeAllProxyProvidersTip',
      desc: '',
      args: [],
    );
  }

  /// `Include all proxies`
  String get includeAllProxies {
    return Intl.message(
      'Include all proxies',
      name: 'includeAllProxies',
      desc: '',
      args: [],
    );
  }

  /// `Imports all proxies outside proxy groups; extra proxy groups can be added below`
  String get includeAllProxiesTip {
    return Intl.message(
      'Imports all proxies outside proxy groups; extra proxy groups can be added below',
      name: 'includeAllProxiesTip',
      desc: '',
      args: [],
    );
  }

  /// `Add proxies`
  String get addProxies {
    return Intl.message('Add proxies', name: 'addProxies', desc: '', args: []);
  }

  /// `Confirming will overwrite existing data`
  String get confirmOverwriteTip {
    return Intl.message(
      'Confirming will overwrite existing data',
      name: 'confirmOverwriteTip',
      desc: '',
      args: [],
    );
  }

  /// `Data detected in the configuration`
  String get configDataDetected {
    return Intl.message(
      'Data detected in the configuration',
      name: 'configDataDetected',
      desc: '',
      args: [],
    );
  }

  /// `Quick fill`
  String get quickFill {
    return Intl.message('Quick fill', name: 'quickFill', desc: '', args: []);
  }

  /// `The current proxy group is abnormal`
  String get proxyGroupDetectedAbnormal {
    return Intl.message(
      'The current proxy group is abnormal',
      name: 'proxyGroupDetectedAbnormal',
      desc: '',
      args: [],
    );
  }

  /// `The selected proxy providers are abnormal`
  String get proxyProviderDetectedAbnormal {
    return Intl.message(
      'The selected proxy providers are abnormal',
      name: 'proxyProviderDetectedAbnormal',
      desc: '',
      args: [],
    );
  }

  /// `The selected proxies are abnormal`
  String get proxyDetectedAbnormal {
    return Intl.message(
      'The selected proxies are abnormal',
      name: 'proxyDetectedAbnormal',
      desc: '',
      args: [],
    );
  }

  /// `Create profile`
  String get createProfile {
    return Intl.message(
      'Create profile',
      name: 'createProfile',
      desc: '',
      args: [],
    );
  }

  /// `Geo options`
  String get geoOptions {
    return Intl.message('Geo options', name: 'geoOptions', desc: '', args: []);
  }

  /// `Auto update`
  String get geoAutoUpdate {
    return Intl.message(
      'Auto update',
      name: 'geoAutoUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Auto-update interval`
  String get geoAutoUpdateInterval {
    return Intl.message(
      'Auto-update interval',
      name: 'geoAutoUpdateInterval',
      desc: '',
      args: [],
    );
  }

  /// `The auto-update interval must be greater than 0`
  String get geoAutoUpdateIntervalTip {
    return Intl.message(
      'The auto-update interval must be greater than 0',
      name: 'geoAutoUpdateIntervalTip',
      desc: '',
      args: [],
    );
  }

  /// `Updating {name}...`
  String geoUpdating(Object name) {
    return Intl.message(
      'Updating $name...',
      name: 'geoUpdating',
      desc: '',
      args: [name],
    );
  }

  /// `{count, plural, =1{1 entry} other{{count} entries}}`
  String entriesCount(num count) {
    return Intl.plural(
      count,
      one: '1 entry',
      other: '$count entries',
      name: 'entriesCount',
      desc: '',
      args: [count],
    );
  }

  /// `Toggle labels`
  String get toggleLabel {
    return Intl.message(
      'Toggle labels',
      name: 'toggleLabel',
      desc: '',
      args: [],
    );
  }

  /// `Age Secret Key (Optional)`
  String get ageSecretKeyOptional {
    return Intl.message(
      'Age Secret Key (Optional)',
      name: 'ageSecretKeyOptional',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid Age secret key (must start with AGE-SECRET-KEY-)`
  String get ageSecretKeyInvalidValidationDesc {
    return Intl.message(
      'Please enter a valid Age secret key (must start with AGE-SECRET-KEY-)',
      name: 'ageSecretKeyInvalidValidationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Age Key Generation`
  String get ageKeyGenerateTitle {
    return Intl.message(
      'Age Key Generation',
      name: 'ageKeyGenerateTitle',
      desc: '',
      args: [],
    );
  }

  /// `Age Private Key`
  String get agePrivateKeyLabel {
    return Intl.message(
      'Age Private Key',
      name: 'agePrivateKeyLabel',
      desc: '',
      args: [],
    );
  }

  /// `Age Public Key`
  String get agePublicKeyLabel {
    return Intl.message(
      'Age Public Key',
      name: 'agePublicKeyLabel',
      desc: '',
      args: [],
    );
  }

  /// `Generate from Age private key`
  String get generateFromPrivateKey {
    return Intl.message(
      'Generate from Age private key',
      name: 'generateFromPrivateKey',
      desc: '',
      args: [],
    );
  }

  /// `X25519 key pair generated, please keep it safe`
  String get ageKeyPairGeneratedSuccess {
    return Intl.message(
      'X25519 key pair generated, please keep it safe',
      name: 'ageKeyPairGeneratedSuccess',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a correct Age private key first`
  String get agePrivateKeyRequired {
    return Intl.message(
      'Please enter a correct Age private key first',
      name: 'agePrivateKeyRequired',
      desc: '',
      args: [],
    );
  }

  /// `Generate`
  String get generateSecret {
    return Intl.message('Generate', name: 'generateSecret', desc: '', args: []);
  }

  /// `Show real-time network speed`
  String get networkSpeedNotification {
    return Intl.message(
      'Show real-time network speed',
      name: 'networkSpeedNotification',
      desc: '',
      args: [],
    );
  }

  /// `Show real-time network speed in the system status area; may slightly increase power usage`
  String get networkSpeedNotificationDesc {
    return Intl.message(
      'Show real-time network speed in the system status area; may slightly increase power usage',
      name: 'networkSpeedNotificationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Show proxy selection in tray`
  String get showTrayProxySelection {
    return Intl.message(
      'Show proxy selection in tray',
      name: 'showTrayProxySelection',
      desc: '',
      args: [],
    );
  }

  /// `Show proxy groups and nodes in the tray menu for quick switching`
  String get showTrayProxySelectionDesc {
    return Intl.message(
      'Show proxy groups and nodes in the tray menu for quick switching',
      name: 'showTrayProxySelectionDesc',
      desc: '',
      args: [],
    );
  }

  /// `Suspend support`
  String get suspendSupport {
    return Intl.message(
      'Suspend support',
      name: 'suspendSupport',
      desc: '',
      args: [],
    );
  }

  /// `Suspend the core while the device is idle to reduce battery usage`
  String get suspendSupportDesc {
    return Intl.message(
      'Suspend the core while the device is idle to reduce battery usage',
      name: 'suspendSupportDesc',
      desc: '',
      args: [],
    );
  }

  /// `Upload traffic`
  String get uploadTraffic {
    return Intl.message(
      'Upload traffic',
      name: 'uploadTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Download traffic`
  String get downloadTraffic {
    return Intl.message(
      'Download traffic',
      name: 'downloadTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Upload speed`
  String get uploadSpeed {
    return Intl.message(
      'Upload speed',
      name: 'uploadSpeed',
      desc: '',
      args: [],
    );
  }

  /// `Download speed`
  String get downloadSpeed {
    return Intl.message(
      'Download speed',
      name: 'downloadSpeed',
      desc: '',
      args: [],
    );
  }

  /// `Style settings`
  String get styleSettings {
    return Intl.message(
      'Style settings',
      name: 'styleSettings',
      desc: '',
      args: [],
    );
  }

  /// `ICMP forwarding`
  String get icmpForwarding {
    return Intl.message(
      'ICMP forwarding',
      name: 'icmpForwarding',
      desc: '',
      args: [],
    );
  }

  /// `Enable ICMP ping`
  String get icmpForwardingDesc {
    return Intl.message(
      'Enable ICMP ping',
      name: 'icmpForwardingDesc',
      desc: '',
      args: [],
    );
  }

  /// `DNS hijack`
  String get dnsHijack {
    return Intl.message('DNS hijack', name: 'dnsHijack', desc: '', args: []);
  }

  /// `System DNS mode`
  String get tunDnsMode {
    return Intl.message(
      'System DNS mode',
      name: 'tunDnsMode',
      desc: '',
      args: [],
    );
  }

  /// `Disabled`
  String get tunDnsModeDisabled {
    return Intl.message(
      'Disabled',
      name: 'tunDnsModeDisabled',
      desc: '',
      args: [],
    );
  }

  /// `Native`
  String get tunDnsModeNative {
    return Intl.message('Native', name: 'tunDnsModeNative', desc: '', args: []);
  }

  /// `Hijack`
  String get tunDnsModeHijack {
    return Intl.message('Hijack', name: 'tunDnsModeHijack', desc: '', args: []);
  }

  /// `NAT enhancement`
  String get endpointIndependentNat {
    return Intl.message(
      'NAT enhancement',
      name: 'endpointIndependentNat',
      desc: '',
      args: [],
    );
  }

  /// `Optimize UDP and P2P application connectivity`
  String get endpointIndependentNatDesc {
    return Intl.message(
      'Optimize UDP and P2P application connectivity',
      name: 'endpointIndependentNatDesc',
      desc: '',
      args: [],
    );
  }

  /// `High priority auto launch`
  String get highPriorityAutoLaunch {
    return Intl.message(
      'High priority auto launch',
      name: 'highPriorityAutoLaunch',
      desc: '',
      args: [],
    );
  }

  /// `Use a Windows scheduled task to start earlier`
  String get highPriorityAutoLaunchDesc {
    return Intl.message(
      'Use a Windows scheduled task to start earlier',
      name: 'highPriorityAutoLaunchDesc',
      desc: '',
      args: [],
    );
  }

  /// `Ignore certificate validation`
  String get ignoreCertificateErrors {
    return Intl.message(
      'Ignore certificate validation',
      name: 'ignoreCertificateErrors',
      desc: '',
      args: [],
    );
  }

  /// `Allow HTTPS connections with invalid certificates. This reduces security`
  String get ignoreCertificateErrorsDesc {
    return Intl.message(
      'Allow HTTPS connections with invalid certificates. This reduces security',
      name: 'ignoreCertificateErrorsDesc',
      desc: '',
      args: [],
    );
  }

  /// `UI info update interval`
  String get uiUpdateInterval {
    return Intl.message(
      'UI info update interval',
      name: 'uiUpdateInterval',
      desc: '',
      args: [],
    );
  }

  /// `{interval} · Idle {idleInterval}`
  String uiUpdateIntervalDesc(Object interval, Object idleInterval) {
    return Intl.message(
      '$interval · Idle $idleInterval',
      name: 'uiUpdateIntervalDesc',
      desc: '',
      args: [interval, idleInterval],
    );
  }

  /// `Idle when unfocused`
  String get uiUpdateIdleWhenUnfocused {
    return Intl.message(
      'Idle when unfocused',
      name: 'uiUpdateIdleWhenUnfocused',
      desc: '',
      args: [],
    );
  }

  /// `Use the idle update interval when the app window loses focus`
  String get uiUpdateIdleWhenUnfocusedDesc {
    return Intl.message(
      'Use the idle update interval when the app window loses focus',
      name: 'uiUpdateIdleWhenUnfocusedDesc',
      desc: '',
      args: [],
    );
  }

  /// `Idle update interval`
  String get uiUpdateIdleInterval {
    return Intl.message(
      'Idle update interval',
      name: 'uiUpdateIdleInterval',
      desc: '',
      args: [],
    );
  }

  /// `{interval} · Idle disabled`
  String uiUpdateIntervalIdleDisabledDesc(Object interval) {
    return Intl.message(
      '$interval · Idle disabled',
      name: 'uiUpdateIntervalIdleDisabledDesc',
      desc: '',
      args: [interval],
    );
  }

  /// `Collapse`
  String get collapse {
    return Intl.message('Collapse', name: 'collapse', desc: '', args: []);
  }

  /// `Swipe to switch pages`
  String get swipeToSwitchPage {
    return Intl.message(
      'Swipe to switch pages',
      name: 'swipeToSwitchPage',
      desc: '',
      args: [],
    );
  }

  /// `Clear`
  String get clear {
    return Intl.message('Clear', name: 'clear', desc: '', args: []);
  }

  /// `No filter conditions`
  String get noFilterCondition {
    return Intl.message(
      'No filter conditions',
      name: 'noFilterCondition',
      desc: '',
      args: [],
    );
  }

  /// `Regex search`
  String get regexSearch {
    return Intl.message(
      'Regex search',
      name: 'regexSearch',
      desc: '',
      args: [],
    );
  }

  /// `Enable external controller`
  String get enableExternalController {
    return Intl.message(
      'Enable external controller',
      name: 'enableExternalController',
      desc: '',
      args: [],
    );
  }

  /// `Allow LAN access`
  String get allowLanAccess {
    return Intl.message(
      'Allow LAN access',
      name: 'allowLanAccess',
      desc: '',
      args: [],
    );
  }

  /// `Allow access to the external controller from the LAN`
  String get allowLanAccessDesc {
    return Intl.message(
      'Allow access to the external controller from the LAN',
      name: 'allowLanAccessDesc',
      desc: '',
      args: [],
    );
  }

  /// `Listening port`
  String get listeningPort {
    return Intl.message(
      'Listening port',
      name: 'listeningPort',
      desc: '',
      args: [],
    );
  }

  /// `Random`
  String get random {
    return Intl.message('Random', name: 'random', desc: '', args: []);
  }

  /// `High performance Geo matcher`
  String get geositeMatcher {
    return Intl.message(
      'High performance Geo matcher',
      name: 'geositeMatcher',
      desc: '',
      args: [],
    );
  }

  /// `Enabling will use the minimal perfect hash algorithm for matching`
  String get geositeMatcherDesc {
    return Intl.message(
      'Enabling will use the minimal perfect hash algorithm for matching',
      name: 'geositeMatcherDesc',
      desc: '',
      args: [],
    );
  }

  /// `Close connections prompt`
  String get promptCloseConnections {
    return Intl.message(
      'Close connections prompt',
      name: 'promptCloseConnections',
      desc: '',
      args: [],
    );
  }

  /// `Ask whether to close connections after changing node`
  String get promptCloseConnectionsDesc {
    return Intl.message(
      'Ask whether to close connections after changing node',
      name: 'promptCloseConnectionsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Close connections using the previous proxy?`
  String get closeConnectionsPrompt {
    return Intl.message(
      'Close connections using the previous proxy?',
      name: 'closeConnectionsPrompt',
      desc: '',
      args: [],
    );
  }

  /// `Monochrome tray icon`
  String get monochromeTrayIcon {
    return Intl.message(
      'Monochrome tray icon',
      name: 'monochromeTrayIcon',
      desc: '',
      args: [],
    );
  }

  /// `Predictive back`
  String get predictiveBack {
    return Intl.message(
      'Predictive back',
      name: 'predictiveBack',
      desc: '',
      args: [],
    );
  }

  /// `Level`
  String get level {
    return Intl.message('Level', name: 'level', desc: '', args: []);
  }

  /// `Header`
  String get header {
    return Intl.message('Header', name: 'header', desc: '', args: []);
  }

  /// `Prefer HTTP/3`
  String get preferH3 {
    return Intl.message('Prefer HTTP/3', name: 'preferH3', desc: '', args: []);
  }

  /// `When disabled, AAAA queries return an empty result`
  String get dnsIPv6Desc {
    return Intl.message(
      'When disabled, AAAA queries return an empty result',
      name: 'dnsIPv6Desc',
      desc: '',
      args: [],
    );
  }

  /// `Domains matched in Fake IP mode receive real IP addresses instead of Fake IP addresses`
  String get fakeipFilterDesc {
    return Intl.message(
      'Domains matched in Fake IP mode receive real IP addresses instead of Fake IP addresses',
      name: 'fakeipFilterDesc',
      desc: '',
      args: [],
    );
  }

  /// `Checks the hosts entries in the configuration before querying upstream DNS servers`
  String get useHostsDesc {
    return Intl.message(
      'Checks the hosts entries in the configuration before querying upstream DNS servers',
      name: 'useHostsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Checks the operating system's hosts file when resolving domain names`
  String get useSystemHostsDesc {
    return Intl.message(
      'Checks the operating system\'s hosts file when resolving domain names',
      name: 'useSystemHostsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Proxy nameserver policy`
  String get proxyNameserverPolicy {
    return Intl.message(
      'Proxy nameserver policy',
      name: 'proxyNameserverPolicy',
      desc: '',
      args: [],
    );
  }

  /// `Specify the nameserver policy for proxy nodes`
  String get proxyNameserverPolicyDesc {
    return Intl.message(
      'Specify the nameserver policy for proxy nodes',
      name: 'proxyNameserverPolicyDesc',
      desc: '',
      args: [],
    );
  }

  /// `Checks nameserver results against GeoIP code; results outside that region use fallback`
  String get fallbackGeoipDesc {
    return Intl.message(
      'Checks nameserver results against GeoIP code; results outside that region use fallback',
      name: 'fallbackGeoipDesc',
      desc: '',
      args: [],
    );
  }

  /// `Domains matching these GeoSite categories use fallback directly`
  String get fallbackGeositeDesc {
    return Intl.message(
      'Domains matching these GeoSite categories use fallback directly',
      name: 'fallbackGeositeDesc',
      desc: '',
      args: [],
    );
  }

  /// `Nameserver results matching these CIDR prefixes are replaced with fallback results`
  String get fallbackIpcidrDesc {
    return Intl.message(
      'Nameserver results matching these CIDR prefixes are replaced with fallback results',
      name: 'fallbackIpcidrDesc',
      desc: '',
      args: [],
    );
  }

  /// `Matching domains use fallback directly without querying nameserver`
  String get fallbackDomainDesc {
    return Intl.message(
      'Matching domains use fallback directly without querying nameserver',
      name: 'fallbackDomainDesc',
      desc: '',
      args: [],
    );
  }

  /// `Icon source`
  String get iconSource {
    return Intl.message('Icon source', name: 'iconSource', desc: '', args: []);
  }

  /// `Config only`
  String get onlyConfig {
    return Intl.message('Config only', name: 'onlyConfig', desc: '', args: []);
  }

  /// `Emoji only`
  String get onlyEmoji {
    return Intl.message('Emoji only', name: 'onlyEmoji', desc: '', args: []);
  }

  /// `MTU`
  String get mtu {
    return Intl.message('MTU', name: 'mtu', desc: '', args: []);
  }

  /// `MTU must be an integer between 1 and 65535`
  String get mtuRangeTip {
    return Intl.message(
      'MTU must be an integer between 1 and 65535',
      name: 'mtuRangeTip',
      desc: '',
      args: [],
    );
  }

  /// `Goroutines`
  String get goroutineInfo {
    return Intl.message(
      'Goroutines',
      name: 'goroutineInfo',
      desc: '',
      args: [],
    );
  }

  /// `Connection count`
  String get connectionInfo {
    return Intl.message(
      'Connection count',
      name: 'connectionInfo',
      desc: '',
      args: [],
    );
  }

  /// `Please enter an integer greater than 0`
  String get positiveIntegerTip {
    return Intl.message(
      'Please enter an integer greater than 0',
      name: 'positiveIntegerTip',
      desc: '',
      args: [],
    );
  }

  /// `Capture system DNS`
  String get captureDns {
    return Intl.message(
      'Capture system DNS',
      name: 'captureDns',
      desc: '',
      args: [],
    );
  }

  /// `Redirect all system DNS queries to the internal DNS module`
  String get captureDnsDesc {
    return Intl.message(
      'Redirect all system DNS queries to the internal DNS module',
      name: 'captureDnsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to clear the selected data?`
  String get confirmClearSelectedData {
    return Intl.message(
      'Are you sure you want to clear the selected data?',
      name: 'confirmClearSelectedData',
      desc: '',
      args: [],
    );
  }

  /// `All data`
  String get allData {
    return Intl.message('All data', name: 'allData', desc: '', args: []);
  }

  /// `Application settings`
  String get resetSettingsData {
    return Intl.message(
      'Application settings',
      name: 'resetSettingsData',
      desc: '',
      args: [],
    );
  }

  /// `Profiles and scripts`
  String get resetProfilesAndScripts {
    return Intl.message(
      'Profiles and scripts',
      name: 'resetProfilesAndScripts',
      desc: '',
      args: [],
    );
  }

  /// `Close all`
  String get closeAll {
    return Intl.message('Close all', name: 'closeAll', desc: '', args: []);
  }

  /// `Always on`
  String get alwaysOn {
    return Intl.message('Always on', name: 'alwaysOn', desc: '', args: []);
  }

  /// `Keep VPN connected under any network conditions`
  String get alwaysOnDesc {
    return Intl.message(
      'Keep VPN connected under any network conditions',
      name: 'alwaysOnDesc',
      desc: '',
      args: [],
    );
  }

  /// `Unauthorized`
  String get unauthorized {
    return Intl.message(
      'Unauthorized',
      name: 'unauthorized',
      desc: '',
      args: [],
    );
  }

  /// `Network extension`
  String get networkExtension {
    return Intl.message(
      'Network extension',
      name: 'networkExtension',
      desc: '',
      args: [],
    );
  }

  /// `Include all networks`
  String get includeAllNetworks {
    return Intl.message(
      'Include all networks',
      name: 'includeAllNetworks',
      desc: '',
      args: [],
    );
  }

  /// `Route all network traffic through the tunnel, including local and cellular services`
  String get includeAllNetworksDesc {
    return Intl.message(
      'Route all network traffic through the tunnel, including local and cellular services',
      name: 'includeAllNetworksDesc',
      desc: '',
      args: [],
    );
  }

  /// `Exclude local networks`
  String get excludeLocalNetworks {
    return Intl.message(
      'Exclude local networks',
      name: 'excludeLocalNetworks',
      desc: '',
      args: [],
    );
  }

  /// `Allow direct access to devices on the local network`
  String get excludeLocalNetworksDesc {
    return Intl.message(
      'Allow direct access to devices on the local network',
      name: 'excludeLocalNetworksDesc',
      desc: '',
      args: [],
    );
  }

  /// `Exclude APNs`
  String get excludeAPNs {
    return Intl.message(
      'Exclude APNs',
      name: 'excludeAPNs',
      desc: '',
      args: [],
    );
  }

  /// `Allow Apple Push Notification traffic to bypass the tunnel`
  String get excludeAPNsDesc {
    return Intl.message(
      'Allow Apple Push Notification traffic to bypass the tunnel',
      name: 'excludeAPNsDesc',
      desc: '',
      args: [],
    );
  }

  /// `Exclude cellular services`
  String get excludeCellularServices {
    return Intl.message(
      'Exclude cellular services',
      name: 'excludeCellularServices',
      desc: '',
      args: [],
    );
  }

  /// `Allow cellular service traffic such as Wi-Fi Calling to bypass the tunnel`
  String get excludeCellularServicesDesc {
    return Intl.message(
      'Allow cellular service traffic such as Wi-Fi Calling to bypass the tunnel',
      name: 'excludeCellularServicesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Enforce routes`
  String get enforceRoutes {
    return Intl.message(
      'Enforce routes',
      name: 'enforceRoutes',
      desc: '',
      args: [],
    );
  }

  /// `Ensure traffic is routed through the tunnel even when more specific routes exist`
  String get enforceRoutesDesc {
    return Intl.message(
      'Ensure traffic is routed through the tunnel even when more specific routes exist',
      name: 'enforceRoutesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Exclude device communication`
  String get excludeDeviceCommunication {
    return Intl.message(
      'Exclude device communication',
      name: 'excludeDeviceCommunication',
      desc: '',
      args: [],
    );
  }

  /// `Allow device-to-device traffic such as AirDrop and AirPlay to bypass the tunnel`
  String get excludeDeviceCommunicationDesc {
    return Intl.message(
      'Allow device-to-device traffic such as AirDrop and AirPlay to bypass the tunnel',
      name: 'excludeDeviceCommunicationDesc',
      desc: '',
      args: [],
    );
  }

  /// `Hide timeout`
  String get hideUnavailable {
    return Intl.message(
      'Hide timeout',
      name: 'hideUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Show timeout`
  String get showUnavailable {
    return Intl.message(
      'Show timeout',
      name: 'showUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Show hidden`
  String get showHiddenGroups {
    return Intl.message(
      'Show hidden',
      name: 'showHiddenGroups',
      desc: '',
      args: [],
    );
  }

  /// `Restore hidden`
  String get restoreHiddenGroups {
    return Intl.message(
      'Restore hidden',
      name: 'restoreHiddenGroups',
      desc: '',
      args: [],
    );
  }

  /// `Network ID`
  String get networkId {
    return Intl.message('Network ID', name: 'networkId', desc: '', args: []);
  }

  /// `Role`
  String get role {
    return Intl.message('Role', name: 'role', desc: '', args: []);
  }

  /// `Version`
  String get version {
    return Intl.message('Version', name: 'version', desc: '', args: []);
  }

  /// `Endpoints`
  String get endpoints {
    return Intl.message('Endpoints', name: 'endpoints', desc: '', args: []);
  }

  /// `Online`
  String get online {
    return Intl.message('Online', name: 'online', desc: '', args: []);
  }

  /// `Offline`
  String get offline {
    return Intl.message('Offline', name: 'offline', desc: '', args: []);
  }

  /// `Routes`
  String get routes {
    return Intl.message('Routes', name: 'routes', desc: '', args: []);
  }

  /// `Access denied`
  String get accessDenied {
    return Intl.message(
      'Access denied',
      name: 'accessDenied',
      desc: '',
      args: [],
    );
  }

  /// `Network not found`
  String get networkNotFound {
    return Intl.message(
      'Network not found',
      name: 'networkNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Relayed`
  String get relayed {
    return Intl.message('Relayed', name: 'relayed', desc: '', args: []);
  }

  /// `Sign in`
  String get signIn {
    return Intl.message('Sign in', name: 'signIn', desc: '', args: []);
  }

  /// `Signed in`
  String get signedIn {
    return Intl.message('Signed in', name: 'signedIn', desc: '', args: []);
  }

  /// `Sign out`
  String get signOut {
    return Intl.message('Sign out', name: 'signOut', desc: '', args: []);
  }

  /// `Sign-in required`
  String get needsLogin {
    return Intl.message(
      'Sign-in required',
      name: 'needsLogin',
      desc: '',
      args: [],
    );
  }

  /// `Uninitialized`
  String get uninitialized {
    return Intl.message(
      'Uninitialized',
      name: 'uninitialized',
      desc: '',
      args: [],
    );
  }

  /// `Stopped`
  String get stopped {
    return Intl.message('Stopped', name: 'stopped', desc: '', args: []);
  }

  /// `Initialize`
  String get initialize {
    return Intl.message('Initialize', name: 'initialize', desc: '', args: []);
  }

  /// `Exit node`
  String get tailscaleExitNode {
    return Intl.message(
      'Exit node',
      name: 'tailscaleExitNode',
      desc: '',
      args: [],
    );
  }

  /// `Exit node available`
  String get tailscaleExitNodeAvailable {
    return Intl.message(
      'Exit node available',
      name: 'tailscaleExitNodeAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Key expired`
  String get tailscaleKeyExpired {
    return Intl.message(
      'Key expired',
      name: 'tailscaleKeyExpired',
      desc: '',
      args: [],
    );
  }

  /// `DNS name`
  String get tailscaleDnsName {
    return Intl.message(
      'DNS name',
      name: 'tailscaleDnsName',
      desc: '',
      args: [],
    );
  }

  /// `Key expiry`
  String get tailscaleKeyExpiry {
    return Intl.message(
      'Key expiry',
      name: 'tailscaleKeyExpiry',
      desc: '',
      args: [],
    );
  }

  /// `Last seen`
  String get tailscaleLastSeen {
    return Intl.message(
      'Last seen',
      name: 'tailscaleLastSeen',
      desc: '',
      args: [],
    );
  }

  /// `Active`
  String get tailscaleActive {
    return Intl.message('Active', name: 'tailscaleActive', desc: '', args: []);
  }

  /// `Node key`
  String get tailscaleNodeKey {
    return Intl.message(
      'Node key',
      name: 'tailscaleNodeKey',
      desc: '',
      args: [],
    );
  }

  /// `Tags`
  String get tailscaleTags {
    return Intl.message('Tags', name: 'tailscaleTags', desc: '', args: []);
  }

  /// `Subnets`
  String get tailscaleSubnets {
    return Intl.message(
      'Subnets',
      name: 'tailscaleSubnets',
      desc: '',
      args: [],
    );
  }

  /// `Endpoints`
  String get tailscaleEndpoints {
    return Intl.message(
      'Endpoints',
      name: 'tailscaleEndpoints',
      desc: '',
      args: [],
    );
  }

  /// `Current endpoint`
  String get tailscaleCurrentEndpoint {
    return Intl.message(
      'Current endpoint',
      name: 'tailscaleCurrentEndpoint',
      desc: '',
      args: [],
    );
  }

  /// `DERP relay`
  String get tailscaleRelay {
    return Intl.message(
      'DERP relay',
      name: 'tailscaleRelay',
      desc: '',
      args: [],
    );
  }

  /// `Last handshake`
  String get tailscaleLastHandshake {
    return Intl.message(
      'Last handshake',
      name: 'tailscaleLastHandshake',
      desc: '',
      args: [],
    );
  }

  /// `Health`
  String get tailscaleHealth {
    return Intl.message('Health', name: 'tailscaleHealth', desc: '', args: []);
  }

  /// `Health warnings`
  String get tailscaleHealthWarnings {
    return Intl.message(
      'Health warnings',
      name: 'tailscaleHealthWarnings',
      desc: '',
      args: [],
    );
  }

  /// `Device approval required`
  String get tailscaleNeedsMachineAuth {
    return Intl.message(
      'Device approval required',
      name: 'tailscaleNeedsMachineAuth',
      desc: '',
      args: [],
    );
  }

  /// `Networking`
  String get networking {
    return Intl.message('Networking', name: 'networking', desc: '', args: []);
  }

  /// `Error`
  String get networkingError {
    return Intl.message('Error', name: 'networkingError', desc: '', args: []);
  }

  /// `View status of P2P networks`
  String get networkingDesc {
    return Intl.message(
      'View status of P2P networks',
      name: 'networkingDesc',
      desc: '',
      args: [],
    );
  }

  /// `No P2P outbound in the current configuration`
  String get networkingNoOutbounds {
    return Intl.message(
      'No P2P outbound in the current configuration',
      name: 'networkingNoOutbounds',
      desc: '',
      args: [],
    );
  }

  /// `Peer ID`
  String get easyTierPeerId {
    return Intl.message('Peer ID', name: 'easyTierPeerId', desc: '', args: []);
  }

  /// `Instance ID`
  String get easyTierInstanceId {
    return Intl.message(
      'Instance ID',
      name: 'easyTierInstanceId',
      desc: '',
      args: [],
    );
  }

  /// `DNS zone`
  String get easyTierDnsZone {
    return Intl.message(
      'DNS zone',
      name: 'easyTierDnsZone',
      desc: '',
      args: [],
    );
  }

  /// `Next-hop peer ID`
  String get easyTierNextHop {
    return Intl.message(
      'Next-hop peer ID',
      name: 'easyTierNextHop',
      desc: '',
      args: [],
    );
  }

  /// `Route cost`
  String get easyTierRouteCost {
    return Intl.message(
      'Route cost',
      name: 'easyTierRouteCost',
      desc: '',
      args: [],
    );
  }

  /// `Transport protocol`
  String get easyTierProtocol {
    return Intl.message(
      'Transport protocol',
      name: 'easyTierProtocol',
      desc: '',
      args: [],
    );
  }

  /// `Local endpoint`
  String get easyTierLocalEndpoint {
    return Intl.message(
      'Local endpoint',
      name: 'easyTierLocalEndpoint',
      desc: '',
      args: [],
    );
  }

  /// `Remote endpoint`
  String get easyTierRemoteEndpoint {
    return Intl.message(
      'Remote endpoint',
      name: 'easyTierRemoteEndpoint',
      desc: '',
      args: [],
    );
  }

  /// `Packet loss`
  String get easyTierLossRate {
    return Intl.message(
      'Packet loss',
      name: 'easyTierLossRate',
      desc: '',
      args: [],
    );
  }

  /// `Received packets`
  String get easyTierRxPackets {
    return Intl.message(
      'Received packets',
      name: 'easyTierRxPackets',
      desc: '',
      args: [],
    );
  }

  /// `Sent packets`
  String get easyTierTxPackets {
    return Intl.message(
      'Sent packets',
      name: 'easyTierTxPackets',
      desc: '',
      args: [],
    );
  }

  /// `Listeners`
  String get easyTierListeners {
    return Intl.message(
      'Listeners',
      name: 'easyTierListeners',
      desc: '',
      args: [],
    );
  }

  /// `Minimum direct latency`
  String get easyTierMinDirectLatency {
    return Intl.message(
      'Minimum direct latency',
      name: 'easyTierMinDirectLatency',
      desc: '',
      args: [],
    );
  }

  /// `Connection latency`
  String get easyTierConnectionLatency {
    return Intl.message(
      'Connection latency',
      name: 'easyTierConnectionLatency',
      desc: '',
      args: [],
    );
  }

  /// `Path latency (hop-count first)`
  String get easyTierPathLatency {
    return Intl.message(
      'Path latency (hop-count first)',
      name: 'easyTierPathLatency',
      desc: '',
      args: [],
    );
  }

  /// `Path latency (latency first)`
  String get easyTierLatencyFirstPathLatency {
    return Intl.message(
      'Path latency (latency first)',
      name: 'easyTierLatencyFirstPathLatency',
      desc: '',
      args: [],
    );
  }

  /// `Public server`
  String get easyTierPublicServer {
    return Intl.message(
      'Public server',
      name: 'easyTierPublicServer',
      desc: '',
      args: [],
    );
  }

  /// `Feature flags`
  String get easyTierFeatureFlags {
    return Intl.message(
      'Feature flags',
      name: 'easyTierFeatureFlags',
      desc: '',
      args: [],
    );
  }

  /// `Enable RecvMsgX`
  String get recvMsgX {
    return Intl.message(
      'Enable RecvMsgX',
      name: 'recvMsgX',
      desc: '',
      args: [],
    );
  }

  /// `Receive packets in batches on Darwin`
  String get recvMsgXDesc {
    return Intl.message(
      'Receive packets in batches on Darwin',
      name: 'recvMsgXDesc',
      desc: '',
      args: [],
    );
  }

  /// `Enable SendMsgX`
  String get sendMsgX {
    return Intl.message(
      'Enable SendMsgX',
      name: 'sendMsgX',
      desc: '',
      args: [],
    );
  }

  /// `Send packets in batches on Darwin`
  String get sendMsgXDesc {
    return Intl.message(
      'Send packets in batches on Darwin',
      name: 'sendMsgXDesc',
      desc: '',
      args: [],
    );
  }

  /// `Heap objects`
  String get memoryHeapObjects {
    return Intl.message(
      'Heap objects',
      name: 'memoryHeapObjects',
      desc: '',
      args: [],
    );
  }

  /// `Unused heap spans`
  String get memoryHeapUnused {
    return Intl.message(
      'Unused heap spans',
      name: 'memoryHeapUnused',
      desc: '',
      args: [],
    );
  }

  /// `Retained idle heap`
  String get memoryHeapIdle {
    return Intl.message(
      'Retained idle heap',
      name: 'memoryHeapIdle',
      desc: '',
      args: [],
    );
  }

  /// `Returned to OS`
  String get memoryHeapReleased {
    return Intl.message(
      'Returned to OS',
      name: 'memoryHeapReleased',
      desc: '',
      args: [],
    );
  }

  /// `Stacks`
  String get memoryStacks {
    return Intl.message('Stacks', name: 'memoryStacks', desc: '', args: []);
  }

  /// `Runtime metadata`
  String get memoryMetadata {
    return Intl.message(
      'Runtime metadata',
      name: 'memoryMetadata',
      desc: '',
      args: [],
    );
  }

  /// `GC metadata`
  String get memoryGC {
    return Intl.message('GC metadata', name: 'memoryGC', desc: '', args: []);
  }

  /// `Other runtime memory`
  String get memoryOther {
    return Intl.message(
      'Other runtime memory',
      name: 'memoryOther',
      desc: '',
      args: [],
    );
  }

  /// `Go memory usage`
  String get memoryTotal {
    return Intl.message(
      'Go memory usage',
      name: 'memoryTotal',
      desc: '',
      args: [],
    );
  }

  /// `Clean up`
  String get memoryCleanup {
    return Intl.message('Clean up', name: 'memoryCleanup', desc: '', args: []);
  }

  /// `Unable to read memory. Retrying…`
  String get memoryReadFailed {
    return Intl.message(
      'Unable to read memory. Retrying…',
      name: 'memoryReadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Memory footprint`
  String get memoryFootprint {
    return Intl.message(
      'Memory footprint',
      name: 'memoryFootprint',
      desc: '',
      args: [],
    );
  }

  /// `App memory`
  String get memoryApp {
    return Intl.message('App memory', name: 'memoryApp', desc: '', args: []);
  }

  /// `View rules and matching statistics`
  String get rulesDesc {
    return Intl.message(
      'View rules and matching statistics',
      name: 'rulesDesc',
      desc: '',
      args: [],
    );
  }

  /// `Enabled`
  String get ruleEnabled {
    return Intl.message('Enabled', name: 'ruleEnabled', desc: '', args: []);
  }

  /// `Disabled`
  String get ruleDisabled {
    return Intl.message('Disabled', name: 'ruleDisabled', desc: '', args: []);
  }

  /// `Hits`
  String get ruleHits {
    return Intl.message('Hits', name: 'ruleHits', desc: '', args: []);
  }

  /// `Misses`
  String get ruleMisses {
    return Intl.message('Misses', name: 'ruleMisses', desc: '', args: []);
  }

  /// `Last hit`
  String get ruleLastHit {
    return Intl.message('Last hit', name: 'ruleLastHit', desc: '', args: []);
  }

  /// `Last miss`
  String get ruleLastMiss {
    return Intl.message('Last miss', name: 'ruleLastMiss', desc: '', args: []);
  }

  /// `Rule type`
  String get ruleType {
    return Intl.message('Rule type', name: 'ruleType', desc: '', args: []);
  }

  /// `Could not change the rule. The configuration may have changed; refresh and try again.`
  String get ruleUpdateFailed {
    return Intl.message(
      'Could not change the rule. The configuration may have changed; refresh and try again.',
      name: 'ruleUpdateFailed',
      desc: '',
      args: [],
    );
  }

  /// `Proxy provider`
  String get proxyProvider {
    return Intl.message(
      'Proxy provider',
      name: 'proxyProvider',
      desc: '',
      args: [],
    );
  }

  /// `Features`
  String get features {
    return Intl.message('Features', name: 'features', desc: '', args: []);
  }

  /// `Welcome back`
  String get zolnitWelcome {
    return Intl.message(
      'Welcome back',
      name: 'zolnitWelcome',
      desc: '',
      args: [],
    );
  }

  /// `Let connection feel simple.`
  String get zolnitTagline {
    return Intl.message(
      'Let connection feel simple.',
      name: 'zolnitTagline',
      desc: '',
      args: [],
    );
  }

  /// `Email`
  String get zolnitEmail {
    return Intl.message('Email', name: 'zolnitEmail', desc: '', args: []);
  }

  /// `Two-step verification`
  String get zolnitTwoStepVerification {
    return Intl.message(
      'Two-step verification',
      name: 'zolnitTwoStepVerification',
      desc: '',
      args: [],
    );
  }

  /// `Verification or recovery code`
  String get zolnitSecondFactorCode {
    return Intl.message(
      'Verification or recovery code',
      name: 'zolnitSecondFactorCode',
      desc: '',
      args: [],
    );
  }

  /// `This code is invalid, used, or expired. Try another code or sign in again.`
  String get zolnitSecondFactorRejected {
    return Intl.message(
      'This code is invalid, used, or expired. Try another code or sign in again.',
      name: 'zolnitSecondFactorRejected',
      desc: '',
      args: [],
    );
  }

  /// `Sign in with a passkey`
  String get zolnitSignInWithPasskey {
    return Intl.message(
      'Sign in with a passkey',
      name: 'zolnitSignInWithPasskey',
      desc: '',
      args: [],
    );
  }

  /// `Passkey sign-in failed. Try again or use your password.`
  String get zolnitPasskeyRejected {
    return Intl.message(
      'Passkey sign-in failed. Try again or use your password.',
      name: 'zolnitPasskeyRejected',
      desc: '',
      args: [],
    );
  }

  /// `Passkey sign-in cancelled.`
  String get zolnitPasskeyCancelled {
    return Intl.message(
      'Passkey sign-in cancelled.',
      name: 'zolnitPasskeyCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Sign in`
  String get zolnitSignIn {
    return Intl.message('Sign in', name: 'zolnitSignIn', desc: '', args: []);
  }

  /// `Sign out`
  String get zolnitSignOut {
    return Intl.message('Sign out', name: 'zolnitSignOut', desc: '', args: []);
  }

  /// `Connect`
  String get zolnitConnectAction {
    return Intl.message(
      'Connect',
      name: 'zolnitConnectAction',
      desc: '',
      args: [],
    );
  }

  /// `Disconnect`
  String get zolnitDisconnectAction {
    return Intl.message(
      'Disconnect',
      name: 'zolnitDisconnectAction',
      desc: '',
      args: [],
    );
  }

  /// `Disconnecting…`
  String get zolnitDisconnecting {
    return Intl.message(
      'Disconnecting…',
      name: 'zolnitDisconnecting',
      desc: '',
      args: [],
    );
  }

  /// `Restoring sign-in…`
  String get zolnitRestoringSession {
    return Intl.message(
      'Restoring sign-in…',
      name: 'zolnitRestoringSession',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit couldn't use your system keychain to keep you signed in. Unlock the keychain (on Linux, the login keyring), then try again.`
  String get zolnitSessionStorageUnavailable {
    return Intl.message(
      'ZolNit couldn\'t use your system keychain to keep you signed in. Unlock the keychain (on Linux, the login keyring), then try again.',
      name: 'zolnitSessionStorageUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Choose server`
  String get zolnitSelectServer {
    return Intl.message(
      'Choose server',
      name: 'zolnitSelectServer',
      desc: '',
      args: [],
    );
  }

  /// `Current plan`
  String get zolnitCurrentPlanLabel {
    return Intl.message(
      'Current plan',
      name: 'zolnitCurrentPlanLabel',
      desc: '',
      args: [],
    );
  }

  /// `Plans`
  String get zolnitPlans {
    return Intl.message('Plans', name: 'zolnitPlans', desc: '', args: []);
  }

  /// `Orders`
  String get zolnitOrders {
    return Intl.message('Orders', name: 'zolnitOrders', desc: '', args: []);
  }

  /// `Refresh`
  String get zolnitRefresh {
    return Intl.message('Refresh', name: 'zolnitRefresh', desc: '', args: []);
  }

  /// `Sync account data`
  String get zolnitSync {
    return Intl.message(
      'Sync account data',
      name: 'zolnitSync',
      desc: '',
      args: [],
    );
  }

  /// `Account data synced`
  String get zolnitSynced {
    return Intl.message(
      'Account data synced',
      name: 'zolnitSynced',
      desc: '',
      args: [],
    );
  }

  /// `Syncing account data…`
  String get zolnitSyncing {
    return Intl.message(
      'Syncing account data…',
      name: 'zolnitSyncing',
      desc: '',
      args: [],
    );
  }

  /// `No servers are available with your current plan.`
  String get zolnitNoNodes {
    return Intl.message(
      'No servers are available with your current plan.',
      name: 'zolnitNoNodes',
      desc: '',
      args: [],
    );
  }

  /// `No active plan`
  String get zolnitNoPlan {
    return Intl.message(
      'No active plan',
      name: 'zolnitNoPlan',
      desc: '',
      args: [],
    );
  }

  /// `No orders yet`
  String get zolnitNoOrders {
    return Intl.message(
      'No orders yet',
      name: 'zolnitNoOrders',
      desc: '',
      args: [],
    );
  }

  /// `Automatic renewal`
  String get zolnitRenewals {
    return Intl.message(
      'Automatic renewal',
      name: 'zolnitRenewals',
      desc: '',
      args: [],
    );
  }

  /// `No automatic renewal contracts`
  String get zolnitNoRenewals {
    return Intl.message(
      'No automatic renewal contracts',
      name: 'zolnitNoRenewals',
      desc: '',
      args: [],
    );
  }

  /// `Next renewal`
  String get zolnitNextRenewal {
    return Intl.message(
      'Next renewal',
      name: 'zolnitNextRenewal',
      desc: '',
      args: [],
    );
  }

  /// `Paid through`
  String get zolnitPaidThrough {
    return Intl.message(
      'Paid through',
      name: 'zolnitPaidThrough',
      desc: '',
      args: [],
    );
  }

  /// `Cancel automatic renewal`
  String get zolnitCancelRenewal {
    return Intl.message(
      'Cancel automatic renewal',
      name: 'zolnitCancelRenewal',
      desc: '',
      args: [],
    );
  }

  /// `Resume automatic renewal`
  String get zolnitResumeRenewal {
    return Intl.message(
      'Resume automatic renewal',
      name: 'zolnitResumeRenewal',
      desc: '',
      args: [],
    );
  }

  /// `Future automatic charges stop. An unpaid first order is also canceled. Access you have paid for stays as ZolNit confirms it.`
  String get zolnitCancelRenewalTip {
    return Intl.message(
      'Future automatic charges stop. An unpaid first order is also canceled. Access you have paid for stays as ZolNit confirms it.',
      name: 'zolnitCancelRenewalTip',
      desc: '',
      args: [],
    );
  }

  /// `Resume automatic charges under the authorized plan.`
  String get zolnitResumeRenewalTip {
    return Intl.message(
      'Resume automatic charges under the authorized plan.',
      name: 'zolnitResumeRenewalTip',
      desc: '',
      args: [],
    );
  }

  /// `Could not complete the request. Please try again.`
  String get zolnitFailure {
    return Intl.message(
      'Could not complete the request. Please try again.',
      name: 'zolnitFailure',
      desc: '',
      args: [],
    );
  }

  /// `Renewal details couldn't be loaded. Try again shortly.`
  String get zolnitBillingUnavailable {
    return Intl.message(
      'Renewal details couldn\'t be loaded. Try again shortly.',
      name: 'zolnitBillingUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Gifted access`
  String get zolnitGift {
    return Intl.message(
      'Gifted access',
      name: 'zolnitGift',
      desc: '',
      args: [],
    );
  }

  /// `Paid access`
  String get zolnitPaid {
    return Intl.message('Paid access', name: 'zolnitPaid', desc: '', args: []);
  }

  /// `Advanced settings`
  String get zolnitAdvanced {
    return Intl.message(
      'Advanced settings',
      name: 'zolnitAdvanced',
      desc: '',
      args: [],
    );
  }

  /// `Open ZolNit website`
  String get zolnitWebsite {
    return Intl.message(
      'Open ZolNit website',
      name: 'zolnitWebsite',
      desc: '',
      args: [],
    );
  }

  /// `Sign up or recover your password`
  String get zolnitLoginWebsite {
    return Intl.message(
      'Sign up or recover your password',
      name: 'zolnitLoginWebsite',
      desc: '',
      args: [],
    );
  }

  /// `Create order`
  String get zolnitBuy {
    return Intl.message('Create order', name: 'zolnitBuy', desc: '', args: []);
  }

  /// `Pay order`
  String get zolnitPay {
    return Intl.message('Pay order', name: 'zolnitPay', desc: '', args: []);
  }

  /// `Cancel order`
  String get zolnitCancelOrder {
    return Intl.message(
      'Cancel order',
      name: 'zolnitCancelOrder',
      desc: '',
      args: [],
    );
  }

  /// `Cancel this unpaid order?`
  String get zolnitCancelOrderTip {
    return Intl.message(
      'Cancel this unpaid order?',
      name: 'zolnitCancelOrderTip',
      desc: '',
      args: [],
    );
  }

  /// `This payment method can't be used right now. Choose another method or try again later.`
  String get zolnitPaymentUnavailable {
    return Intl.message(
      'This payment method can\'t be used right now. Choose another method or try again later.',
      name: 'zolnitPaymentUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Monthly`
  String get zolnitMonthly {
    return Intl.message('Monthly', name: 'zolnitMonthly', desc: '', args: []);
  }

  /// `Quarterly`
  String get zolnitQuarterly {
    return Intl.message(
      'Quarterly',
      name: 'zolnitQuarterly',
      desc: '',
      args: [],
    );
  }

  /// `Every six months`
  String get zolnitHalfYearly {
    return Intl.message(
      'Every six months',
      name: 'zolnitHalfYearly',
      desc: '',
      args: [],
    );
  }

  /// `Yearly`
  String get zolnitYearly {
    return Intl.message('Yearly', name: 'zolnitYearly', desc: '', args: []);
  }

  /// `Every two years`
  String get zolnitTwoYearly {
    return Intl.message(
      'Every two years',
      name: 'zolnitTwoYearly',
      desc: '',
      args: [],
    );
  }

  /// `Every three years`
  String get zolnitThreeYearly {
    return Intl.message(
      'Every three years',
      name: 'zolnitThreeYearly',
      desc: '',
      args: [],
    );
  }

  /// `One time`
  String get zolnitOneTime {
    return Intl.message('One time', name: 'zolnitOneTime', desc: '', args: []);
  }

  /// `Reset traffic`
  String get zolnitResetTraffic {
    return Intl.message(
      'Reset traffic',
      name: 'zolnitResetTraffic',
      desc: '',
      args: [],
    );
  }

  /// `Amount due`
  String get zolnitAmountDue {
    return Intl.message(
      'Amount due',
      name: 'zolnitAmountDue',
      desc: '',
      args: [],
    );
  }

  /// `Awaiting payment`
  String get zolnitPending {
    return Intl.message(
      'Awaiting payment',
      name: 'zolnitPending',
      desc: '',
      args: [],
    );
  }

  /// `Activating`
  String get zolnitActivating {
    return Intl.message(
      'Activating',
      name: 'zolnitActivating',
      desc: '',
      args: [],
    );
  }

  /// `Completed`
  String get zolnitCompleted {
    return Intl.message(
      'Completed',
      name: 'zolnitCompleted',
      desc: '',
      args: [],
    );
  }

  /// `Canceled`
  String get zolnitCanceled {
    return Intl.message('Canceled', name: 'zolnitCanceled', desc: '', args: []);
  }

  /// `Credited`
  String get zolnitCredited {
    return Intl.message('Credited', name: 'zolnitCredited', desc: '', args: []);
  }

  /// `No payment methods available`
  String get zolnitNoMethods {
    return Intl.message(
      'No payment methods available',
      name: 'zolnitNoMethods',
      desc: '',
      args: [],
    );
  }

  /// `Payment status`
  String get zolnitPaymentStatus {
    return Intl.message(
      'Payment status',
      name: 'zolnitPaymentStatus',
      desc: '',
      args: [],
    );
  }

  /// `Your servers update automatically from your account.`
  String get zolnitProfileSource {
    return Intl.message(
      'Your servers update automatically from your account.',
      name: 'zolnitProfileSource',
      desc: '',
      args: [],
    );
  }

  /// `Your order still needs confirmation after returning from payment.`
  String get zolnitPaymentReturn {
    return Intl.message(
      'Your order still needs confirmation after returning from payment.',
      name: 'zolnitPaymentReturn',
      desc: '',
      args: [],
    );
  }

  /// `Reference total (RMB)`
  String get zolnitReferenceAmount {
    return Intl.message(
      'Reference total (RMB)',
      name: 'zolnitReferenceAmount',
      desc: '',
      args: [],
    );
  }

  /// `The payment confirmation shows the actual SGD charge before you authorize it.`
  String get zolnitChargeCurrencyNotice {
    return Intl.message(
      'The payment confirmation shows the actual SGD charge before you authorize it.',
      name: 'zolnitChargeCurrencyNotice',
      desc: '',
      args: [],
    );
  }

  /// `First payment`
  String get zolnitFirstCharge {
    return Intl.message(
      'First payment',
      name: 'zolnitFirstCharge',
      desc: '',
      args: [],
    );
  }

  /// `Following payments`
  String get zolnitFollowingCharge {
    return Intl.message(
      'Following payments',
      name: 'zolnitFollowingCharge',
      desc: '',
      args: [],
    );
  }

  /// `I agree to continuous payments for this plan under the displayed first-payment and renewal terms.`
  String get zolnitRecurringConsent {
    return Intl.message(
      'I agree to continuous payments for this plan under the displayed first-payment and renewal terms.',
      name: 'zolnitRecurringConsent',
      desc: '',
      args: [],
    );
  }

  /// `A little closer to your world`
  String get zolnitLoginEyebrow {
    return Intl.message(
      'A little closer to your world',
      name: 'zolnitLoginEyebrow',
      desc: '',
      args: [],
    );
  }

  /// `Skip the complicated setup. Your world is one connection away.`
  String get zolnitLoginDescription {
    return Intl.message(
      'Skip the complicated setup. Your world is one connection away.',
      name: 'zolnitLoginDescription',
      desc: '',
      args: [],
    );
  }

  /// `Sign in to manage your plan and connections.`
  String get zolnitLoginSubtitle {
    return Intl.message(
      'Sign in to manage your plan and connections.',
      name: 'zolnitLoginSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Selected global routes`
  String get zolnitGlobalRoutes {
    return Intl.message(
      'Selected global routes',
      name: 'zolnitGlobalRoutes',
      desc: '',
      args: [],
    );
  }

  /// `Familiar on every screen`
  String get zolnitEveryScreen {
    return Intl.message(
      'Familiar on every screen',
      name: 'zolnitEveryScreen',
      desc: '',
      args: [],
    );
  }

  /// `Continuous monthly billing`
  String get zolnitMonthlyEnrollment {
    return Intl.message(
      'Continuous monthly billing',
      name: 'zolnitMonthlyEnrollment',
      desc: '',
      args: [],
    );
  }

  /// `Review the quote before authorizing automatic renewal.`
  String get zolnitQuoteBeforeConsent {
    return Intl.message(
      'Review the quote before authorizing automatic renewal.',
      name: 'zolnitQuoteBeforeConsent',
      desc: '',
      args: [],
    );
  }

  /// `View monthly quote`
  String get zolnitViewMonthlyQuote {
    return Intl.message(
      'View monthly quote',
      name: 'zolnitViewMonthlyQuote',
      desc: '',
      args: [],
    );
  }

  /// `Paid access starts after the first payment replaces the remaining gifted time.`
  String get zolnitGiftReplacement {
    return Intl.message(
      'Paid access starts after the first payment replaces the remaining gifted time.',
      name: 'zolnitGiftReplacement',
      desc: '',
      args: [],
    );
  }

  /// `The new plan starts after the first payment or remaining-value credit is confirmed.`
  String get zolnitPlanSwitch {
    return Intl.message(
      'The new plan starts after the first payment or remaining-value credit is confirmed.',
      name: 'zolnitPlanSwitch',
      desc: '',
      args: [],
    );
  }

  /// `You have a pending order. Continue paying or close it in Orders before placing another.`
  String get zolnitPendingOrder {
    return Intl.message(
      'You have a pending order. Continue paying or close it in Orders before placing another.',
      name: 'zolnitPendingOrder',
      desc: '',
      args: [],
    );
  }

  /// `This quote has expired. Refresh to continue.`
  String get zolnitQuoteExpired {
    return Intl.message(
      'This quote has expired. Refresh to continue.',
      name: 'zolnitQuoteExpired',
      desc: '',
      args: [],
    );
  }

  /// `A checkout is already in progress. Check its status in Account and do not submit it again.`
  String get zolnitCheckoutExists {
    return Intl.message(
      'A checkout is already in progress. Check its status in Account and do not submit it again.',
      name: 'zolnitCheckoutExists',
      desc: '',
      args: [],
    );
  }

  /// `The checkout is being prepared or verified. Try again shortly.`
  String get zolnitCheckoutProcessing {
    return Intl.message(
      'The checkout is being prepared or verified. Try again shortly.',
      name: 'zolnitCheckoutProcessing',
      desc: '',
      args: [],
    );
  }

  /// `Too many attempts. Please try again in a moment.`
  String get zolnitRateLimited {
    return Intl.message(
      'Too many attempts. Please try again in a moment.',
      name: 'zolnitRateLimited',
      desc: '',
      args: [],
    );
  }

  /// `Monthly billing is not available for this plan right now.`
  String get zolnitRecurringUnavailable {
    return Intl.message(
      'Monthly billing is not available for this plan right now.',
      name: 'zolnitRecurringUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `YOUR WORKSPACE`
  String get zolnitWorkspace {
    return Intl.message(
      'YOUR WORKSPACE',
      name: 'zolnitWorkspace',
      desc: '',
      args: [],
    );
  }

  /// `Help & support`
  String get zolnitHelpSupport {
    return Intl.message(
      'Help & support',
      name: 'zolnitHelpSupport',
      desc: '',
      args: [],
    );
  }

  /// `Preferences`
  String get zolnitPreferences {
    return Intl.message(
      'Preferences',
      name: 'zolnitPreferences',
      desc: '',
      args: [],
    );
  }

  /// `Inbox`
  String get zolnitInbox {
    return Intl.message('Inbox', name: 'zolnitInbox', desc: '', args: []);
  }

  /// `Notices`
  String get zolnitNotices {
    return Intl.message('Notices', name: 'zolnitNotices', desc: '', args: []);
  }

  /// `Hello, {name}.`
  String zolnitGreeting(Object name) {
    return Intl.message(
      'Hello, $name.',
      name: 'zolnitGreeting',
      desc: '',
      args: [name],
    );
  }

  /// `View your plan and available servers.`
  String get zolnitGreetingSub {
    return Intl.message(
      'View your plan and available servers.',
      name: 'zolnitGreetingSub',
      desc: '',
      args: [],
    );
  }

  /// `Not connected yet`
  String get zolnitNotConnected {
    return Intl.message(
      'Not connected yet',
      name: 'zolnitNotConnected',
      desc: '',
      args: [],
    );
  }

  /// `Ready to connect`
  String get zolnitConnectHeadline {
    return Intl.message(
      'Ready to connect',
      name: 'zolnitConnectHeadline',
      desc: '',
      args: [],
    );
  }

  /// `Connect with the servers included in your plan.`
  String get zolnitConnectSub {
    return Intl.message(
      'Connect with the servers included in your plan.',
      name: 'zolnitConnectSub',
      desc: '',
      args: [],
    );
  }

  /// `Smart routing`
  String get zolnitModeSmart {
    return Intl.message(
      'Smart routing',
      name: 'zolnitModeSmart',
      desc: '',
      args: [],
    );
  }

  /// `Global`
  String get zolnitModeGlobal {
    return Intl.message('Global', name: 'zolnitModeGlobal', desc: '', args: []);
  }

  /// `Could not switch modes. Please try again.`
  String get zolnitModeChangeFailed {
    return Intl.message(
      'Could not switch modes. Please try again.',
      name: 'zolnitModeChangeFailed',
      desc: '',
      args: [],
    );
  }

  /// `Selected`
  String get zolnitCurrentSelection {
    return Intl.message(
      'Selected',
      name: 'zolnitCurrentSelection',
      desc: '',
      args: [],
    );
  }

  /// `Recommended`
  String get zolnitRecommendedRoute {
    return Intl.message(
      'Recommended',
      name: 'zolnitRecommendedRoute',
      desc: '',
      args: [],
    );
  }

  /// `Safe mode never changes the system network.`
  String get zolnitSafeModeConnect {
    return Intl.message(
      'Safe mode never changes the system network.',
      name: 'zolnitSafeModeConnect',
      desc: '',
      args: [],
    );
  }

  /// `Active`
  String get zolnitStatusActive {
    return Intl.message(
      'Active',
      name: 'zolnitStatusActive',
      desc: '',
      args: [],
    );
  }

  /// `Expired`
  String get zolnitStatusExpired {
    return Intl.message(
      'Expired',
      name: 'zolnitStatusExpired',
      desc: '',
      args: [],
    );
  }

  /// `No plan`
  String get zolnitStatusNoPlan {
    return Intl.message(
      'No plan',
      name: 'zolnitStatusNoPlan',
      desc: '',
      args: [],
    );
  }

  /// `Used this cycle`
  String get zolnitTrafficUsed {
    return Intl.message(
      'Used this cycle',
      name: 'zolnitTrafficUsed',
      desc: '',
      args: [],
    );
  }

  /// `Resets in {days} days`
  String zolnitResetInDays(Object days) {
    return Intl.message(
      'Resets in $days days',
      name: 'zolnitResetInDays',
      desc: '',
      args: [days],
    );
  }

  /// `Expires {date}`
  String zolnitExpiresOn(Object date) {
    return Intl.message(
      'Expires $date',
      name: 'zolnitExpiresOn',
      desc: '',
      args: [date],
    );
  }

  /// `{days} days left`
  String zolnitDaysLeftLabel(Object days) {
    return Intl.message(
      '$days days left',
      name: 'zolnitDaysLeftLabel',
      desc: '',
      args: [days],
    );
  }

  /// `Renew plan`
  String get zolnitRenewPlan {
    return Intl.message(
      'Renew plan',
      name: 'zolnitRenewPlan',
      desc: '',
      args: [],
    );
  }

  /// `Choose a plan`
  String get zolnitSubscribePlan {
    return Intl.message(
      'Choose a plan',
      name: 'zolnitSubscribePlan',
      desc: '',
      args: [],
    );
  }

  /// `Traffic left`
  String get zolnitTrafficLeft {
    return Intl.message(
      'Traffic left',
      name: 'zolnitTrafficLeft',
      desc: '',
      args: [],
    );
  }

  /// `Plan validity`
  String get zolnitPlanValidity {
    return Intl.message(
      'Plan validity',
      name: 'zolnitPlanValidity',
      desc: '',
      args: [],
    );
  }

  /// `days`
  String get zolnitDaysUnit {
    return Intl.message('days', name: 'zolnitDaysUnit', desc: '', args: []);
  }

  /// `Devices online`
  String get zolnitOnlineDevices {
    return Intl.message(
      'Devices online',
      name: 'zolnitOnlineDevices',
      desc: '',
      args: [],
    );
  }

  /// `/ {count}`
  String zolnitOutOfDevices(Object count) {
    return Intl.message(
      '/ $count',
      name: 'zolnitOutOfDevices',
      desc: '',
      args: [count],
    );
  }

  /// `Recommended servers`
  String get zolnitRecommendedNodes {
    return Intl.message(
      'Recommended servers',
      name: 'zolnitRecommendedNodes',
      desc: '',
      args: [],
    );
  }

  /// `Servers included in your plan`
  String get zolnitRecommendedNodesSub {
    return Intl.message(
      'Servers included in your plan',
      name: 'zolnitRecommendedNodesSub',
      desc: '',
      args: [],
    );
  }

  /// `All servers`
  String get zolnitAllNodes {
    return Intl.message(
      'All servers',
      name: 'zolnitAllNodes',
      desc: '',
      args: [],
    );
  }

  /// `Server`
  String get zolnitNodeName {
    return Intl.message('Server', name: 'zolnitNodeName', desc: '', args: []);
  }

  /// `Latency`
  String get zolnitLatency {
    return Intl.message('Latency', name: 'zolnitLatency', desc: '', args: []);
  }

  /// `Select`
  String get zolnitSelectColumn {
    return Intl.message(
      'Select',
      name: 'zolnitSelectColumn',
      desc: '',
      args: [],
    );
  }

  /// `Latest notices`
  String get zolnitLatestNotices {
    return Intl.message(
      'Latest notices',
      name: 'zolnitLatestNotices',
      desc: '',
      args: [],
    );
  }

  /// `No notices yet`
  String get zolnitNoNotices {
    return Intl.message(
      'No notices yet',
      name: 'zolnitNoNotices',
      desc: '',
      args: [],
    );
  }

  /// `Plans`
  String get zolnitPlansHeadline {
    return Intl.message(
      'Plans',
      name: 'zolnitPlansHeadline',
      desc: '',
      args: [],
    );
  }

  /// `From everyday browsing to smooth streaming, pick the connection that fits you.`
  String get zolnitPlansSub {
    return Intl.message(
      'From everyday browsing to smooth streaming, pick the connection that fits you.',
      name: 'zolnitPlansSub',
      desc: '',
      args: [],
    );
  }

  /// `Current plan · {plan}`
  String zolnitCurrentPlanLine(Object plan) {
    return Intl.message(
      'Current plan · $plan',
      name: 'zolnitCurrentPlanLine',
      desc: '',
      args: [plan],
    );
  }

  /// `Expires {date}. Upgrade or renew right here.`
  String zolnitCurrentPlanHint(Object date) {
    return Intl.message(
      'Expires $date. Upgrade or renew right here.',
      name: 'zolnitCurrentPlanHint',
      desc: '',
      args: [date],
    );
  }

  /// `You have no active plan yet. Pick one below to get started.`
  String get zolnitNoCurrentPlanHint {
    return Intl.message(
      'You have no active plan yet. Pick one below to get started.',
      name: 'zolnitNoCurrentPlanHint',
      desc: '',
      args: [],
    );
  }

  /// `Save {percent}%`
  String zolnitSavePercent(Object percent) {
    return Intl.message(
      'Save $percent%',
      name: 'zolnitSavePercent',
      desc: '',
      args: [percent],
    );
  }

  /// `/ month`
  String get zolnitPerMonth {
    return Intl.message('/ month', name: 'zolnitPerMonth', desc: '', args: []);
  }

  /// `Billed monthly, an easy start`
  String get zolnitBilledMonthly {
    return Intl.message(
      'Billed monthly, an easy start',
      name: 'zolnitBilledMonthly',
      desc: '',
      args: [],
    );
  }

  /// `{amount} per {cycle}, paid at once`
  String zolnitBilledOnce(Object amount, Object cycle) {
    return Intl.message(
      '$amount per $cycle, paid at once',
      name: 'zolnitBilledOnce',
      desc: '',
      args: [amount, cycle],
    );
  }

  /// `quarter`
  String get zolnitCycleQuarter {
    return Intl.message(
      'quarter',
      name: 'zolnitCycleQuarter',
      desc: '',
      args: [],
    );
  }

  /// `half year`
  String get zolnitCycleHalfYear {
    return Intl.message(
      'half year',
      name: 'zolnitCycleHalfYear',
      desc: '',
      args: [],
    );
  }

  /// `year`
  String get zolnitCycleYear {
    return Intl.message('year', name: 'zolnitCycleYear', desc: '', args: []);
  }

  /// `two years`
  String get zolnitCycleTwoYears {
    return Intl.message(
      'two years',
      name: 'zolnitCycleTwoYears',
      desc: '',
      args: [],
    );
  }

  /// `three years`
  String get zolnitCycleThreeYears {
    return Intl.message(
      'three years',
      name: 'zolnitCycleThreeYears',
      desc: '',
      args: [],
    );
  }

  /// `{gb} GB of high-speed data per month`
  String zolnitFeatureTraffic(Object gb) {
    return Intl.message(
      '$gb GB of high-speed data per month',
      name: 'zolnitFeatureTraffic',
      desc: '',
      args: [gb],
    );
  }

  /// `Up to {count} devices online at once`
  String zolnitFeatureDevices(Object count) {
    return Intl.message(
      'Up to $count devices online at once',
      name: 'zolnitFeatureDevices',
      desc: '',
      args: [count],
    );
  }

  /// `Speed up to {mbps} Mbps`
  String zolnitFeatureSpeed(Object mbps) {
    return Intl.message(
      'Speed up to $mbps Mbps',
      name: 'zolnitFeatureSpeed',
      desc: '',
      args: [mbps],
    );
  }

  /// `Choose plan`
  String get zolnitChoosePlan {
    return Intl.message(
      'Choose plan',
      name: 'zolnitChoosePlan',
      desc: '',
      args: [],
    );
  }

  /// `Renew current plan`
  String get zolnitRenewCurrent {
    return Intl.message(
      'Renew current plan',
      name: 'zolnitRenewCurrent',
      desc: '',
      args: [],
    );
  }

  /// `Current plan`
  String get zolnitCurrentBadge {
    return Intl.message(
      'Current plan',
      name: 'zolnitCurrentBadge',
      desc: '',
      args: [],
    );
  }

  /// `My space`
  String get zolnitMySpace {
    return Intl.message('My space', name: 'zolnitMySpace', desc: '', args: []);
  }

  /// `Servers`
  String get zolnitNodesHeadline {
    return Intl.message(
      'Servers',
      name: 'zolnitNodesHeadline',
      desc: '',
      args: [],
    );
  }

  /// `Servers are managed and updated from your account.`
  String get zolnitNodesSubtitle {
    return Intl.message(
      'Servers are managed and updated from your account.',
      name: 'zolnitNodesSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `All regions`
  String get zolnitAllRegions {
    return Intl.message(
      'All regions',
      name: 'zolnitAllRegions',
      desc: '',
      args: [],
    );
  }

  /// `Search servers or regions`
  String get zolnitSearchNodes {
    return Intl.message(
      'Search servers or regions',
      name: 'zolnitSearchNodes',
      desc: '',
      args: [],
    );
  }

  /// `Show failed servers`
  String get zolnitShowFailedNodes {
    return Intl.message(
      'Show failed servers',
      name: 'zolnitShowFailedNodes',
      desc: '',
      args: [],
    );
  }

  /// `Servers that failed the check are hidden.`
  String get zolnitFailedNodesHidden {
    return Intl.message(
      'Servers that failed the check are hidden.',
      name: 'zolnitFailedNodesHidden',
      desc: '',
      args: [],
    );
  }

  /// `No matching servers.`
  String get zolnitNoMatchingNodes {
    return Intl.message(
      'No matching servers.',
      name: 'zolnitNoMatchingNodes',
      desc: '',
      args: [],
    );
  }

  /// `Data counts {rate}×`
  String zolnitNodeMultiplier(Object rate) {
    return Intl.message(
      'Data counts $rate×',
      name: 'zolnitNodeMultiplier',
      desc: '',
      args: [rate],
    );
  }

  /// `Your available servers update automatically with your plan.`
  String get zolnitNodeSyncHint {
    return Intl.message(
      'Your available servers update automatically with your plan.',
      name: 'zolnitNodeSyncHint',
      desc: '',
      args: [],
    );
  }

  /// `Servers: {count}`
  String zolnitNodesCount(Object count) {
    return Intl.message(
      'Servers: $count',
      name: 'zolnitNodesCount',
      desc: '',
      args: [count],
    );
  }

  /// `My account`
  String get zolnitAccountTitle {
    return Intl.message(
      'My account',
      name: 'zolnitAccountTitle',
      desc: '',
      args: [],
    );
  }

  /// `View account details and orders.`
  String get zolnitAccountSubtitle {
    return Intl.message(
      'View account details and orders.',
      name: 'zolnitAccountSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Account balance`
  String get zolnitBalance {
    return Intl.message(
      'Account balance',
      name: 'zolnitBalance',
      desc: '',
      args: [],
    );
  }

  /// `Login password`
  String get zolnitAccountPassword {
    return Intl.message(
      'Login password',
      name: 'zolnitAccountPassword',
      desc: '',
      args: [],
    );
  }

  /// `Change password`
  String get zolnitChangePassword {
    return Intl.message(
      'Change password',
      name: 'zolnitChangePassword',
      desc: '',
      args: [],
    );
  }

  /// `Current password`
  String get zolnitOldPassword {
    return Intl.message(
      'Current password',
      name: 'zolnitOldPassword',
      desc: '',
      args: [],
    );
  }

  /// `New password`
  String get zolnitNewPassword {
    return Intl.message(
      'New password',
      name: 'zolnitNewPassword',
      desc: '',
      args: [],
    );
  }

  /// `Password updated.`
  String get zolnitPasswordUpdated {
    return Intl.message(
      'Password updated.',
      name: 'zolnitPasswordUpdated',
      desc: '',
      args: [],
    );
  }

  /// `Enter your current password and a different new password of at least eight characters.`
  String get zolnitPasswordInvalid {
    return Intl.message(
      'Enter your current password and a different new password of at least eight characters.',
      name: 'zolnitPasswordInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Login sessions`
  String get zolnitDevicesTitle {
    return Intl.message(
      'Login sessions',
      name: 'zolnitDevicesTitle',
      desc: '',
      args: [],
    );
  }

  /// `Review your login history and sign out of sessions you no longer use.`
  String get zolnitDevicesHint {
    return Intl.message(
      'Review your login history and sign out of sessions you no longer use.',
      name: 'zolnitDevicesHint',
      desc: '',
      args: [],
    );
  }

  /// `No login sessions to show.`
  String get zolnitNoDevices {
    return Intl.message(
      'No login sessions to show.',
      name: 'zolnitNoDevices',
      desc: '',
      args: [],
    );
  }

  /// `Login session`
  String get zolnitUnknownDevice {
    return Intl.message(
      'Login session',
      name: 'zolnitUnknownDevice',
      desc: '',
      args: [],
    );
  }

  /// `Login session #{id}`
  String zolnitLoginSession(Object id) {
    return Intl.message(
      'Login session #$id',
      name: 'zolnitLoginSession',
      desc: '',
      args: [id],
    );
  }

  /// `Created`
  String get zolnitSessionCreated {
    return Intl.message(
      'Created',
      name: 'zolnitSessionCreated',
      desc: '',
      args: [],
    );
  }

  /// `Last active`
  String get zolnitSessionLastActive {
    return Intl.message(
      'Last active',
      name: 'zolnitSessionLastActive',
      desc: '',
      args: [],
    );
  }

  /// `Sign out of this session`
  String get zolnitRevokeDevice {
    return Intl.message(
      'Sign out of this session',
      name: 'zolnitRevokeDevice',
      desc: '',
      args: [],
    );
  }

  /// `Sign out of this session? It may be your current session. You will need to sign in again to use it.`
  String get zolnitRevokeDeviceTip {
    return Intl.message(
      'Sign out of this session? It may be your current session. You will need to sign in again to use it.',
      name: 'zolnitRevokeDeviceTip',
      desc: '',
      args: [],
    );
  }

  /// `Login session ended.`
  String get zolnitRevokeDeviceDone {
    return Intl.message(
      'Login session ended.',
      name: 'zolnitRevokeDeviceDone',
      desc: '',
      args: [],
    );
  }

  /// `Unable to load login sessions right now. Please try again.`
  String get zolnitDevicesUnavailable {
    return Intl.message(
      'Unable to load login sessions right now. Please try again.',
      name: 'zolnitDevicesUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `View activation and renewal orders`
  String get zolnitAccountOrdersHint {
    return Intl.message(
      'View activation and renewal orders',
      name: 'zolnitAccountOrdersHint',
      desc: '',
      args: [],
    );
  }

  /// `Get help`
  String get zolnitAccountHelpHint {
    return Intl.message(
      'Get help',
      name: 'zolnitAccountHelpHint',
      desc: '',
      args: [],
    );
  }

  /// `Startup, appearance and language`
  String get zolnitAccountPreferencesHint {
    return Intl.message(
      'Startup, appearance and language',
      name: 'zolnitAccountPreferencesHint',
      desc: '',
      args: [],
    );
  }

  /// `Startup, connection, appearance and language.`
  String get zolnitPreferencesSubtitle {
    return Intl.message(
      'Startup, connection, appearance and language.',
      name: 'zolnitPreferencesSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Launch ZolNit at startup`
  String get zolnitStartOnBoot {
    return Intl.message(
      'Launch ZolNit at startup',
      name: 'zolnitStartOnBoot',
      desc: '',
      args: [],
    );
  }

  /// `Have ZolNit ready as soon as your device turns on.`
  String get zolnitStartOnBootHint {
    return Intl.message(
      'Have ZolNit ready as soon as your device turns on.',
      name: 'zolnitStartOnBootHint',
      desc: '',
      args: [],
    );
  }

  /// `Connect automatically on launch`
  String get zolnitConnectOnLaunch {
    return Intl.message(
      'Connect automatically on launch',
      name: 'zolnitConnectOnLaunch',
      desc: '',
      args: [],
    );
  }

  /// `Connect to the server you used last time when the app starts.`
  String get zolnitConnectOnLaunchHint {
    return Intl.message(
      'Connect to the server you used last time when the app starts.',
      name: 'zolnitConnectOnLaunchHint',
      desc: '',
      args: [],
    );
  }

  /// `Safe mode keeps your preferences but won't connect automatically or change system network settings.`
  String get zolnitPreferencesSafeHint {
    return Intl.message(
      'Safe mode keeps your preferences but won\'t connect automatically or change system network settings.',
      name: 'zolnitPreferencesSafeHint',
      desc: '',
      args: [],
    );
  }

  /// `Email verification code`
  String get zolnitEmailVerificationCode {
    return Intl.message(
      'Email verification code',
      name: 'zolnitEmailVerificationCode',
      desc: '',
      args: [],
    );
  }

  /// `Send code`
  String get zolnitSendEmailCode {
    return Intl.message(
      'Send code',
      name: 'zolnitSendEmailCode',
      desc: '',
      args: [],
    );
  }

  /// `Code sent`
  String get zolnitEmailCodeSent {
    return Intl.message(
      'Code sent',
      name: 'zolnitEmailCodeSent',
      desc: '',
      args: [],
    );
  }

  /// `I accept the Terms of Service`
  String get zolnitAcceptRegistrationTerms {
    return Intl.message(
      'I accept the Terms of Service',
      name: 'zolnitAcceptRegistrationTerms',
      desc: '',
      args: [],
    );
  }

  /// `Read the Terms of Service`
  String get zolnitReadRegistrationTerms {
    return Intl.message(
      'Read the Terms of Service',
      name: 'zolnitReadRegistrationTerms',
      desc: '',
      args: [],
    );
  }

  /// `Sign up`
  String get zolnitRegister {
    return Intl.message('Sign up', name: 'zolnitRegister', desc: '', args: []);
  }

  /// `Forgot password?`
  String get zolnitForgotPassword {
    return Intl.message(
      'Forgot password?',
      name: 'zolnitForgotPassword',
      desc: '',
      args: [],
    );
  }

  /// `Register on the website in the app. You’ll be signed in automatically when you finish.`
  String get zolnitRegistrationWebsiteHint {
    return Intl.message(
      'Register on the website in the app. You’ll be signed in automatically when you finish.',
      name: 'zolnitRegistrationWebsiteHint',
      desc: '',
      args: [],
    );
  }

  /// `Account info`
  String get zolnitTabAccount {
    return Intl.message(
      'Account info',
      name: 'zolnitTabAccount',
      desc: '',
      args: [],
    );
  }

  /// `Orders and renewals`
  String get zolnitOrdersAndRenewals {
    return Intl.message(
      'Orders and renewals',
      name: 'zolnitOrdersAndRenewals',
      desc: '',
      args: [],
    );
  }

  /// `Invite rewards`
  String get zolnitInviteRewards {
    return Intl.message(
      'Invite rewards',
      name: 'zolnitInviteRewards',
      desc: '',
      args: [],
    );
  }

  /// `Help and support`
  String get zolnitHelpAndCustomerSupport {
    return Intl.message(
      'Help and support',
      name: 'zolnitHelpAndCustomerSupport',
      desc: '',
      args: [],
    );
  }

  /// `Orders`
  String get zolnitTabOrders {
    return Intl.message('Orders', name: 'zolnitTabOrders', desc: '', args: []);
  }

  /// `Invite & earn`
  String get zolnitTabInvite {
    return Intl.message(
      'Invite & earn',
      name: 'zolnitTabInvite',
      desc: '',
      args: [],
    );
  }

  /// `Share the connection, earn a bonus.`
  String get zolnitInviteHeadline {
    return Intl.message(
      'Share the connection, earn a bonus.',
      name: 'zolnitInviteHeadline',
      desc: '',
      args: [],
    );
  }

  /// `Invite friends to register and subscribe through your link.`
  String get zolnitInviteSubtitle {
    return Intl.message(
      'Invite friends to register and subscribe through your link.',
      name: 'zolnitInviteSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Share your invite`
  String get zolnitInviteShare {
    return Intl.message(
      'Share your invite',
      name: 'zolnitInviteShare',
      desc: '',
      args: [],
    );
  }

  /// `Friends register with your link. You earn a reward after they subscribe.`
  String get zolnitInviteShareHint {
    return Intl.message(
      'Friends register with your link. You earn a reward after they subscribe.',
      name: 'zolnitInviteShareHint',
      desc: '',
      args: [],
    );
  }

  /// `Invite code`
  String get zolnitInviteCode {
    return Intl.message(
      'Invite code',
      name: 'zolnitInviteCode',
      desc: '',
      args: [],
    );
  }

  /// `Invite link`
  String get zolnitInviteLink {
    return Intl.message(
      'Invite link',
      name: 'zolnitInviteLink',
      desc: '',
      args: [],
    );
  }

  /// `Invite link copied`
  String get zolnitInviteCopied {
    return Intl.message(
      'Invite link copied',
      name: 'zolnitInviteCopied',
      desc: '',
      args: [],
    );
  }

  /// `Invite code copied`
  String get zolnitInviteCodeCopied {
    return Intl.message(
      'Invite code copied',
      name: 'zolnitInviteCodeCopied',
      desc: '',
      args: [],
    );
  }

  /// `Create invite code`
  String get zolnitInviteCreateCode {
    return Intl.message(
      'Create invite code',
      name: 'zolnitInviteCreateCode',
      desc: '',
      args: [],
    );
  }

  /// `Invite rules`
  String get zolnitInviteRules {
    return Intl.message(
      'Invite rules',
      name: 'zolnitInviteRules',
      desc: '',
      args: [],
    );
  }

  /// `Registered`
  String get zolnitInviteRegistered {
    return Intl.message(
      'Registered',
      name: 'zolnitInviteRegistered',
      desc: '',
      args: [],
    );
  }

  /// `Confirmed commission`
  String get zolnitInviteCommissionConfirmed {
    return Intl.message(
      'Confirmed commission',
      name: 'zolnitInviteCommissionConfirmed',
      desc: '',
      args: [],
    );
  }

  /// `Pending commission`
  String get zolnitInviteCommissionPending {
    return Intl.message(
      'Pending commission',
      name: 'zolnitInviteCommissionPending',
      desc: '',
      args: [],
    );
  }

  /// `Commission rate`
  String get zolnitInviteCommissionRate {
    return Intl.message(
      'Commission rate',
      name: 'zolnitInviteCommissionRate',
      desc: '',
      args: [],
    );
  }

  /// `Cashback rate`
  String get zolnitInviteCashbackRate {
    return Intl.message(
      'Cashback rate',
      name: 'zolnitInviteCashbackRate',
      desc: '',
      args: [],
    );
  }

  /// `Available commission`
  String get zolnitInviteCommissionAvailable {
    return Intl.message(
      'Available commission',
      name: 'zolnitInviteCommissionAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Invite your friends to get started.`
  String get zolnitInviteNoData {
    return Intl.message(
      'Invite your friends to get started.',
      name: 'zolnitInviteNoData',
      desc: '',
      args: [],
    );
  }

  /// `Could not create the invite code. Please try again.`
  String get zolnitInviteCreateFailed {
    return Intl.message(
      'Could not create the invite code. Please try again.',
      name: 'zolnitInviteCreateFailed',
      desc: '',
      args: [],
    );
  }

  /// `Unable to load invite data right now. Please try again.`
  String get zolnitInviteLoadFailed {
    return Intl.message(
      'Unable to load invite data right now. Please try again.',
      name: 'zolnitInviteLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `people`
  String get zolnitInvitePeople {
    return Intl.message(
      'people',
      name: 'zolnitInvitePeople',
      desc: '',
      args: [],
    );
  }

  /// `Copy link`
  String get zolnitCopyLink {
    return Intl.message(
      'Copy link',
      name: 'zolnitCopyLink',
      desc: '',
      args: [],
    );
  }

  /// `Copy code`
  String get zolnitCopyCode {
    return Intl.message(
      'Copy code',
      name: 'zolnitCopyCode',
      desc: '',
      args: [],
    );
  }

  /// `Email or password is incorrect. Try again.`
  String get zolnitSignInRejected {
    return Intl.message(
      'Email or password is incorrect. Try again.',
      name: 'zolnitSignInRejected',
      desc: '',
      args: [],
    );
  }

  /// `Sign-in expired. Sign in again.`
  String get zolnitSessionExpired {
    return Intl.message(
      'Sign-in expired. Sign in again.',
      name: 'zolnitSessionExpired',
      desc: '',
      args: [],
    );
  }

  /// `Safe mode`
  String get zolnitSafeMode {
    return Intl.message(
      'Safe mode',
      name: 'zolnitSafeMode',
      desc: '',
      args: [],
    );
  }

  /// `The connection page is unavailable. Try again.`
  String get zolnitConnectionPageUnavailable {
    return Intl.message(
      'The connection page is unavailable. Try again.',
      name: 'zolnitConnectionPageUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Quote`
  String get zolnitQuoteLabel {
    return Intl.message('Quote', name: 'zolnitQuoteLabel', desc: '', args: []);
  }

  /// `The quote is unavailable. Try again.`
  String get zolnitQuoteUnavailable {
    return Intl.message(
      'The quote is unavailable. Try again.',
      name: 'zolnitQuoteUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Authorize monthly billing`
  String get zolnitAuthorizeMonthly {
    return Intl.message(
      'Authorize monthly billing',
      name: 'zolnitAuthorizeMonthly',
      desc: '',
      args: [],
    );
  }

  /// `Cancel your current plan's automatic renewal in Account before starting monthly billing for another plan.`
  String get zolnitExistingRenewal {
    return Intl.message(
      'Cancel your current plan\'s automatic renewal in Account before starting monthly billing for another plan.',
      name: 'zolnitExistingRenewal',
      desc: '',
      args: [],
    );
  }

  /// `Manage automatic renewal`
  String get zolnitManageRenewals {
    return Intl.message(
      'Manage automatic renewal',
      name: 'zolnitManageRenewals',
      desc: '',
      args: [],
    );
  }

  /// `Fetch connection configuration`
  String get zolnitBundleFetchHint {
    return Intl.message(
      'Fetch connection configuration',
      name: 'zolnitBundleFetchHint',
      desc: '',
      args: [],
    );
  }

  /// `Automatic server choice is out of date. Refresh to update it; manual and direct choices remain available.`
  String get zolnitBundleExpired {
    return Intl.message(
      'Automatic server choice is out of date. Refresh to update it; manual and direct choices remain available.',
      name: 'zolnitBundleExpired',
      desc: '',
      args: [],
    );
  }

  /// `Connection information can't be updated right now.`
  String get zolnitBundleRefreshFailed {
    return Intl.message(
      'Connection information can\'t be updated right now.',
      name: 'zolnitBundleRefreshFailed',
      desc: '',
      args: [],
    );
  }

  /// `Connection configuration is unavailable for this account. Check the plan and traffic allowance.`
  String get zolnitBundleForbidden {
    return Intl.message(
      'Connection configuration is unavailable for this account. Check the plan and traffic allowance.',
      name: 'zolnitBundleForbidden',
      desc: '',
      args: [],
    );
  }

  /// `Connection configuration validation failed. Automatic selection is paused.`
  String get zolnitBundleInvalid {
    return Intl.message(
      'Connection configuration validation failed. Automatic selection is paused.',
      name: 'zolnitBundleInvalid',
      desc: '',
      args: [],
    );
  }

  /// `The VPN configuration could not be verified. Select Connect to fetch it again.`
  String get zolnitBundleInvalidWhenStopped {
    return Intl.message(
      'The VPN configuration could not be verified. Select Connect to fetch it again.',
      name: 'zolnitBundleInvalidWhenStopped',
      desc: '',
      args: [],
    );
  }

  /// `Connection settings couldn't be loaded. Try again shortly.`
  String get zolnitBundleUnavailable {
    return Intl.message(
      'Connection settings couldn\'t be loaded. Try again shortly.',
      name: 'zolnitBundleUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `No routes for automatic selection.`
  String get zolnitBundleNoCandidates {
    return Intl.message(
      'No routes for automatic selection.',
      name: 'zolnitBundleNoCandidates',
      desc: '',
      args: [],
    );
  }

  /// `AI services`
  String get zolnitAiService {
    return Intl.message(
      'AI services',
      name: 'zolnitAiService',
      desc: '',
      args: [],
    );
  }

  /// `Streaming`
  String get zolnitMediaService {
    return Intl.message(
      'Streaming',
      name: 'zolnitMediaService',
      desc: '',
      args: [],
    );
  }

  /// `Connection mode`
  String get zolnitConnectionModeLabel {
    return Intl.message(
      'Connection mode',
      name: 'zolnitConnectionModeLabel',
      desc: '',
      args: [],
    );
  }

  /// `Current route`
  String get zolnitCurrentRouteHeading {
    return Intl.message(
      'Current route',
      name: 'zolnitCurrentRouteHeading',
      desc: '',
      args: [],
    );
  }

  /// `Available routes`
  String get zolnitAvailableRoutes {
    return Intl.message(
      'Available routes',
      name: 'zolnitAvailableRoutes',
      desc: '',
      args: [],
    );
  }

  /// `Current route: {node}`
  String zolnitRouteCurrent(String node) {
    return Intl.message(
      'Current route: $node',
      name: 'zolnitRouteCurrent',
      desc: '',
      args: [node],
    );
  }

  /// `No route available`
  String get zolnitRouteUnavailable {
    return Intl.message(
      'No route available',
      name: 'zolnitRouteUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Automatic routing is still being validated. Manual and direct choices are available.`
  String get zolnitBundleAutomaticPending {
    return Intl.message(
      'Automatic routing is still being validated. Manual and direct choices are available.',
      name: 'zolnitBundleAutomaticPending',
      desc: '',
      args: [],
    );
  }

  /// `Subscribe with App Store`
  String get zolnitAppleSubscribe {
    return Intl.message(
      'Subscribe with App Store',
      name: 'zolnitAppleSubscribe',
      desc: '',
      args: [],
    );
  }

  /// `Auto-renewing App Store subscription`
  String get zolnitAppleAutoRenewal {
    return Intl.message(
      'Auto-renewing App Store subscription',
      name: 'zolnitAppleAutoRenewal',
      desc: '',
      args: [],
    );
  }

  /// `The subscription renews automatically at the displayed App Store price until you cancel it in App Store subscriptions.`
  String get zolnitAppleConsent {
    return Intl.message(
      'The subscription renews automatically at the displayed App Store price until you cancel it in App Store subscriptions.',
      name: 'zolnitAppleConsent',
      desc: '',
      args: [],
    );
  }

  /// `Restore App Store purchases`
  String get zolnitAppleRestore {
    return Intl.message(
      'Restore App Store purchases',
      name: 'zolnitAppleRestore',
      desc: '',
      args: [],
    );
  }

  /// `Manage App Store subscriptions`
  String get zolnitAppleManage {
    return Intl.message(
      'Manage App Store subscriptions',
      name: 'zolnitAppleManage',
      desc: '',
      args: [],
    );
  }

  /// `App Store purchases are not available for this plan.`
  String get zolnitAppleUnavailable {
    return Intl.message(
      'App Store purchases are not available for this plan.',
      name: 'zolnitAppleUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Confirming your App Store purchase. This can take a moment.`
  String get zolnitApplePending {
    return Intl.message(
      'Confirming your App Store purchase. This can take a moment.',
      name: 'zolnitApplePending',
      desc: '',
      args: [],
    );
  }

  /// `Return route`
  String get zolnitReturnRoute {
    return Intl.message(
      'Return route',
      name: 'zolnitReturnRoute',
      desc: '',
      args: [],
    );
  }

  /// `Direct to China`
  String get zolnitReturnDirect {
    return Intl.message(
      'Direct to China',
      name: 'zolnitReturnDirect',
      desc: '',
      args: [],
    );
  }

  /// `Hong Kong preferred`
  String get zolnitReturnHkLite {
    return Intl.message(
      'Hong Kong preferred',
      name: 'zolnitReturnHkLite',
      desc: '',
      args: [],
    );
  }

  /// `Hong Kong optimized`
  String get zolnitReturnHkOptimized {
    return Intl.message(
      'Hong Kong optimized',
      name: 'zolnitReturnHkOptimized',
      desc: '',
      args: [],
    );
  }

  /// `Enable China routing`
  String get zolnitReturnEnabled {
    return Intl.message(
      'Enable China routing',
      name: 'zolnitReturnEnabled',
      desc: '',
      args: [],
    );
  }

  /// `Local direct connection`
  String get zolnitReturnLocal {
    return Intl.message(
      'Local direct connection',
      name: 'zolnitReturnLocal',
      desc: '',
      args: [],
    );
  }

  /// `remaining`
  String get zolnitTrafficLeftShort {
    return Intl.message(
      'remaining',
      name: 'zolnitTrafficLeftShort',
      desc: '',
      args: [],
    );
  }

  /// `Connection problem`
  String get zolnitConnectionIssue {
    return Intl.message(
      'Connection problem',
      name: 'zolnitConnectionIssue',
      desc: '',
      args: [],
    );
  }

  /// `Online payment`
  String get zolnitOnlinePayment {
    return Intl.message(
      'Online payment',
      name: 'zolnitOnlinePayment',
      desc: '',
      args: [],
    );
  }

  /// `One-time purchase`
  String get zolnitSinglePurchase {
    return Intl.message(
      'One-time purchase',
      name: 'zolnitSinglePurchase',
      desc: '',
      args: [],
    );
  }

  /// `One payment. No automatic renewal.`
  String get zolnitManualPayment {
    return Intl.message(
      'One payment. No automatic renewal.',
      name: 'zolnitManualPayment',
      desc: '',
      args: [],
    );
  }

  /// `Plan details`
  String get zolnitPlanDetails {
    return Intl.message(
      'Plan details',
      name: 'zolnitPlanDetails',
      desc: '',
      args: [],
    );
  }

  /// `Automatic renewal off`
  String get zolnitRenewalOff {
    return Intl.message(
      'Automatic renewal off',
      name: 'zolnitRenewalOff',
      desc: '',
      args: [],
    );
  }

  /// `Automatic renewal is off. Your paid access remains valid. You can resume renewal or make a one-time purchase.`
  String get zolnitRenewalOffHint {
    return Intl.message(
      'Automatic renewal is off. Your paid access remains valid. You can resume renewal or make a one-time purchase.',
      name: 'zolnitRenewalOffHint',
      desc: '',
      args: [],
    );
  }

  /// `Automatic renewal on`
  String get zolnitRenewalActive {
    return Intl.message(
      'Automatic renewal on',
      name: 'zolnitRenewalActive',
      desc: '',
      args: [],
    );
  }

  /// `Awaiting completion`
  String get zolnitRenewalPending {
    return Intl.message(
      'Awaiting completion',
      name: 'zolnitRenewalPending',
      desc: '',
      args: [],
    );
  }

  /// `Ended`
  String get zolnitRenewalEnded {
    return Intl.message(
      'Ended',
      name: 'zolnitRenewalEnded',
      desc: '',
      args: [],
    );
  }

  /// `Needs attention`
  String get zolnitRenewalAttention {
    return Intl.message(
      'Needs attention',
      name: 'zolnitRenewalAttention',
      desc: '',
      args: [],
    );
  }

  /// `Previous subscriptions`
  String get zolnitRenewalHistory {
    return Intl.message(
      'Previous subscriptions',
      name: 'zolnitRenewalHistory',
      desc: '',
      args: [],
    );
  }

  /// `Smart routing options`
  String get zolnitRoutingOptions {
    return Intl.message(
      'Smart routing options',
      name: 'zolnitRoutingOptions',
      desc: '',
      args: [],
    );
  }

  /// `Preparing automatic routing`
  String get zolnitRoutePreparing {
    return Intl.message(
      'Preparing automatic routing',
      name: 'zolnitRoutePreparing',
      desc: '',
      args: [],
    );
  }

  /// `No help articles are available yet.`
  String get zolnitHelpNoArticles {
    return Intl.message(
      'No help articles are available yet.',
      name: 'zolnitHelpNoArticles',
      desc: '',
      args: [],
    );
  }

  /// `Support requests`
  String get zolnitSupportTickets {
    return Intl.message(
      'Support requests',
      name: 'zolnitSupportTickets',
      desc: '',
      args: [],
    );
  }

  /// `New request`
  String get zolnitNewTicket {
    return Intl.message(
      'New request',
      name: 'zolnitNewTicket',
      desc: '',
      args: [],
    );
  }

  /// `Message delivery could not be confirmed. Check your conversations before sending again.`
  String get zolnitConversationSendUnconfirmed {
    return Intl.message(
      'Message delivery could not be confirmed. Check your conversations before sending again.',
      name: 'zolnitConversationSendUnconfirmed',
      desc: '',
      args: [],
    );
  }

  /// `Describe your question`
  String get zolnitTicketMessage {
    return Intl.message(
      'Describe your question',
      name: 'zolnitTicketMessage',
      desc: '',
      args: [],
    );
  }

  /// `Reply`
  String get zolnitTicketReply {
    return Intl.message('Reply', name: 'zolnitTicketReply', desc: '', args: []);
  }

  /// `Send`
  String get zolnitSendRequest {
    return Intl.message('Send', name: 'zolnitSendRequest', desc: '', args: []);
  }

  /// `Sorted by measured latency; untested last`
  String get zolnitNodesSortedByLatency {
    return Intl.message(
      'Sorted by measured latency; untested last',
      name: 'zolnitNodesSortedByLatency',
      desc: '',
      args: [],
    );
  }

  /// `Smart routing: the server chosen here carries traffic that no specific rule covers. AI, streaming and other services keep their own routes.`
  String get zolnitNodesScopeRule {
    return Intl.message(
      'Smart routing: the server chosen here carries traffic that no specific rule covers. AI, streaming and other services keep their own routes.',
      name: 'zolnitNodesScopeRule',
      desc: '',
      args: [],
    );
  }

  /// `Global: all traffic uses the server chosen here. If the group picks automatically, it chooses the server itself.`
  String get zolnitNodesScopeGlobal {
    return Intl.message(
      'Global: all traffic uses the server chosen here. If the group picks automatically, it chooses the server itself.',
      name: 'zolnitNodesScopeGlobal',
      desc: '',
      args: [],
    );
  }

  /// `Direct: traffic does not use the server selected here.`
  String get zolnitNodesScopeDirect {
    return Intl.message(
      'Direct: traffic does not use the server selected here.',
      name: 'zolnitNodesScopeDirect',
      desc: '',
      args: [],
    );
  }

  /// `The check marks the selected server. It doesn't show live traffic.`
  String get zolnitNodesCurrentChoice {
    return Intl.message(
      'The check marks the selected server. It doesn\'t show live traffic.',
      name: 'zolnitNodesCurrentChoice',
      desc: '',
      args: [],
    );
  }

  /// `The check marks your saved choice. It takes effect when you connect.`
  String get zolnitNodesSavedChoice {
    return Intl.message(
      'The check marks your saved choice. It takes effect when you connect.',
      name: 'zolnitNodesSavedChoice',
      desc: '',
      args: [],
    );
  }

  /// `This group picks its server automatically, so it can't be changed here. A default server you choose doesn't change the routes of AI, streaming or other services.`
  String get zolnitNodesAutomaticPolicy {
    return Intl.message(
      'This group picks its server automatically, so it can\'t be changed here. A default server you choose doesn\'t change the routes of AI, streaming or other services.',
      name: 'zolnitNodesAutomaticPolicy',
      desc: '',
      args: [],
    );
  }

  /// `Not now`
  String get zolnitNotNow {
    return Intl.message('Not now', name: 'zolnitNotNow', desc: '', args: []);
  }

  /// `Got it`
  String get zolnitGotIt {
    return Intl.message('Got it', name: 'zolnitGotIt', desc: '', args: []);
  }

  /// `Enter a valid email address.`
  String get zolnitEmailInvalid {
    return Intl.message(
      'Enter a valid email address.',
      name: 'zolnitEmailInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Use at least 8 characters.`
  String get zolnitPasswordTooShort {
    return Intl.message(
      'Use at least 8 characters.',
      name: 'zolnitPasswordTooShort',
      desc: '',
      args: [],
    );
  }

  /// `Help couldn't load. Check your connection and try again.`
  String get zolnitHelpLoadFailed {
    return Intl.message(
      'Help couldn\'t load. Check your connection and try again.',
      name: 'zolnitHelpLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Status not confirmed`
  String get zolnitStatusUnconfirmed {
    return Intl.message(
      'Status not confirmed',
      name: 'zolnitStatusUnconfirmed',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't switch the route. Try again.`
  String get zolnitRouteChangeFailed {
    return Intl.message(
      'Couldn\'t switch the route. Try again.',
      name: 'zolnitRouteChangeFailed',
      desc: '',
      args: [],
    );
  }

  /// `Couldn't connect. Check your network and try again.`
  String get zolnitConnectFailed {
    return Intl.message(
      'Couldn\'t connect. Check your network and try again.',
      name: 'zolnitConnectFailed',
      desc: '',
      args: [],
    );
  }

  /// `Update ready. It takes effect after you restart ZolNit`
  String get zolnitUpdateReadyRestart {
    return Intl.message(
      'Update ready. It takes effect after you restart ZolNit',
      name: 'zolnitUpdateReadyRestart',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit {version} is ready to install`
  String zolnitUpdateReadyInstall(Object version) {
    return Intl.message(
      'ZolNit $version is ready to install',
      name: 'zolnitUpdateReadyInstall',
      desc: '',
      args: [version],
    );
  }

  /// `Install update`
  String get zolnitUpdateInstall {
    return Intl.message(
      'Install update',
      name: 'zolnitUpdateInstall',
      desc: '',
      args: [],
    );
  }

  /// `Preparing the update for this device…`
  String get zolnitIosUpdatePreparing {
    return Intl.message(
      'Preparing the update for this device…',
      name: 'zolnitIosUpdatePreparing',
      desc: '',
      args: [],
    );
  }

  /// `Which registered device is this?`
  String get zolnitIosUpdateSelectDevice {
    return Intl.message(
      'Which registered device is this?',
      name: 'zolnitIosUpdateSelectDevice',
      desc: '',
      args: [],
    );
  }

  /// `Opening the installer…`
  String get zolnitUpdateInstalling {
    return Intl.message(
      'Opening the installer…',
      name: 'zolnitUpdateInstalling',
      desc: '',
      args: [],
    );
  }

  /// `ZolNit {version} is available`
  String zolnitUpdateAvailable(Object version) {
    return Intl.message(
      'ZolNit $version is available',
      name: 'zolnitUpdateAvailable',
      desc: '',
      args: [version],
    );
  }

  /// `The automatic update didn't finish. Download ZolNit {version} from the website.`
  String zolnitUpdateManual(Object version) {
    return Intl.message(
      'The automatic update didn\'t finish. Download ZolNit $version from the website.',
      name: 'zolnitUpdateManual',
      desc: '',
      args: [version],
    );
  }

  /// `Gift card`
  String get zolnitGiftCard {
    return Intl.message(
      'Gift card',
      name: 'zolnitGiftCard',
      desc: '',
      args: [],
    );
  }

  /// `Gift card code`
  String get zolnitGiftCode {
    return Intl.message(
      'Gift card code',
      name: 'zolnitGiftCode',
      desc: '',
      args: [],
    );
  }

  /// `Preview`
  String get zolnitGiftCheck {
    return Intl.message('Preview', name: 'zolnitGiftCheck', desc: '', args: []);
  }

  /// `Redeem`
  String get zolnitGiftConfirm {
    return Intl.message(
      'Redeem',
      name: 'zolnitGiftConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Redemption history`
  String get zolnitGiftHistory {
    return Intl.message(
      'Redemption history',
      name: 'zolnitGiftHistory',
      desc: '',
      args: [],
    );
  }

  /// `Possible rewards`
  String get zolnitGiftPossible {
    return Intl.message(
      'Possible rewards',
      name: 'zolnitGiftPossible',
      desc: '',
      args: [],
    );
  }

  /// `Rewards received`
  String get zolnitGiftActual {
    return Intl.message(
      'Rewards received',
      name: 'zolnitGiftActual',
      desc: '',
      args: [],
    );
  }

  /// `No redemptions yet`
  String get zolnitGiftEmpty {
    return Intl.message(
      'No redemptions yet',
      name: 'zolnitGiftEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Could not refresh your account. Try again.`
  String get zolnitGiftRefreshFailed {
    return Intl.message(
      'Could not refresh your account. Try again.',
      name: 'zolnitGiftRefreshFailed',
      desc: '',
      args: [],
    );
  }

  /// `Next`
  String get zolnitGiftNext {
    return Intl.message('Next', name: 'zolnitGiftNext', desc: '', args: []);
  }

  /// `Previous`
  String get zolnitGiftPrevious {
    return Intl.message(
      'Previous',
      name: 'zolnitGiftPrevious',
      desc: '',
      args: [],
    );
  }

  /// `Enter a gift card code`
  String get zolnitGiftPrompt {
    return Intl.message(
      'Enter a gift card code',
      name: 'zolnitGiftPrompt',
      desc: '',
      args: [],
    );
  }

  /// `Redeemed`
  String get zolnitGiftRedeemed {
    return Intl.message(
      'Redeemed',
      name: 'zolnitGiftRedeemed',
      desc: '',
      args: [],
    );
  }

  /// `First-order reference`
  String get zolnitReferralReference {
    return Intl.message(
      'First-order reference',
      name: 'zolnitReferralReference',
      desc: '',
      args: [],
    );
  }

  /// `Could not complete this request. Try again.`
  String get zolnitGiftFailure {
    return Intl.message(
      'Could not complete this request. Try again.',
      name: 'zolnitGiftFailure',
      desc: '',
      args: [],
    );
  }

  /// `Gifted balance`
  String get zolnitGiftBalance {
    return Intl.message(
      'Gifted balance',
      name: 'zolnitGiftBalance',
      desc: '',
      args: [],
    );
  }

  /// `Included rewards`
  String get zolnitGiftIncluded {
    return Intl.message(
      'Included rewards',
      name: 'zolnitGiftIncluded',
      desc: '',
      args: [],
    );
  }

  /// `The final reward is decided when you redeem.`
  String get zolnitGiftRandomTip {
    return Intl.message(
      'The final reward is decided when you redeem.',
      name: 'zolnitGiftRandomTip',
      desc: '',
      args: [],
    );
  }

  /// `Redeem another`
  String get zolnitGiftContinue {
    return Intl.message(
      'Redeem another',
      name: 'zolnitGiftContinue',
      desc: '',
      args: [],
    );
  }

  /// `Free plan`
  String get zolnitFreePlan {
    return Intl.message(
      'Free plan',
      name: 'zolnitFreePlan',
      desc: '',
      args: [],
    );
  }

  /// `Monthly allowance`
  String get zolnitFreeMonthlyAllowance {
    return Intl.message(
      'Monthly allowance',
      name: 'zolnitFreeMonthlyAllowance',
      desc: '',
      args: [],
    );
  }

  /// `Speed limit`
  String get zolnitFreeSpeedLimit {
    return Intl.message(
      'Speed limit',
      name: 'zolnitFreeSpeedLimit',
      desc: '',
      args: [],
    );
  }

  /// `Concurrent devices`
  String get zolnitFreeDeviceLimit {
    return Intl.message(
      'Concurrent devices',
      name: 'zolnitFreeDeviceLimit',
      desc: '',
      args: [],
    );
  }

  /// `Next monthly reset`
  String get zolnitFreeNextReset {
    return Intl.message(
      'Next monthly reset',
      name: 'zolnitFreeNextReset',
      desc: '',
      args: [],
    );
  }

  /// `Invite a friend to refill free data`
  String get zolnitFreeInviteShort {
    return Intl.message(
      'Invite a friend to refill free data',
      name: 'zolnitFreeInviteShort',
      desc: '',
      args: [],
    );
  }

  /// `Each successful new invited registration refills your free data up to the monthly allowance. Refills do not accumulate or change your monthly reset date. This is separate from cashback.`
  String get zolnitFreeInviteExplanation {
    return Intl.message(
      'Each successful new invited registration refills your free data up to the monthly allowance. Refills do not accumulate or change your monthly reset date. This is separate from cashback.',
      name: 'zolnitFreeInviteExplanation',
      desc: '',
      args: [],
    );
  }

  /// `No route selected. Try Manual.`
  String get zolnitRouteUnverified {
    return Intl.message(
      'No route selected. Try Manual.',
      name: 'zolnitRouteUnverified',
      desc: '',
      args: [],
    );
  }

  /// `Choose route`
  String get zolnitChooseRoute {
    return Intl.message(
      'Choose route',
      name: 'zolnitChooseRoute',
      desc: '',
      args: [],
    );
  }

  /// `Usage analytics`
  String get zolnitAnalyticsConsent {
    return Intl.message(
      'Usage analytics',
      name: 'zolnitAnalyticsConsent',
      desc: '',
      args: [],
    );
  }

  /// `Share selected app activity with PostHog in the United States.`
  String get zolnitAnalyticsConsentDescription {
    return Intl.message(
      'Share selected app activity with PostHog in the United States.',
      name: 'zolnitAnalyticsConsentDescription',
      desc: '',
      args: [],
    );
  }

  /// `Connection diagnostics`
  String get zolnitDiagnosticsConsent {
    return Intl.message(
      'Connection diagnostics',
      name: 'zolnitDiagnosticsConsent',
      desc: '',
      args: [],
    );
  }

  /// `Share connection outcomes and timing with PostHog in the United States.`
  String get zolnitDiagnosticsConsentDescription {
    return Intl.message(
      'Share connection outcomes and timing with PostHog in the United States.',
      name: 'zolnitDiagnosticsConsentDescription',
      desc: '',
      args: [],
    );
  }

  /// `Share feedback`
  String get zolnitSurveyFeedback {
    return Intl.message(
      'Share feedback',
      name: 'zolnitSurveyFeedback',
      desc: '',
      args: [],
    );
  }

  /// `Use the in-app ticket form`
  String get zolnitUseNativeTicket {
    return Intl.message(
      'Use the in-app ticket form',
      name: 'zolnitUseNativeTicket',
      desc: '',
      args: [],
    );
  }

  /// `Online support could not open. Try again.`
  String get zolnitWebSupportUnavailable {
    return Intl.message(
      'Online support could not open. Try again.',
      name: 'zolnitWebSupportUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Security verification`
  String get zolnitSecurityVerification {
    return Intl.message(
      'Security verification',
      name: 'zolnitSecurityVerification',
      desc: '',
      args: [],
    );
  }

  /// `Could not complete verification. Please try again.`
  String get zolnitSecurityVerificationFailed {
    return Intl.message(
      'Could not complete verification. Please try again.',
      name: 'zolnitSecurityVerificationFailed',
      desc: '',
      args: [],
    );
  }

  /// `Thank you for your feedback.`
  String get zolnitSurveyThanks {
    return Intl.message(
      'Thank you for your feedback.',
      name: 'zolnitSurveyThanks',
      desc: '',
      args: [],
    );
  }

  /// `Saving the package…`
  String get zolnitDownloadSaving {
    return Intl.message(
      'Saving the package…',
      name: 'zolnitDownloadSaving',
      desc: '',
      args: [],
    );
  }

  /// `Package saved.`
  String get zolnitDownloadSaved {
    return Intl.message(
      'Package saved.',
      name: 'zolnitDownloadSaved',
      desc: '',
      args: [],
    );
  }

  /// `Download installers`
  String get zolnitManualDownload {
    return Intl.message(
      'Download installers',
      name: 'zolnitManualDownload',
      desc: '',
      args: [],
    );
  }

  /// `Gmail aliases are not accepted for registration. Use another email address.`
  String get zolnitRegistrationEmailAliasUnsupported {
    return Intl.message(
      'Gmail aliases are not accepted for registration. Use another email address.',
      name: 'zolnitRegistrationEmailAliasUnsupported',
      desc: '',
      args: [],
    );
  }

  /// `The email code is incorrect or has expired. Request a new code and try again.`
  String get zolnitAccountEmailCodeRejected {
    return Intl.message(
      'The email code is incorrect or has expired. Request a new code and try again.',
      name: 'zolnitAccountEmailCodeRejected',
      desc: '',
      args: [],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'es'),
      Locale.fromSubtags(languageCode: 'fr'),
      Locale.fromSubtags(languageCode: 'ja'),
      Locale.fromSubtags(languageCode: 'ko'),
      Locale.fromSubtags(languageCode: 'ru'),
      Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN'),
      Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<AppLocalizations> load(Locale locale) => AppLocalizations.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
