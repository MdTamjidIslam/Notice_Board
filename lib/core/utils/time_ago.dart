import 'package:easy_localization/easy_localization.dart';

String formatTimeAgo(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date.toLocal());

  if (diff.inMinutes < 1) return 'just_now'.tr();
  if (diff.inMinutes < 60) {
    return 'minutes_ago'.tr(args: [diff.inMinutes.toString()]);
  }
  if (diff.inHours < 24) {
    return 'hours_ago'.tr(args: [diff.inHours.toString()]);
  }
  if (diff.inDays == 1) return 'yesterday'.tr();
  if (diff.inDays < 7) {
    return 'days_ago'.tr(args: [diff.inDays.toString()]);
  }
  return DateFormat('dd MMM').format(date.toLocal());
}

String categoryLabel(String category) {
  switch (category.toLowerCase()) {
    case 'exams':
      return 'filter_exams'.tr();
    case 'classes':
      return 'filter_classes'.tr();
    case 'general':
      return 'filter_general'.tr();
    default:
      return category;
  }
}
