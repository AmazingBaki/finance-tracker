import 'package:flutter/foundation.dart';

import '../../models/notification_preference.dart';
import '../../models/user_notification.dart';
import 'notifications_repository.dart';

class NotificationsController extends ChangeNotifier {
  NotificationsController(this._repository);

  final NotificationsRepository _repository;

  List<UserNotification> _items = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  bool _unreadFilter = false;
  NotificationPreference? _preferences;
  String? _errorMessage;

  List<UserNotification> get items => _items;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get unreadFilter => _unreadFilter;
  NotificationPreference? get preferences => _preferences;
  String? get errorMessage => _errorMessage;

  Future<void> load({bool? unreadOnly}) async {
    if (unreadOnly != null) {
      _unreadFilter = unreadOnly;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _repository.fetchNotifications(
        unreadOnly: _unreadFilter,
      );
      _items = res.items;
      _unreadCount = res.unreadCount;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      final updated = await _repository.markAsRead(id);
      final idx = _items.indexWhere((e) => e.id == id);
      if (idx != -1) {
        if (!_items[idx].isRead && _unreadCount > 0) {
          _unreadCount--;
        }
        _items[idx] = updated;
        if (_unreadFilter) {
          _items.removeAt(idx);
        }
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _repository.markAllAsRead();
      _unreadCount = 0;
      _items = _items.map((e) => e.copyWith(isRead: true)).toList();
      if (_unreadFilter) {
        _items.clear();
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      final item = _items.firstWhere(
        (e) => e.id == id,
        orElse: () => UserNotification(
          id: '',
          type: '',
          title: '',
          body: '',
          isRead: true,
        ),
      );
      if (!item.isRead && _unreadCount > 0) {
        _unreadCount--;
      }
      _items.removeWhere((e) => e.id == id);
      notifyListeners();
      await _repository.deleteNotification(id);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadPreferences() async {
    try {
      _preferences = await _repository.fetchPreferences();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> updatePreferences(NotificationPreference prefs) async {
    try {
      _preferences = await _repository.updatePreferences(prefs);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> sendTestNotification() async {
    try {
      final item = await _repository.sendTestNotification();
      _items.insert(0, item);
      _unreadCount++;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }
}
