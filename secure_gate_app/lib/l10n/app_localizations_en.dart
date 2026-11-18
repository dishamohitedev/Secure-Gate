// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Secure Gate';

  @override
  String get tagline => 'Gate Security & AI Anomaly Detection';

  @override
  String get guard => 'Guard';

  @override
  String get resident => 'Resident';

  @override
  String get admin => 'Admin';

  @override
  String get login => 'Sign In';

  @override
  String get logout => 'Log Out';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get overview => 'Overview';

  @override
  String get visitorEntry => 'Visitor Entry';

  @override
  String get preRegister => 'Pre-Register';

  @override
  String get logbook => 'Logbook';

  @override
  String get alerts => 'Alerts';

  @override
  String get lockers => 'Lockers';

  @override
  String get trustedVendors => 'Vendors';

  @override
  String get blacklist => 'Blacklist';

  @override
  String get analytics => 'Analytics';

  @override
  String get settings => 'Settings';

  @override
  String get emergency => 'Emergency SOS';

  @override
  String get holdToSendSos => 'Hold to Send SOS';

  @override
  String get activeVisitors => 'Active Inside';

  @override
  String get todayVisitors => 'Today\'s Total';

  @override
  String get pendingApprovals => 'Approvals Pending';
}
