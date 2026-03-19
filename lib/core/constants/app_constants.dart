class AppConstants {
  // API Base URL - replace with actual Cloudflare Worker URL
  static const String apiBaseUrl = 'https://api.nexthome-admin.workers.dev';

  // Shared preferences / local storage keys
  static const String tokenKey = 'auth_token';
  static const String userRoleKey = 'user_role';
  static const String userEmailKey = 'user_email';

  // Board types
  static const String boardContacts = 'contacts';
  static const String boardQuestions = 'questions';
  static const String boardPartnerships = 'partnerships';
  static const String boardTickets = 'tickets';

  // Content types (status labels)
  static const Map<String, String> contactStatus = {
    'unread': '미확인',
    'read': '확인',
    'replied': '답변완료',
  };

  static const Map<String, String> partnershipStatus = {
    'new': '신규',
    'negotiating': '협의중',
    'closed': '완료',
  };

  static const Map<String, String> ticketStatus = {
    'received': '접수',
    'processing': '처리중',
    'complete': '완료',
  };

  // Build status
  static const String buildStatusSuccess = 'success';
  static const String buildStatusBuilding = 'building';
  static const String buildStatusFailed = 'failed';

  // Roles
  static const String roleSuperAdmin = 'super_admin';
  static const String roleContentManager = 'content_manager';
  static const String roleSupportAgent = 'support_agent';
  static const String roleViewer = 'viewer';

  // Pagination
  static const int defaultPageSize = 20;
}
