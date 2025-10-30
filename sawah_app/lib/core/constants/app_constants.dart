/// Application-wide constants
class AppConstants {
  AppConstants._();

  /// App information
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  /// Database table names
  static const String usersTable = 'users';
  static const String landsTable = 'lands';
  static const String tasksTable = 'tasks';
  static const String inventoryTable = 'inventory';
  static const String notificationsTable = 'notifications';
  static const String galleryTable = 'gallery';
  static const String historyLogsTable = 'history_logs';
  static const String clientRequestsTable = 'client_requests';
  static const String reportsTable = 'reports';
  static const String shopTable = 'shop';

  /// User roles
  static const String roleAdmin = 'admin';
  static const String roleStaff = 'staff';
  static const String roleClient = 'client';

  /// Task status
  static const String taskStatusPending = 'pending';
  static const String taskStatusInProgress = 'in_progress';
  static const String taskStatusCompleted = 'completed';
  static const String taskStatusCancelled = 'cancelled';

  /// Field status
  static const String fieldStatusActive = 'active';
  static const String fieldStatusInactive = 'inactive';
  static const String fieldStatusRented = 'rented';

  /// Notification types
  static const String notificationTypeInfo = 'info';
  static const String notificationTypeWarning = 'warning';
  static const String notificationTypeError = 'error';
  static const String notificationTypeSuccess = 'success';

  /// Pagination
  static const int defaultPageSize = 20;
  static const int defaultPageNumber = 1;

  /// Delays and timeouts
  static const Duration defaultTimeout = Duration(seconds: 30);
  static const Duration shortDelay = Duration(milliseconds: 300);
  static const Duration mediumDelay = Duration(milliseconds: 500);
  static const Duration longDelay = Duration(seconds: 1);

  /// Asset paths
  static const String riceFieldBackgroundImage =
      'assets/images/rice_field_background.png';
  static const String appIconPath = 'assets/icons/icon_app.png';
}
