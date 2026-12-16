
import '../entities/notice.dart';

abstract class NoticeRepository {
  Future<NoticesResponse> getNotices({String? filter});
  Future<void> markAsRead(String id);
  Future<int> markAllAsRead();
}
