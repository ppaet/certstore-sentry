import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'CertStoreSentry'**
  String get appName;

  /// No description provided for @connectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to CertStoreSentry'**
  String get connectTitle;

  /// No description provided for @connectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The client reads certificate inventory and findings from a Go API. It never accesses private keys.'**
  String get connectSubtitle;

  /// No description provided for @apiBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'API base URL'**
  String get apiBaseUrl;

  /// No description provided for @token.
  ///
  /// In en, this message translates to:
  /// **'Bearer token (optional for loopback)'**
  String get token;

  /// No description provided for @tokenHint.
  ///
  /// In en, this message translates to:
  /// **'Tokens are redacted from errors and logs.'**
  String get tokenHint;

  /// No description provided for @timeout.
  ///
  /// In en, this message translates to:
  /// **'Request timeout (seconds)'**
  String get timeout;

  /// No description provided for @testConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get testConnection;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @connectionSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connected to the backend'**
  String get connectionSuccess;

  /// No description provided for @connectionFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not connect'**
  String get connectionFailure;

  /// No description provided for @localConnection.
  ///
  /// In en, this message translates to:
  /// **'Local loopback connection'**
  String get localConnection;

  /// No description provided for @remoteConnection.
  ///
  /// In en, this message translates to:
  /// **'Remote connection'**
  String get remoteConnection;

  /// No description provided for @insecureRemoteWarning.
  ///
  /// In en, this message translates to:
  /// **'Remote HTTP is not encrypted. Use HTTPS through a trusted reverse proxy.'**
  String get insecureRemoteWarning;

  /// No description provided for @schemaIncompatible.
  ///
  /// In en, this message translates to:
  /// **'The backend API schema is not compatible with this client.'**
  String get schemaIncompatible;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @scans.
  ///
  /// In en, this message translates to:
  /// **'Scans'**
  String get scans;

  /// No description provided for @certificates.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificates;

  /// No description provided for @findings.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
  String get findings;

  /// No description provided for @baselines.
  ///
  /// In en, this message translates to:
  /// **'Baselines'**
  String get baselines;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About & diagnostics'**
  String get about;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'The backend is unavailable. Check the connection and retry.'**
  String get offline;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noData;

  /// No description provided for @noScans.
  ///
  /// In en, this message translates to:
  /// **'No scans have been saved.'**
  String get noScans;

  /// No description provided for @noCertificates.
  ///
  /// In en, this message translates to:
  /// **'No certificates match the current filters.'**
  String get noCertificates;

  /// No description provided for @noFindings.
  ///
  /// In en, this message translates to:
  /// **'No findings match the current filters. This does not prove the system is absolutely safe.'**
  String get noFindings;

  /// No description provided for @noBaselines.
  ///
  /// In en, this message translates to:
  /// **'No approved-state baselines have been created.'**
  String get noBaselines;

  /// No description provided for @startScan.
  ///
  /// In en, this message translates to:
  /// **'Start scan'**
  String get startScan;

  /// No description provided for @scanStarted.
  ///
  /// In en, this message translates to:
  /// **'Scan started'**
  String get scanStarted;

  /// No description provided for @scanInProgress.
  ///
  /// In en, this message translates to:
  /// **'A scan is already in progress.'**
  String get scanInProgress;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get platform;

  /// No description provided for @startedAt.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get startedAt;

  /// No description provided for @completedAt.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedAt;

  /// No description provided for @certificateCount.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificateCount;

  /// No description provided for @installationCount.
  ///
  /// In en, this message translates to:
  /// **'Installations'**
  String get installationCount;

  /// No description provided for @rootCa.
  ///
  /// In en, this message translates to:
  /// **'Root CAs'**
  String get rootCa;

  /// No description provided for @intermediateCa.
  ///
  /// In en, this message translates to:
  /// **'Intermediate CAs'**
  String get intermediateCa;

  /// No description provided for @endEntity.
  ///
  /// In en, this message translates to:
  /// **'End-entity'**
  String get endEntity;

  /// No description provided for @critical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get critical;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @expiring30.
  ///
  /// In en, this message translates to:
  /// **'Expires in 30 days'**
  String get expiring30;

  /// No description provided for @expiring60.
  ///
  /// In en, this message translates to:
  /// **'Expires in 31–60 days'**
  String get expiring60;

  /// No description provided for @expiring90.
  ///
  /// In en, this message translates to:
  /// **'Expires in 61–90 days'**
  String get expiring90;

  /// No description provided for @notYetValid.
  ///
  /// In en, this message translates to:
  /// **'Not yet valid'**
  String get notYetValid;

  /// No description provided for @recentScans.
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get recentScans;

  /// No description provided for @recentChanges.
  ///
  /// In en, this message translates to:
  /// **'Recent certificate changes'**
  String get recentChanges;

  /// No description provided for @storeDistribution.
  ///
  /// In en, this message translates to:
  /// **'Store and scope distribution'**
  String get storeDistribution;

  /// No description provided for @signatureAlgorithms.
  ///
  /// In en, this message translates to:
  /// **'Signature algorithms'**
  String get signatureAlgorithms;

  /// No description provided for @publicKeyAlgorithms.
  ///
  /// In en, this message translates to:
  /// **'Public-key algorithms'**
  String get publicKeyAlgorithms;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @issuer.
  ///
  /// In en, this message translates to:
  /// **'Issuer'**
  String get issuer;

  /// No description provided for @serial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get serial;

  /// No description provided for @sha256.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 fingerprint'**
  String get sha256;

  /// No description provided for @sha1.
  ///
  /// In en, this message translates to:
  /// **'SHA-1 fingerprint'**
  String get sha1;

  /// No description provided for @validFrom.
  ///
  /// In en, this message translates to:
  /// **'Valid from'**
  String get validFrom;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get validUntil;

  /// No description provided for @remainingDays.
  ///
  /// In en, this message translates to:
  /// **'Remaining days'**
  String get remainingDays;

  /// No description provided for @algorithm.
  ///
  /// In en, this message translates to:
  /// **'Algorithm'**
  String get algorithm;

  /// No description provided for @key.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get key;

  /// No description provided for @basicConstraints.
  ///
  /// In en, this message translates to:
  /// **'Basic Constraints'**
  String get basicConstraints;

  /// No description provided for @keyUsage.
  ///
  /// In en, this message translates to:
  /// **'Key Usage'**
  String get keyUsage;

  /// No description provided for @extendedKeyUsage.
  ///
  /// In en, this message translates to:
  /// **'Extended Key Usage'**
  String get extendedKeyUsage;

  /// No description provided for @san.
  ///
  /// In en, this message translates to:
  /// **'Subject Alternative Names'**
  String get san;

  /// No description provided for @selfSigned.
  ///
  /// In en, this message translates to:
  /// **'Self-signed'**
  String get selfSigned;

  /// No description provided for @ca.
  ///
  /// In en, this message translates to:
  /// **'Certificate authority'**
  String get ca;

  /// No description provided for @trustStatus.
  ///
  /// In en, this message translates to:
  /// **'Native trust status'**
  String get trustStatus;

  /// No description provided for @locations.
  ///
  /// In en, this message translates to:
  /// **'Installation locations'**
  String get locations;

  /// No description provided for @firstSeen.
  ///
  /// In en, this message translates to:
  /// **'First observed'**
  String get firstSeen;

  /// No description provided for @lastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last observed'**
  String get lastSeen;

  /// No description provided for @relatedFindings.
  ///
  /// In en, this message translates to:
  /// **'Related findings'**
  String get relatedFindings;

  /// No description provided for @baselineStatus.
  ///
  /// In en, this message translates to:
  /// **'Baseline status'**
  String get baselineStatus;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @rule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get rule;

  /// No description provided for @fact.
  ///
  /// In en, this message translates to:
  /// **'Observed fact'**
  String get fact;

  /// No description provided for @evidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get evidence;

  /// No description provided for @riskExplanation.
  ///
  /// In en, this message translates to:
  /// **'Risk explanation'**
  String get riskExplanation;

  /// No description provided for @manualReview.
  ///
  /// In en, this message translates to:
  /// **'Manual review guidance'**
  String get manualReview;

  /// No description provided for @needsReviewNote.
  ///
  /// In en, this message translates to:
  /// **'needs_review is a review state, not a malicious verdict.'**
  String get needsReviewNote;

  /// No description provided for @createBaseline.
  ///
  /// In en, this message translates to:
  /// **'Create baseline'**
  String get createBaseline;

  /// No description provided for @baselineName.
  ///
  /// In en, this message translates to:
  /// **'Baseline name'**
  String get baselineName;

  /// No description provided for @diff.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get diff;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Digest verified'**
  String get verified;

  /// No description provided for @baselineExplanation.
  ///
  /// In en, this message translates to:
  /// **'A baseline records an approved state at one point in time; it is not a public-CA truth list.'**
  String get baselineExplanation;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get chinese;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear local cache'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Local cache cleared'**
  String get cacheCleared;

  /// No description provided for @backendVersion.
  ///
  /// In en, this message translates to:
  /// **'Backend version'**
  String get backendVersion;

  /// No description provided for @frontendVersion.
  ///
  /// In en, this message translates to:
  /// **'Frontend version'**
  String get frontendVersion;

  /// No description provided for @schemaVersion.
  ///
  /// In en, this message translates to:
  /// **'API schema version'**
  String get schemaVersion;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @noPrivateKeys.
  ///
  /// In en, this message translates to:
  /// **'This client never requests, reads, or stores certificate private keys. Public PEM is not requested by default.'**
  String get noPrivateKeys;

  /// No description provided for @docs.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get docs;

  /// No description provided for @license.
  ///
  /// In en, this message translates to:
  /// **'Open-source license'**
  String get license;

  /// No description provided for @diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Connection diagnostics'**
  String get diagnostics;

  /// No description provided for @testAgain.
  ///
  /// In en, this message translates to:
  /// **'Run diagnostics'**
  String get testAgain;

  /// No description provided for @responseTime.
  ///
  /// In en, this message translates to:
  /// **'Response time'**
  String get responseTime;

  /// No description provided for @connectionType.
  ///
  /// In en, this message translates to:
  /// **'Connection type'**
  String get connectionType;

  /// No description provided for @local.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// No description provided for @remote.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get remote;

  /// No description provided for @insecure.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted'**
  String get insecure;

  /// No description provided for @secure.
  ///
  /// In en, this message translates to:
  /// **'Encrypted'**
  String get secure;

  /// No description provided for @endpoint.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get endpoint;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export loaded JSON'**
  String get exportJson;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export loaded CSV'**
  String get exportCsv;

  /// No description provided for @exportScopeLoaded.
  ///
  /// In en, this message translates to:
  /// **'Exports include only the records currently loaded in the client.'**
  String get exportScopeLoaded;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @rowsPerPage.
  ///
  /// In en, this message translates to:
  /// **'Rows per page'**
  String get rowsPerPage;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @openDocumentation.
  ///
  /// In en, this message translates to:
  /// **'Open documentation'**
  String get openDocumentation;

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan failed'**
  String get scanFailed;

  /// No description provided for @compareScans.
  ///
  /// In en, this message translates to:
  /// **'Compare scans'**
  String get compareScans;

  /// No description provided for @fromScan.
  ///
  /// In en, this message translates to:
  /// **'From scan'**
  String get fromScan;

  /// No description provided for @toScan.
  ///
  /// In en, this message translates to:
  /// **'To scan'**
  String get toScan;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get removed;

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'Location or trust changed'**
  String get changed;

  /// No description provided for @riskScore.
  ///
  /// In en, this message translates to:
  /// **'Risk score'**
  String get riskScore;

  /// No description provided for @ascending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get descending;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @notInLatestBaseline.
  ///
  /// In en, this message translates to:
  /// **'Not in latest baseline'**
  String get notInLatestBaseline;

  /// No description provided for @notEvaluated.
  ///
  /// In en, this message translates to:
  /// **'Not evaluated'**
  String get notEvaluated;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @scope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get scope;

  /// No description provided for @incompatibleSchema.
  ///
  /// In en, this message translates to:
  /// **'The backend API schema is not compatible with this client.'**
  String get incompatibleSchema;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
