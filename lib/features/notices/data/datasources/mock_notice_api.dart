import 'dart:convert';
import 'package:flutter/services.dart';

import '../../domain/entities/notice.dart';


/// In-memory mock API that answers after a delay so loading skeletons show.
/// Supports a debug switch to fail the next load or save once.
class MockNoticeApi {
  MockNoticeApi();

  final Map<String, bool> _readFlags = {};
  bool failNextLoad = false;
  bool failNextSave = false;
  Duration delay = const Duration(seconds: 5); // brief requires 5s for loading demo
  Duration saveDelay = const Duration(milliseconds: 600);

  List<Notice>? _cachedNotices;

  Future<void> _ensureLoaded() async {
    if (_cachedNotices != null) return;
    final raw = await rootBundle.loadString('assets/mock/notices.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final response = NoticesResponse.fromJson(map);
    _cachedNotices = response.notices;
    for (final n in _cachedNotices!) {
      _readFlags.putIfAbsent(n.id, () => n.isRead);
    }
  }

  Future<NoticesResponse> getNotices({String? filter}) async {
    await Future.delayed(delay);
    if (failNextLoad) {
      failNextLoad = false;
      throw Exception('Network error');
    }
    await _ensureLoaded();
    var list = _cachedNotices!
        .map((n) => n.copyWith(isRead: _readFlags[n.id] ?? n.isRead))
        .toList();
    if (filter == 'unread') {
      list = list.where((n) => !n.isRead).toList();
    }
    // newest first
    list.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return NoticesResponse(
      serverTime: DateTime.now().toUtc(),
      notices: list,
    );
  }

  Future<Map<String, dynamic>> markRead(String id) async {
    await Future.delayed(saveDelay);
    if (failNextSave) {
      failNextSave = false;
      throw Exception('Save failed');
    }
    _readFlags[id] = true;
    return {'id': id, 'is_read': true};
  }

  Future<Map<String, dynamic>> markAllRead() async {
    await Future.delayed(saveDelay);
    if (failNextSave) {
      failNextSave = false;
      throw Exception('Save failed');
    }
    int count = 0;
    for (final entry in _readFlags.entries) {
      if (!entry.value) count++;
      _readFlags[entry.key] = true;
    }
    return {'updated': count};
  }

  /// Apply local storage overrides on top of mock defaults.
  void applyLocalReadState(Set<String> localReadIds) {
    for (final id in localReadIds) {
      _readFlags[id] = true;
    }
  }

  void setReadFlag(String id, bool isRead) {
    _readFlags[id] = isRead;
  }
}
