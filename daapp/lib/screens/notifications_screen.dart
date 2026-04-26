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

class _NotificationsScreenState extends State<NotificationsScreen>
    with AutomaticKeepAliveClientMixin {
  late List<Map<String, dynamic>> _notifications;
  bool _showUnreadOnly = false;
  bool _isLoading = true;
  int _unreadCount = 0;
  final NotificationService _notificationService = NotificationService();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _notifications = [];
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await _loadNotifications();
    await _loadUnreadCount();
  }

  Future<void> _loadNotifications() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    setState(() => _isLoading = true);
    try {
      final loaded = await _notificationService.fetchNotifications(authProvider.token!);
      setState(() {
        _notifications = loaded.map((n) => _parseApiNotification(n)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar('error_loading_notifications');
    }
  }

  Future<void> _loadUnreadCount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final count = await _notificationService.getUnreadCount(authProvider.token!);
    if (mounted) {
      setState(() => _unreadCount = count);
    }
  }

  Map<String, dynamic> _parseApiNotification(Map<String, dynamic> apiData) {
    return {
      'id': apiData['id']?.toString(),
      'title': apiData['title'] ?? 'Notification',
      'message': apiData['message'] ?? '',
      'time': DateTime.tryParse(apiData['created_at'] ?? '') ?? DateTime.now(),
      'read': apiData['is_read'] ?? false,
      'type': apiData['type'] ?? 'info',
    };
  }

  Future<void> _markAllAsRead() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final unreadIds = _notifications
        .where((n) => !n['read'])
        .map((n) => n['id'].toString())
        .toList();

    if (unreadIds.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    int successCount = 0;
    for (var id in unreadIds) {
      final success = await _notificationService.markAsRead(id, authProvider.token!);
      if (success) successCount++;
    }

    if (mounted) Navigator.pop(context);
    _showSnackBar('marked_all_read');
    await _loadNotifications();
    await _loadUnreadCount();
  }

  Future<void> _markAsRead(String id) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    final success = await _notificationService.markAsRead(id, authProvider.token!);
    if (success) {
      await _loadNotifications();
      await _loadUnreadCount();
    } else {
      _showSnackBar('error_marking_read');
    }
  }

  void _toggleUnreadFilter() {
    setState(() => _showUnreadOnly = !_showUnreadOnly);
  }

  void _clearAllNotifications() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          context.read<LanguageProvider>().getLocalizedString('clear_all_notifications'),
        ),
        content: Text(
          context.read<LanguageProvider>().getLocalizedString('clear_all_notifications_warning'),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.read<LanguageProvider>().getLocalizedString('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _notifications.clear());
              Navigator.pop(ctx);
              _showSnackBar('cleared_all');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(context.read<LanguageProvider>().getLocalizedString('clear_all')),
          ),
        ],
      ),
    );
  }

  void _showNotificationDetail(Map<String, dynamic> notification) {
    final isRead = notification['read'];

    if (!isRead) {
      _markAsRead(notification['id'].toString());
    }

    final formattedTime = DateFormat('MMM dd, yyyy • hh:mm a').format(notification['time']);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Message',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Theme.of(context).iconTheme.color),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                notification['message'],
                style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                formattedTime,
                style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.read<LanguageProvider>().getLocalizedString('close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.read<LanguageProvider>().getLocalizedString(key)),
        backgroundColor: Theme.of(context).primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_showUnreadOnly) {
      return _notifications.where((n) => !n['read']).toList();
    }
    return _notifications;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final languageProvider = context.watch<LanguageProvider>();
    final isDarkMode = theme.brightness == Brightness.dark;
    final filtered = _filteredNotifications;

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (var notification in filtered) {
      final date = notification['time'] as DateTime;
      final groupKey = _getGroupKey(date, languageProvider);
      grouped.putIfAbsent(groupKey, () => []).add(notification);
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          languageProvider.getLocalizedString('notifications'),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: isDarkMode ? Colors.black : Colors.white,
        actions: [
          if (_notifications.isNotEmpty) ...[
            if (_unreadCount > 0)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  label: Text('$_unreadCount'),
                  backgroundColor: Colors.red,
                  labelStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
              ),
            IconButton(
              icon: Icon(
                _showUnreadOnly ? Icons.filter_alt_off : Icons.filter_alt,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
              onPressed: _toggleUnreadFilter,
              tooltip: _showUnreadOnly
                  ? languageProvider.getLocalizedString('show_all')
                  : languageProvider.getLocalizedString('show_unread_only'),
            ),
            IconButton(
              icon: Icon(
                Icons.done_all,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
              onPressed: _unreadCount > 0 ? _markAllAsRead : null,
              tooltip: languageProvider.getLocalizedString('mark_all_as_read'),
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadNotifications();
          await _loadUnreadCount();
        },
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
                ? _buildEmptyState(theme, languageProvider)
                : CustomScrollView(
                    slivers: [
                      if (_showUnreadOnly)
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.primaryColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.filter_alt, color: theme.primaryColor, size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  languageProvider.getLocalizedString('showing_unread_only'),
                                  style: TextStyle(color: theme.primaryColor, fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: _toggleUnreadFilter,
                                  child: Text(
                                    languageProvider.getLocalizedString('clear_filter'),
                                    style: TextStyle(color: theme.primaryColor, fontSize: 13, fontWeight: FontWeight.w600),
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
                                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                                child: Text(
                                  entry.key,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, idx) {
                                  final notification = entry.value[idx];
                                  final originalIndex = _notifications.indexOf(notification);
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
      ),
      floatingActionButton: _notifications.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _clearAllNotifications,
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
    final isDarkMode = theme.brightness == Brightness.dark;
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
                color: theme.primaryColor.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_off_rounded,
                size: 60,
                color: theme.primaryColor.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              languageProvider.getLocalizedString('no_notifications'),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: theme.textTheme.headlineSmall?.color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _showUnreadOnly
                  ? languageProvider.getLocalizedString('all_notifications_read')
                  : languageProvider.getLocalizedString('all_caught_up'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: isDarkMode ? Colors.white70 : Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            if (_showUnreadOnly)
              ElevatedButton(
                onPressed: _toggleUnreadFilter,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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
    final isDarkMode = theme.brightness == Brightness.dark;

    String messagePreview = notification['message'];
    if (messagePreview.length > 50) {
      messagePreview = '${messagePreview.substring(0, 50)}...';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1.5,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: theme.cardColor,
      child: InkWell(
        onTap: () => _showNotificationDetail(notification),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isRead
                      ? theme.primaryColor.withOpacity(0.1)
                      : theme.primaryColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isRead ? Icons.mark_email_read : Icons.notifications_active,
                  color: theme.primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      messagePreview,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isRead ? FontWeight.normal : FontWeight.w600,
                        color: isRead
                            ? (isDarkMode ? Colors.white70 : Colors.grey.shade700)
                            : theme.textTheme.bodyLarge?.color,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatTime(time, languageProvider),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isRead)
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper methods
  String _getGroupKey(DateTime date, LanguageProvider lp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return lp.getLocalizedString('today');
    if (dateOnly == yesterday) return lp.getLocalizedString('yesterday');
    if (dateOnly.isAfter(today.subtract(const Duration(days: 7)))) {
      return lp.getLocalizedString('this_week');
    }
    return DateFormat.yMMMd().format(date);
  }

  String _localizeTitle(String title, LanguageProvider lp) {
    const map = {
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
    final key = map[title] ?? title.toLowerCase().replaceAll(' ', '_');
    return lp.getLocalizedString(key);
  }

  String _localizeMessage(String message, LanguageProvider lp) {
    const map = {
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
    final key = map[message] ?? 'notification_message_default';
    return lp.getLocalizedString(key);
  }

  String _localizeNotificationType(String type, LanguageProvider lp) {
    const map = {
      'Alert': 'alert',
      'Reminder': 'reminder',
      'Info': 'info',
      'Success': 'success',
      'Warning': 'warning',
      'Update': 'update',
    };
    final key = map[type] ?? type.toLowerCase();
    return lp.getLocalizedString(key);
  }

  String _formatTime(DateTime time, LanguageProvider lp) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return lp.getLocalizedString('just_now');
    if (diff.inMinutes < 60) {
      return lp.getLocalizedString('minutes_ago').replaceAll('{minutes}', diff.inMinutes.toString());
    }
    if (diff.inHours < 24) {
      return lp.getLocalizedString('hours_ago').replaceAll('{hours}', diff.inHours.toString());
    }
    if (diff.inDays == 1) return lp.getLocalizedString('yesterday');
    if (diff.inDays < 7) {
      return lp.getLocalizedString('days_ago').replaceAll('{days}', diff.inDays.toString());
    }
    return DateFormat('MMM d').format(time);
  }

  String _formatDetailedTime(DateTime time, LanguageProvider lp) {
    final diff = DateTime.now().difference(time);
    if (diff.inDays < 1) {
      return '${_formatTime(time, lp)} • ${DateFormat.jm().format(time)}';
    }
    return DateFormat.yMMMMd().add_jm().format(time);
  }
}