/// Hook used by Sign Out and Guest Deletion to cancel local alarms/notifications.
/// Implemented by ReminderSchedulerService and injected in main.dart.
abstract interface class ReminderCleanupService {
  Future<void> cancelAll();
}

class NoopReminderCleanupService implements ReminderCleanupService {
  const NoopReminderCleanupService();

  @override
  Future<void> cancelAll() async {}
}
