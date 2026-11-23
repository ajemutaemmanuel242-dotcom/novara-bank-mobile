import 'package:flutter/material.dart';

import '../../services/notification_service.dart';
import '../network/api_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {
  static const Color primary = Color(0xFF145C42);
  static const Color background = Color(0xFFF5F7F6);

  String _selectedFilter = 'All';

  List<Map<String, dynamic>> _notifications = [];

  bool _isLoading = true;
  bool _isUpdating = false;
  String? _errorMessage;

  String? get _authToken =>
      NotificationService.instance.authToken;

  int get _unreadCount => _notifications
      .where((notification) => notification['read'] == false)
      .length;

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_selectedFilter == 'Unread') {
      return _notifications
          .where((notification) => notification['read'] == false)
          .toList();
    }

    return _notifications;
  }

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  // ============================================================
  // LOAD NOTIFICATIONS FROM BACKEND
  // ============================================================

  Future<void> _loadNotifications() async {
    final token = _authToken;

    if (token == null || token.isEmpty) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Your login session could not be found. Please log in again.';
      });

      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ApiService.getNotifications(
        token: token,
        limit: 50,
        offset: 0,
      );

      if (!mounted) return;

      if (result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Could not load notifications.',
        );
      }

      final rawNotifications = result['notifications'];

      if (rawNotifications is! List) {
        throw Exception('Invalid notification response from server.');
      }

      final loadedNotifications = rawNotifications.map((item) {
        final notification =
            Map<String, dynamic>.from(item as Map);

        final type = notification['type']?.toString() ?? 'account';

        final createdAt =
            DateTime.tryParse(
              notification['created_at']?.toString() ?? '',
            )?.toLocal();

        final isRead = notification['is_read'] == true;

        final style = _getNotificationStyle(type);

        return <String, dynamic>{
          'id': int.tryParse(
            notification['id'].toString(),
          ),
          'title': notification['title']?.toString() ?? '',
          'message': notification['message']?.toString() ?? '',
          'type': type,
          'icon': style['icon'],
          'color': style['color'],
          'time': _formatDate(createdAt),
          'read': isRead,
          'createdAt': createdAt,
        };
      }).toList();

      setState(() {
        _notifications = loadedNotifications;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  // ============================================================
  // NOTIFICATION STYLE
  // ============================================================

  Map<String, dynamic> _getNotificationStyle(String type) {
    switch (type.toLowerCase()) {
      case 'transaction':
      case 'transactions':
      case 'transfer':
      case 'deposit':
      case 'withdrawal':
        return {
          'icon': Icons.receipt_long_outlined,
          'color': const Color(0xFFB7791F),
        };

      case 'security':
        return {
          'icon': Icons.shield_outlined,
          'color': const Color(0xFF2878C8),
        };

      case 'airtime':
      case 'data':
      case 'bill':
      case 'payment':
        return {
          'icon': Icons.payments_outlined,
          'color': const Color(0xFF2878C8),
        };

      case 'savings':
        return {
          'icon': Icons.savings_outlined,
          'color': const Color(0xFF145C42),
        };

      default:
        return {
          'icon': Icons.notifications_active_outlined,
          'color': const Color(0xFF7655C5),
        };
    }
  }

  // ============================================================
  // FORMAT NOTIFICATION DATE
  // ============================================================

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Recently';
    }

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    }

    if (difference.inHours < 24 &&
        now.day == date.day &&
        now.month == date.month &&
        now.year == date.year) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    }

    final yesterday = now.subtract(const Duration(days: 1));

    if (date.day == yesterday.day &&
        date.month == yesterday.month &&
        date.year == yesterday.year) {
      return 'Yesterday';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // ============================================================
  // MARK ONE NOTIFICATION AS READ
  // ============================================================

  Future<void> _markAsRead(
    Map<String, dynamic> notification,
  ) async {
    if (notification['read'] == true) return;

    final token = _authToken;
    final notificationId = notification['id'];

    if (token == null || notificationId is! int) return;

    try {
      final result = await ApiService.markNotificationAsRead(
        token: token,
        notificationId: notificationId,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          notification['read'] = true;
        });
      } else {
        _showMessage(
          result['message']?.toString() ??
              'Could not update notification.',
        );
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Could not update notification.');
    }
  }

  // ============================================================
  // MARK ALL NOTIFICATIONS AS READ
  // ============================================================

  Future<void> _markAllAsRead() async {
    final token = _authToken;

    if (token == null || _unreadCount == 0 || _isUpdating) {
      return;
    }

    setState(() {
      _isUpdating = true;
    });

    try {
      final result =
          await ApiService.markAllNotificationsAsRead(
        token: token,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          for (final notification in _notifications) {
            notification['read'] = true;
          }
        });

        _showMessage('All notifications marked as read.');
      } else {
        _showMessage(
          result['message']?.toString() ??
              'Could not update notifications.',
        );
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Could not update notifications.');
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // BUILD SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final notifications = _filteredNotifications;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF18352A),
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _isUpdating ? null : _markAllAsRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  color: primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _headerCard(),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Row(
                children: [
                  _filterButton('All'),
                  const SizedBox(width: 10),
                  _filterButton('Unread'),
                ],
              ),
            ),

            Expanded(
              child: _buildNotificationContent(notifications),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER CARD
  // ============================================================

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF145C42),
              Color(0xFF0D3D2C),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.notifications_active_outlined,
                color: Colors.white,
                size: 29,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your notifications',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _unreadCount == 0
                        ? 'You are all caught up!'
                        : 'You have $_unreadCount unread notification${_unreadCount == 1 ? '' : 's'}.',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (_unreadCount > 0)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$_unreadCount',
                  style: const TextStyle(
                    color: primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NOTIFICATION CONTENT
  // ============================================================

  Widget _buildNotificationContent(
    List<Map<String, dynamic>> notifications,
  ) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primary,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              const Text(
                'Could not load notifications',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF18352A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loadNotifications,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (notifications.isEmpty) {
      return _emptyState();
    }

    return RefreshIndicator(
      color: primary,
      onRefresh: _loadNotifications,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: notifications.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final notification = notifications[index];

          return _notificationCard(notification);
        },
      ),
    );
  }

  // ============================================================
  // FILTER BUTTON
  // ============================================================

  Widget _filterButton(String label) {
    final selected = _selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: selected
                ? primary
                : const Color(0xFFE0E7E2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : const Color(0xFF18352A),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // NOTIFICATION CARD
  // ============================================================

  Widget _notificationCard(
    Map<String, dynamic> notification,
  ) {
    final bool isRead = notification['read'] as bool;
    final Color iconColor = notification['color'] as Color;

    return InkWell(
      onTap: () => _showNotificationDetails(notification),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead
              ? Colors.white
              : const Color(0xFFEDF6F0),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isRead
                ? const Color(0xFFEAEFEC)
                : const Color(0xFFD4E9DC),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                notification['icon'] as IconData,
                color: iconColor,
                size: 23,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification['title'] as String,
                          style: const TextStyle(
                            color: Color(0xFF18352A),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    notification['message'] as String,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    notification['time'] as String,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFE8F3ED),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 45,
                color: primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No notifications',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF18352A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedFilter == 'Unread'
                  ? 'You have read all your notifications.'
                  : 'Your notifications will appear here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NOTIFICATION DETAILS
  // ============================================================

  void _showNotificationDetails(
    Map<String, dynamic> notification,
  ) {
    _markAsRead(notification);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            12,
            24,
            30,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color:
                      (notification['color'] as Color).withValues(
                    alpha: 0.10,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  notification['icon'] as IconData,
                  color: notification['color'] as Color,
                  size: 28,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                notification['title'] as String,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF18352A),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                notification['message'] as String,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                notification['time'] as String,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    minimumSize:
                        const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
