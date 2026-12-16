import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/notice_providers.dart';
import '../widgets/notice_card.dart';
import '../widgets/states.dart';

class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(noticesProvider);
    final filter = ref.watch(filterProvider);
    final expandedId = ref.watch(expandedNoticeIdProvider);
    final notifier = ref.read(noticesProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('app_title'.tr()),
        actions: [
          if (state.unreadCount > 0 && !state.isLoading)
            TextButton(
              onPressed: () async {
                try {
                  await notifier.markAllReadOptimistic();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('couldnt_mark_read'.tr()),
                        action: SnackBarAction(
                          label: 'retry'.tr().toUpperCase(),
                          textColor: Colors.white,
                          onPressed: () => notifier.markAllReadOptimistic(),
                        ),
                        backgroundColor: AppColors.textDark,
                      ),
                    );
                  }
                }
              },
              child: Text(
                'mark_all_read'.tr(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Language',
            icon: Text(
              context.locale.languageCode == 'bn' ? 'EN' : 'বাং',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.primary,
              ),
            ),
            onPressed: () {
              final next = context.locale.languageCode == 'bn'
                  ? const Locale('en')
                  : const Locale('bn');
              context.setLocale(next);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 22),
            onSelected: (v) {
              if (v == 'fail_load') {
                notifier.debugFailNextLoad();
                notifier.load(refresh: true);
              } else if (v == 'fail_save') {
                notifier.debugFailNextSave();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Next save will fail once (debug)'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else if (v == 'fast') {
                notifier.debugSetDelay(const Duration(milliseconds: 400));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Load delay set to 400ms'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else if (v == 'slow') {
                notifier.debugSetDelay(const Duration(seconds: 5));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Load delay set to 5s (default)'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'fail_load', child: Text('Debug: fail next load')),
              PopupMenuItem(
                  value: 'fail_save', child: Text('Debug: fail next save')),
              PopupMenuItem(
                  value: 'fast', child: Text('Debug: fast load (0.4s)')),
              PopupMenuItem(
                  value: 'slow', child: Text('Debug: slow load (5s)')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterChips(
            selected: filter,
            unreadCount: state.unreadCount,
            onSelected: (f) {
              ref.read(filterProvider.notifier).state = f;
            },
          ),
          Expanded(
            child: _Body(
              state: state,
              filter: filter,
              expandedId: expandedId,
              onRetry: () => notifier.load(refresh: true),
              onRefresh: () => notifier.load(refresh: true),
              onTapNotice: (id) async {
                // Toggle expand if already read & expanded
                final current = ref.read(expandedNoticeIdProvider);
                if (current == id) {
                  ref.read(expandedNoticeIdProvider.notifier).state = null;
                  return;
                }
                try {
                  await notifier.markAsReadOptimistic(id);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('couldnt_mark_read'.tr()),
                        action: SnackBarAction(
                          label: 'retry'.tr().toUpperCase(),
                          textColor: Colors.white,
                          onPressed: () =>
                              notifier.markAsReadOptimistic(id),
                        ),
                        backgroundColor: AppColors.textDark,
                      ),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.selected,
    required this.unreadCount,
    required this.onSelected,
  });

  final NoticeFilter selected;
  final int unreadCount;
  final ValueChanged<NoticeFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final filters = [
      NoticeFilter.all,
      NoticeFilter.unread,
      NoticeFilter.exams,
      NoticeFilter.classes,
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: filters.map((f) {
          final isSelected = f == selected;
          final label = f.labelKey.tr();
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              showCheckmark: false,
              label: Text(
                f == NoticeFilter.unread && unreadCount > 0
                    ? '$label ($unreadCount)'
                    : label,
              ),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              backgroundColor: Colors.white,
              selectedColor: AppColors.primary,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
              onSelected: (_) => onSelected(f),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.filter,
    required this.expandedId,
    required this.onRetry,
    required this.onRefresh,
    required this.onTapNotice,
  });

  final NoticesState state;
  final NoticeFilter filter;
  final String? expandedId;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String id) onTapNotice;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.notices.isEmpty) {
      return const SkeletonList();
    }
    if (state.error != null && state.notices.isEmpty) {
      return ErrorState(onRetry: onRetry);
    }
    if (state.notices.isEmpty) {
      if (filter == NoticeFilter.unread) {
        return EmptyState(
          title: 'all_caught_up'.tr(),
          subtitle: 'all_caught_up_subtitle'.tr(),
        );
      }
      return EmptyState(
        title: 'no_notices_yet'.tr(),
        subtitle: 'no_notices_subtitle'.tr(),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: state.notices.length,
        itemBuilder: (context, index) {
          final notice = state.notices[index];
          return NoticeCard(
            notice: notice,
            isExpanded: expandedId == notice.id,
            onTap: () => onTapNotice(notice.id),
          );
        },
      ),
    );
  }
}
