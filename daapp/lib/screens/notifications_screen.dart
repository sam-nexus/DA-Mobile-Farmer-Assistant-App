import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/providers/auth_provider.dart';
import 'package:farmer_assistant/providers/language_provider.dart';
import 'package:farmer_assistant/services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<Map<String, dynamic>> notifications;
  bool _showUnreadOnly = false;
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    notifications = [];
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final loaded = await _notificationService.fetchNotifications(authProvider.token!);
    setState(() {
      notifications = loaded.map((n) => _parseApiNotification(n)).toList();
    });
  }

  Map<String, dynamic> _parseApiNotification(Map<String, dynamic> apiData) {
    // Convert API format to the format expected by the UI
    // The UI expects fields: 'id', 'title', 'message', 'time', 'read', 'type', 'icon'
    return {
      'id': apiData['id']?.toString(),
      'title': apiData['title'] ?? 'Notification',
      'message': apiData['message'] ?? '',
      'time': DateTime.tryParse(apiData['createdAt'] ?? '') ?? DateTime.now(),
      'read': apiData['read'] ?? false,
      'type': apiData['type'] ?? 'info',
      'icon': _getIconForType(apiData['type'] ?? 'info'),
    };
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'alert': return Icons.warning;
      case 'reminder': return Icons.alarm;
      case 'info': return Icons.info;
      case 'success': return Icons.check_circle;
      case 'warning': return Icons.warning_amber;
      case 'update': return Icons.update;
      default: return Icons.notifications;
    }
  }

  Future<void> _markAllAsRead(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    // Mark each unread notification as read
    final unread = notifications.where((n) => !n['read']).toList();
    for (var notification in unread) {
      await _notificationService.markAsRead(notification['id'], authProvider.token!);
    }
    _showSnackBar(context, 'all_notifications_marked_read');
    await _loadNotifications(); // reload
  }

  Future<void> _markAsRead(int index) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final notification = notifications[index];
    if (notification['read']) return;

    final success = await _notificationService.markAsRead(notification['id'], authProvider.token!);
    if (success) {
      setState(() {
        notifications[index]['read'] = true;
      });
    }
  }

  void _toggleUnreadFilter() {
    setState(() {
      _showUnreadOnly = !_showUnreadOnly;
    });
  }

  void _clearAllNotifications(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.read<LanguageProvider>().getLocalizedString('clear_all_notifications'),
        ),
        content: Text(
          context.read<LanguageProvider>().getLocalizedString('clear_all_notifications_warning'),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.read<LanguageProvider>().getLocalizedString('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              // In a real app, you might have a "delete all" endpoint.
              // For now, we just clear locally.
              setState(() => notifications.clear());
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(context.read<LanguageProvider>().getLocalizedString('clear_all')),
          ),
        ],
      ),
    );
  }

  void _showNotificationDetail(BuildContext context, Map<String, dynamic> notification, int index) {
    final languageProvider = context.read<LanguageProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header with title and close button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _localizeTitle(notification['title'], languageProvider),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(thickness: 1, height: 16),
              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    _buildDetailItem(
                      icon: Icons.access_time,
                      title: languageProvider.getLocalizedString('time'),
                      value: _formatDetailedTime(notification['time'], languageProvider),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailItem(
                      icon: notification['icon'],
                      title: languageProvider.getLocalizedString('type'),
                      value: _localizeNotificationType(notification['type'] ?? 'info', languageProvider),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailItem(
                      icon: Icons.info_outline,
                      title: languageProvider.getLocalizedString('message'),
                      value: _localizeMessage(notification['message'], languageProvider),
                      isMessage: true,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              if (!notification['read']) {
                                _markAsRead(notifications.indexOf(notification));
                              }
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.done_all),
                            label: Text(languageProvider.getLocalizedString('mark_read')),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // Additional action, e.g., view related item
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: Text(languageProvider.getLocalizedString('view_details')),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String title,
    required String value,
    bool isMessage = false,
  }) {
    return Row(
      crossAxisAlignment: isMessage ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: isMessage ? 14 : 16,
                  fontWeight: isMessage ? FontWeight.normal : FontWeight.w600,
                  color: isMessage ? Colors.grey.shade800 : null,
                  height: isMessage ? 1.5 : 1,
                ),
                maxLines: isMessage ? null : 2,
                overflow: isMessage ? null : TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSnackBar(BuildContext context, String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.read<LanguageProvider>().getLocalizedString(key)),
        backgroundColor: Theme.of(context).primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_showUnreadOnly) {
      return notifications.where((n) => !n['read']).toList();
    }
    return notifications;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final languageProvider = context.watch<LanguageProvider>();
    final filteredNotifications = _filteredNotifications;

    // Group notifications by date
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (var notification in filteredNotifications) {
      final date = notification['time'] as DateTime;
      final groupKey = _getGroupKey(date, languageProvider);
      grouped.putIfAbsent(groupKey, () => []).add(notification);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          languageProvider.getLocalizedString('notifications'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          if (notifications.isNotEmpty) ...[
            IconButton(
              icon: Icon(_showUnreadOnly ? Icons.filter_alt_off : Icons.filter_alt),
              onPressed: _toggleUnreadFilter,
              tooltip: _showUnreadOnly
                  ? languageProvider.getLocalizedString('show_all')
                  : languageProvider.getLocalizedString('show_unread_only'),
            ),
            IconButton(
              icon: const Icon(Icons.done_all),
              onPressed: () => _markAllAsRead(context),
              tooltip: languageProvider.getLocalizedString('mark_all_as_read'),
            ),
          ],
        ],
      ),
      body: notifications.isEmpty
          ? _buildEmptyState(theme, languageProvider)
          : CustomScrollView(
              slivers: [
                if (_showUnreadOnly)
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: theme.primaryColor.withOpacity(0.1),
                      child: Row(
                        children: [
                          Icon(Icons.filter_alt, color: theme.primaryColor, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            languageProvider.getLocalizedString('showing_unread_only'),
                            style: TextStyle(color: theme.primaryColor, fontSize: 14),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _toggleUnreadFilter,
                            child: Text(
                              languageProvider.getLocalizedString('clear_filter'),
                              style: TextStyle(color: theme.primaryColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (var entry in grouped.entries)
                  SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final notification = entry.value[index];
                            final originalIndex = notifications.indexOf(notification);
                            return _buildNotificationCard(
                              theme,
                              notification,
                              originalIndex,
                              languageProvider,
                            );
                          },
                          childCount: entry.value.length,
                        ),
                      ),
                    ],
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
              ],
            ),
      floatingActionButton: notifications.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _clearAllNotifications(context),
              icon: const Icon(Icons.delete_sweep),
              label: Text(languageProvider.getLocalizedString('clear_all')),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            )
          : null,
    );
  }

  Widget _buildEmptyState(ThemeData theme, LanguageProvider languageProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_off_rounded,
                size: 60,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              languageProvider.getLocalizedString('no_notifications'),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _showUnreadOnly
                  ? languageProvider.getLocalizedString('all_notifications_read')
                  : languageProvider.getLocalizedString('all_caught_up'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            if (_showUnreadOnly)
              ElevatedButton(
                onPressed: _toggleUnreadFilter,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: Text(languageProvider.getLocalizedString('show_all_notifications')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    ThemeData theme,
    Map<String, dynamic> notification,
    int index,
    LanguageProvider languageProvider,
  ) {
    final isRead = notification['read'] as bool;
    final time = notification['time'] as DateTime;
    final icon = notification['icon'] as IconData;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          if (!isRead) _markAsRead(index);
          _showNotificationDetail(context, notification, index);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon with gradient background
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.primaryColor.withOpacity(0.2),
                      theme.primaryColor.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.primaryColor, size: 24),
              ),
              const SizedBox(width: 16),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _localizeTitle(notification['title'], languageProvider),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isRead ? FontWeight.w500 : FontWeight.w600,
                              color: isRead ? Colors.grey.shade700 : Colors.black,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _localizeMessage(notification['message'], languageProvider),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          _getTimeIcon(time),
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTime(time, languageProvider),
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                        const Spacer(),
                        if (notification.containsKey('type'))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getTypeColor(notification['type']!, theme),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _localizeNotificationType(notification['type']!, languageProvider),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getGroupKey(DateTime date, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return languageProvider.getLocalizedString('today');
    if (dateOnly == yesterday) return languageProvider.getLocalizedString('yesterday');
    if (dateOnly.isAfter(today.subtract(const Duration(days: 7)))) {
      return languageProvider.getLocalizedString('this_week');
    }
    return DateFormat.yMMMd().format(date);
  }

  String _localizeTitle(String title, LanguageProvider languageProvider) {
    const titleMap = {
      'Disease Detected': 'disease_detected_title',
      'Weather Alert': 'weather_alert_title',
      'Price Update': 'price_update_title',
      'Irrigation Reminder': 'irrigation_reminder_title',
      'Market Trend': 'market_trend_title',
      'Harvest Time': 'harvest_time_title',
      'Crop Rotation': 'crop_rotation_title',
      'Fertilizer Schedule': 'fertilizer_schedule_title',
      'Pest Warning': 'pest_warning_title',
      'Soil Test Ready': 'soil_test_ready_title',
    };
    final key = titleMap[title] ?? title.toLowerCase().replaceAll(' ', '_');
    return languageProvider.getLocalizedString(key);
  }

  String _localizeMessage(String message, LanguageProvider languageProvider) {
    const messageMap = {
      'Maize leaf blight detected in your field. Take immediate action.': 'disease_detected_message',
      'Heavy rain expected tomorrow. Prepare your drainage systems.': 'weather_alert_message',
      'Wheat prices have increased by 15% in your local market.': 'price_update_message',
      'Time to irrigate your maize field. Soil moisture is low.': 'irrigation_reminder_message',
      'Teff demand is rising. Consider planting more this season.': 'market_trend_message',
      'Your barley is ready for harvest. Best time is early morning.': 'harvest_time_message',
      'It\'s time to rotate your crops to maintain soil fertility.': 'crop_rotation_message',
      'Apply NPK fertilizer to your coffee plants this week.': 'fertilizer_schedule_message',
      'Locust swarm detected in neighboring region. Stay alert.': 'pest_warning_message',
      'Your soil test results are ready. pH level needs adjustment.': 'soil_test_ready_message',
    };
    final key = messageMap[message] ?? 'notification_message_default';
    return languageProvider.getLocalizedString(key);
  }

  String _localizeNotificationType(String type, LanguageProvider languageProvider) {
    const typeMap = {
      'Alert': 'alert',
      'Reminder': 'reminder',
      'Info': 'info',
      'Success': 'success',
      'Warning': 'warning',
      'Update': 'update',
    };
    final key = typeMap[type] ?? type.toLowerCase();
    return languageProvider.getLocalizedString(key);
  }

  IconData _getTimeIcon(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    if (difference.inHours < 1) return Icons.access_time_rounded;
    if (difference.inDays < 1) return Icons.timer_rounded;
    if (difference.inDays < 7) return Icons.calendar_today_rounded;
    return Icons.calendar_month_rounded;
  }

  String _formatTime(DateTime time, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final difference = now.difference(time);
    if (difference.inMinutes < 1) return languageProvider.getLocalizedString('just_now');
    if (difference.inMinutes < 60) {
      return languageProvider.getLocalizedString('minutes_ago')
          .replaceAll('{minutes}', difference.inMinutes.toString());
    }
    if (difference.inHours < 24) {
      return languageProvider.getLocalizedString('hours_ago')
          .replaceAll('{hours}', difference.inHours.toString());
    }
    if (difference.inDays == 1) return languageProvider.getLocalizedString('yesterday');
    if (difference.inDays < 7) {
      return languageProvider.getLocalizedString('days_ago')
          .replaceAll('{days}', difference.inDays.toString());
    }
    return DateFormat('MMM d').format(time);
  }

  String _formatDetailedTime(DateTime time, LanguageProvider languageProvider) {
    final now = DateTime.now();
    final difference = now.difference(time);
    if (difference.inDays < 1) {
      return '${_formatTime(time, languageProvider)} • ${DateFormat.jm().format(time)}';
    }
    return DateFormat.yMMMMd().add_jm().format(time);
  }

  Color _getTypeColor(String type, ThemeData theme) {
    switch (type.toLowerCase()) {
      case 'alert': return Colors.red;
      case 'reminder': return Colors.orange;
      case 'info': return theme.primaryColor;
      case 'success': return Colors.green;
      case 'warning': return Colors.amber;
      case 'update': return Colors.blue;
      default: return theme.primaryColor;
    }
  }
}