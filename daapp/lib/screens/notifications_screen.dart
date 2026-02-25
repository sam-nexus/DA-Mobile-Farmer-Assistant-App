import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:farmer_assistant/utils/mock_data.dart';
import 'package:farmer_assistant/providers/language_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<Map<String, dynamic>> notifications;
  bool _showUnreadOnly = false;

  @override
  void initState() {
    super.initState();
    notifications = MockData.getNotifications();
  }

  void _markAllAsRead(BuildContext context) {
    setState(() {
      for (var notification in notifications) {
        notification['read'] = true;
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.read<LanguageProvider>().getLocalizedString('all_notifications_marked_read'),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  void _markAsRead(int index) {
    setState(() {
      notifications[index]['read'] = true;
    });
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.read<LanguageProvider>().getLocalizedString('cancel'),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                notifications.clear();
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(
              context.read<LanguageProvider>().getLocalizedString('clear_all'),
            ),
          ),
        ],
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          languageProvider.getLocalizedString('notifications'),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        actions: [
          if (notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_list_rounded),
              onPressed: _toggleUnreadFilter,
              tooltip: _showUnreadOnly
                  ? languageProvider.getLocalizedString('show_all')
                  : languageProvider.getLocalizedString('show_unread_only'),
            ),
          if (notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.check_circle_outline),
              onPressed: () => _markAllAsRead(context),
              tooltip: languageProvider.getLocalizedString('mark_all_as_read'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_showUnreadOnly)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: theme.primaryColor.withOpacity(0.1),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt,
                    color: theme.primaryColor,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    languageProvider.getLocalizedString('showing_unread_only'),
                    style: TextStyle(
                      color: theme.primaryColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _toggleUnreadFilter,
                    child: Text(
                      languageProvider.getLocalizedString('clear_filter'),
                      style: TextStyle(
                        color: theme.primaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: filteredNotifications.isEmpty
                ? _buildEmptyState(theme, languageProvider)
                : _buildNotificationList(theme, filteredNotifications, languageProvider),
          ),
        ],
      ),
      floatingActionButton: notifications.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _clearAllNotifications(context),
              icon: const Icon(Icons.clear_all),
              label: Text(languageProvider.getLocalizedString('clear_all')),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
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
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _showUnreadOnly
                  ? languageProvider.getLocalizedString('all_notifications_read')
                  : languageProvider.getLocalizedString('all_caught_up'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            if (_showUnreadOnly)
              ElevatedButton(
                onPressed: _toggleUnreadFilter,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                ),
                child: Text(languageProvider.getLocalizedString('show_all_notifications')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationList(
    ThemeData theme,
    List<Map<String, dynamic>> notifications,
    LanguageProvider languageProvider,
  ) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final notification = notifications[index];
                return _buildNotificationCard(
                  theme,
                  notification,
                  index,
                  languageProvider,
                );
              },
              childCount: notifications.length,
            ),
          ),
        ),
      ],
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
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.dividerColor.withOpacity(0.1),
        ),
      ),
      child: InkWell(
        onTap: () => _markAsRead(notifications.indexOf(notification)),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colorScheme.primary.withOpacity(0.15),
                      colorScheme.primary.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _localizeTitle(
                                  notification['title'] as String,
                                  languageProvider,
                                ),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: isRead
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                  color: isRead
                                      ? colorScheme.onSurface.withOpacity(0.8)
                                      : colorScheme.onSurface,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _localizeMessage(
                                  notification['message'] as String,
                                  languageProvider,
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onSurface.withOpacity(0.6),
                                  height: 1.4,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.only(left: 8, top: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withOpacity(0.3),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _getTimeIcon(time),
                                size: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatTime(time, languageProvider),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (notification.containsKey('type'))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getTypeColor(
                                notification['type'] as String,
                                theme,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _localizeNotificationType(
                                notification['type'] as String,
                                languageProvider,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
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

  String _localizeTitle(String title, LanguageProvider languageProvider) {
    // Map mock data titles to translation keys
    final titleMap = {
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
    // Map mock data messages to translation keys
    final messageMap = {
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
    final typeMap = {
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
    if (difference.inDays < 365) return DateFormat('MMM d').format(time);
    return DateFormat('MMM d, yyyy').format(time);
  }

  Color _getTypeColor(String type, ThemeData theme) {
    switch (type.toLowerCase()) {
      case 'alert':
        return Colors.red;
      case 'reminder':
        return Colors.orange;
      case 'info':
        return theme.primaryColor;
      case 'success':
        return Colors.green;
      case 'warning':
        return Colors.amber;
      case 'update':
        return Colors.blue;
      default:
        return theme.primaryColor;
    }
  }
}