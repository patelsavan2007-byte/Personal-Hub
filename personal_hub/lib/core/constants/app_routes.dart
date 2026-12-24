/// Central named route paths used by GoRouter and navigation calls.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';

  // Home launcher and full-screen tools
  static const String home = '/home';
  static const String habits = '/habits';
  static const String money = '/money';
  static const String todos = '/todos';
  static const String notes = '/notes';
  static const String reminders = '/reminders';

  // Secondary screens pushed onto root navigator
  static const String friends = '/friends';
  static const String more = '/more';
  static const String fixReminders = '/fix-reminders';
  static const String importExport = '/import-export';
  static const String settings = '/settings';
  static const String privacy = '/privacy';
  static const String terms = '/terms';
  static const String about = '/about';
}
