import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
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
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'HR-App'**
  String get appTitle;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordTitle;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmPassword;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String welcome(String name);

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordChangedSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Please sign in with your new password.'**
  String get passwordChangedSignInAgain;

  /// No description provided for @mustChangePasswordNotice.
  ///
  /// In en, this message translates to:
  /// **'You must set a new password before continuing.'**
  String get mustChangePasswordNotice;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get profileTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @department.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get department;

  /// No description provided for @jobTitle.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get jobTitle;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @manager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get manager;

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get birthDate;

  /// No description provided for @hireDate.
  ///
  /// In en, this message translates to:
  /// **'Hire date'**
  String get hireDate;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileUpdated;

  /// No description provided for @notProvided.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get notProvided;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveTitle;

  /// No description provided for @leaveBalanceTab.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get leaveBalanceTab;

  /// No description provided for @leaveHistoryTab.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get leaveHistoryTab;

  /// No description provided for @requestLeave.
  ///
  /// In en, this message translates to:
  /// **'Request leave'**
  String get requestLeave;

  /// No description provided for @leaveType.
  ///
  /// In en, this message translates to:
  /// **'Leave type'**
  String get leaveType;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @halfDay.
  ///
  /// In en, this message translates to:
  /// **'Half day'**
  String get halfDay;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @attachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get attachment;

  /// No description provided for @addAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get addAttachment;

  /// No description provided for @attachmentRequired.
  ///
  /// In en, this message translates to:
  /// **'This leave type requires an attachment.'**
  String get attachmentRequired;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @remainingDays.
  ///
  /// In en, this message translates to:
  /// **'{days} left'**
  String remainingDays(String days);

  /// No description provided for @entitlementTakenRemaining.
  ///
  /// In en, this message translates to:
  /// **'{entitlement} entitled · {taken} taken · {remaining} left'**
  String entitlementTakenRemaining(
    String entitlement,
    String taken,
    String remaining,
  );

  /// No description provided for @noLeaves.
  ///
  /// In en, this message translates to:
  /// **'You have no leave requests yet.'**
  String get noLeaves;

  /// No description provided for @noBalances.
  ///
  /// In en, this message translates to:
  /// **'No leave types are configured.'**
  String get noBalances;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @endBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end date cannot be before the start date.'**
  String get endBeforeStart;

  /// No description provided for @halfDaySameDay.
  ///
  /// In en, this message translates to:
  /// **'A half-day leave must start and end on the same day.'**
  String get halfDaySameDay;

  /// No description provided for @minDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'This type needs at least {min} day(s); you requested {requested}.'**
  String minDaysRequired(int min, String requested);

  /// No description provided for @maxDaysAllowed.
  ///
  /// In en, this message translates to:
  /// **'This type allows at most {max} day(s); you requested {requested}.'**
  String maxDaysAllowed(int max, String requested);

  /// No description provided for @leaveSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Leave request submitted.'**
  String get leaveSubmitted;

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{days} day(s)'**
  String daysCount(String days);

  /// No description provided for @teamLeavesTitle.
  ///
  /// In en, this message translates to:
  /// **'Team leaves'**
  String get teamLeavesTitle;

  /// No description provided for @myTeamTitle.
  ///
  /// In en, this message translates to:
  /// **'My team'**
  String get myTeamTitle;

  /// No description provided for @pendingTab.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingTab;

  /// No description provided for @allTab.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTab;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @rejectReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for rejection'**
  String get rejectReason;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'A reason is required to reject.'**
  String get reasonRequired;

  /// No description provided for @leaveApproved.
  ///
  /// In en, this message translates to:
  /// **'Leave approved.'**
  String get leaveApproved;

  /// No description provided for @leaveRejected.
  ///
  /// In en, this message translates to:
  /// **'Leave rejected.'**
  String get leaveRejected;

  /// No description provided for @noPendingLeaves.
  ///
  /// In en, this message translates to:
  /// **'No leaves are waiting for your decision.'**
  String get noPendingLeaves;

  /// No description provided for @noTeamLeaves.
  ///
  /// In en, this message translates to:
  /// **'Your team has no leave requests.'**
  String get noTeamLeaves;

  /// No description provided for @noTeamMembers.
  ///
  /// In en, this message translates to:
  /// **'You have no team members.'**
  String get noTeamMembers;

  /// No description provided for @approveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Approve {type} for {name}?'**
  String approveConfirm(String name, String type);

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'You have no notifications.'**
  String get noNotifications;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up.'**
  String get allCaughtUp;

  /// No description provided for @payslipTitle.
  ///
  /// In en, this message translates to:
  /// **'Payslips'**
  String get payslipTitle;

  /// No description provided for @currentSalary.
  ///
  /// In en, this message translates to:
  /// **'Current salary'**
  String get currentSalary;

  /// No description provided for @basicSalary.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basicSalary;

  /// No description provided for @allowances.
  ///
  /// In en, this message translates to:
  /// **'Allowances'**
  String get allowances;

  /// No description provided for @deductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get deductions;

  /// No description provided for @netSalary.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netSalary;

  /// No description provided for @grossSalary.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get grossSalary;

  /// No description provided for @effectiveFrom.
  ///
  /// In en, this message translates to:
  /// **'Effective from {date}'**
  String effectiveFrom(String date);

  /// No description provided for @payrollHistory.
  ///
  /// In en, this message translates to:
  /// **'Payroll history'**
  String get payrollHistory;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @noSalaryConfigured.
  ///
  /// In en, this message translates to:
  /// **'No salary has been configured for your account.'**
  String get noSalaryConfigured;

  /// No description provided for @noPayrolls.
  ///
  /// In en, this message translates to:
  /// **'You have no payroll records yet.'**
  String get noPayrolls;

  /// No description provided for @attachmentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The attachment is larger than {mb} MB.'**
  String attachmentTooLarge(int mb);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @calendarLabel.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarLabel;

  /// No description provided for @calendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get calendarGregorian;

  /// No description provided for @calendarHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get calendarHijri;

  /// No description provided for @preferencesSyncedHint.
  ///
  /// In en, this message translates to:
  /// **'Saved to your account, so they also apply on the web console and your other devices.'**
  String get preferencesSyncedHint;

  /// No description provided for @preferencesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your preferences: {message}'**
  String preferencesSaveFailed(String message);

  /// No description provided for @leaveDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave details'**
  String get leaveDetailsTitle;

  /// No description provided for @employeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get employeeLabel;

  /// No description provided for @datesLabel.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get datesLabel;

  /// No description provided for @durationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get durationLabel;

  /// No description provided for @requestedOn.
  ///
  /// In en, this message translates to:
  /// **'Requested on'**
  String get requestedOn;

  /// No description provided for @approverLabel.
  ///
  /// In en, this message translates to:
  /// **'Approver'**
  String get approverLabel;

  /// No description provided for @decidedOn.
  ///
  /// In en, this message translates to:
  /// **'Decided on'**
  String get decidedOn;

  /// No description provided for @decisionNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Decision note'**
  String get decisionNoteLabel;

  /// No description provided for @noAttachment.
  ///
  /// In en, this message translates to:
  /// **'No attachment.'**
  String get noAttachment;

  /// No description provided for @viewAttachment.
  ///
  /// In en, this message translates to:
  /// **'View attachment'**
  String get viewAttachment;

  /// No description provided for @attachmentForbidden.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to open this attachment.'**
  String get attachmentForbidden;

  /// No description provided for @attachmentMissing.
  ///
  /// In en, this message translates to:
  /// **'The attachment could not be found.'**
  String get attachmentMissing;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @payslipDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payslip'**
  String get payslipDetailsTitle;

  /// No description provided for @payslipNotFound.
  ///
  /// In en, this message translates to:
  /// **'This payslip could not be found.'**
  String get payslipNotFound;

  /// No description provided for @generatedOn.
  ///
  /// In en, this message translates to:
  /// **'Generated on'**
  String get generatedOn;

  /// No description provided for @payslipCopied.
  ///
  /// In en, this message translates to:
  /// **'Sharing isn\'t available here, so the payslip was copied to the clipboard.'**
  String get payslipCopied;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'This file couldn\'t be shared or downloaded on this device.'**
  String get shareFailed;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppL10nAr();
    case 'en':
      return AppL10nEn();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
