
import '../../../../core/storage/read_state_storage.dart';
import '../../domain/entities/notice.dart';
import '../../domain/repositories/notice_repository.dart';
import '../datasources/mock_notice_api.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  NoticeRepositoryImpl({
    required MockNoticeApi api,
    required ReadStateStorage storage,
  })  : _api = api,
        _storage = storage;

  final MockNoticeApi _api;
  final ReadStateStorage _storage;
  bool _hydrated = false;

  Future<void> _hydrate() async {
    if (_hydrated) return;
    final local = await _storage.getReadIds();
    _api.applyLocalReadState(local);
    _hydrated = true;
  }

  @override
  Future<NoticesResponse> getNotices({String? filter}) async {
    await _hydrate();
    return _api.getNotices(filter: filter);
  }

  @override
  Future<void> markAsRead(String id) async {
    await _api.markRead(id);
    await _storage.setRead(id, true);
  }

  @override
  Future<int> markAllAsRead() async {
    final result = await _api.markAllRead();
    // We don't know all ids here easily; storage will be updated by caller
    // or we refresh. For simplicity the provider will update storage.
    return result['updated'] as int? ?? 0;
  }

  Future<void> persistRead(String id, bool isRead) async {
    await _storage.setRead(id, isRead);
    _api.setReadFlag(id, isRead);
  }

  Future<void> persistAllRead(List<String> ids) async {
    await _storage.setAllRead(ids);
    for (final id in ids) {
      _api.setReadFlag(id, true);
    }
  }
}
