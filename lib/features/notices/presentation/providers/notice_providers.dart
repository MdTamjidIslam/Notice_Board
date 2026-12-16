import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/read_state_storage.dart';
import '../../data/datasources/mock_notice_api.dart';
import '../../data/repositories/notice_repository_impl.dart';
import '../../domain/entities/notice.dart';


final mockApiProvider = Provider<MockNoticeApi>((ref) => MockNoticeApi());

final readStorageProvider = Provider<ReadStateStorage>((ref) => ReadStateStorage());

final noticeRepositoryProvider = Provider<NoticeRepositoryImpl>((ref) {
  return NoticeRepositoryImpl(
    api: ref.watch(mockApiProvider),
    storage: ref.watch(readStorageProvider),
  );
});

enum NoticeFilter { all, unread, exams, classes, general }

extension NoticeFilterX on NoticeFilter {
  String? get apiFilter {
    switch (this) {
      case NoticeFilter.unread:
        return 'unread';
      default:
        return null;
    }
  }

  String get labelKey {
    switch (this) {
      case NoticeFilter.all:
        return 'filter_all';
      case NoticeFilter.unread:
        return 'filter_unread';
      case NoticeFilter.exams:
        return 'filter_exams';
      case NoticeFilter.classes:
        return 'filter_classes';
      case NoticeFilter.general:
        return 'filter_general';
    }
  }
}

final filterProvider = StateProvider<NoticeFilter>((ref) => NoticeFilter.all);

final expandedNoticeIdProvider = StateProvider<String?>((ref) => null);

/// Main list state
class NoticesState {
  final List<Notice> notices;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;
  final int unreadCount;

  const NoticesState({
    this.notices = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
    this.unreadCount = 0,
  });

  NoticesState copyWith({
    List<Notice>? notices,
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
    int? unreadCount,
  }) {
    return NoticesState(
      notices: notices ?? this.notices,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class NoticesNotifier extends StateNotifier<NoticesState> {
  NoticesNotifier(this._ref) : super(const NoticesState(isLoading: true)) {
    load();
  }

  final Ref _ref;
  final Set<String> _pendingMarks = {};

  NoticeRepositoryImpl get _repo => _ref.read(noticeRepositoryProvider);
  MockNoticeApi get _api => _ref.read(mockApiProvider);

  Future<void> load({bool refresh = false}) async {
    if (refresh) {
      state = state.copyWith(isRefreshing: true, clearError: true);
    } else {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final filter = _ref.read(filterProvider);
      // Client-side category filter after fetch
      final response = await _repo.getNotices(filter: filter.apiFilter);
      var list = response.notices;
      if (filter == NoticeFilter.exams) {
        list = list.where((n) => n.category == 'exams').toList();
      } else if (filter == NoticeFilter.classes) {
        list = list.where((n) => n.category == 'classes').toList();
      } else if (filter == NoticeFilter.general) {
        list = list.where((n) => n.category == 'general').toList();
      }
      final unread = list.where((n) => !n.isRead).length;
      // Also compute global unread for badge (from full list without category)
      final full = await _repo.getNotices();
      final globalUnread = full.notices.where((n) => !n.isRead).length;
      state = NoticesState(
        notices: list,
        isLoading: false,
        isRefreshing: false,
        unreadCount: globalUnread,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: e.toString(),
      );
    }
  }

  Future<void> markAsReadOptimistic(String id) async {
    if (_pendingMarks.contains(id)) return;
    final index = state.notices.indexWhere((n) => n.id == id);
    if (index < 0) return;
    final notice = state.notices[index];
    if (notice.isRead) return;

    _pendingMarks.add(id);
    // Optimistic update
    final updated = List<Notice>.from(state.notices);
    updated[index] = notice.copyWith(isRead: true);
    state = state.copyWith(
      notices: updated,
      unreadCount: (state.unreadCount - 1).clamp(0, 999),
    );
    _ref.read(expandedNoticeIdProvider.notifier).state = id;

    try {
      await _repo.markAsRead(id);
    } catch (_) {
      // Rollback
      final rolled = List<Notice>.from(state.notices);
      final i = rolled.indexWhere((n) => n.id == id);
      if (i >= 0) {
        rolled[i] = rolled[i].copyWith(isRead: false);
      }
      state = state.copyWith(
        notices: rolled,
        unreadCount: state.unreadCount + 1,
      );
      rethrow;
    } finally {
      _pendingMarks.remove(id);
    }
  }

  Future<void> markAllReadOptimistic() async {
    if (_pendingMarks.contains('__all__')) return;
    final unreadIds =
        state.notices.where((n) => !n.isRead).map((n) => n.id).toList();
    if (unreadIds.isEmpty) return;

    _pendingMarks.add('__all__');
    final previous = List<Notice>.from(state.notices);
    final updated = state.notices
        .map((n) => n.isRead ? n : n.copyWith(isRead: true))
        .toList();
    final prevUnread = state.unreadCount;
    state = state.copyWith(notices: updated, unreadCount: 0);

    try {
      await _repo.markAllAsRead();
      await _repo.persistAllRead(unreadIds);
    } catch (_) {
      state = state.copyWith(notices: previous, unreadCount: prevUnread);
      rethrow;
    } finally {
      _pendingMarks.remove('__all__');
    }
  }

  /// Debug helpers exposed for QA
  void debugFailNextLoad() => _api.failNextLoad = true;
  void debugFailNextSave() => _api.failNextSave = true;
  void debugSetDelay(Duration d) => _api.delay = d;
}

final noticesProvider =
    StateNotifierProvider<NoticesNotifier, NoticesState>((ref) {
  // Rebuild when filter changes
  ref.watch(filterProvider);
  return NoticesNotifier(ref);
});
