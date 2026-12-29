import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:server_express/getx/file_controller.dart';
import 'package:server_express/getx/general_controller.dart' show isDesktop;
import 'package:server_express/getx/ssh_controller.dart';
import 'header/header_button_item.dart';

class TransferButton extends StatelessWidget {
  const TransferButton({super.key, this.desktop = false});
  final bool desktop;
  @override
  Widget build(BuildContext context) {
    final controller = Get.find<FileController>();
    void open() =>
        showDialog<void>(context: context, builder: (_) => _Tasks(controller));
    return Obx(() {
      final tasks = controller.tasks;
      final active = tasks.where((t) => t.active).toList();
      final failed =
          controller.taskError.isNotEmpty ||
          tasks.any((t) => t.state == 'failed');
      final total = active.fold(0, (sum, t) => sum + t.progress.totalBytes);
      final done = active.fold(
        0,
        (sum, t) => sum + t.progress.transferredBytes,
      );
      final percent = total == 0 || active.any((t) => t.state == 'scanning')
          ? null
          : (done * 100 / total).floor().clamp(0, 99);
      final label = active.isEmpty
          ? 'transfers'.tr
          : '${active.length} · ${percent == null ? "…" : "$percent%"}';
      final icon = failed
          ? FontAwesomeIcons.circleExclamation
          : active.isNotEmpty
          ? FontAwesomeIcons.arrowsRotate
          : tasks.isEmpty
          ? FontAwesomeIcons.rightLeft
          : tasks.first.state == 'cancelled'
          ? FontAwesomeIcons.solidCircleXmark
          : FontAwesomeIcons.solidCircleCheck;
      if (desktop) {
        return Tooltip(
          message: 'transfers'.tr,
          child: FilledButton.icon(
            onPressed: open,
            style: headerButtonStyle(),
            icon: FaIcon(icon, size: 14),
            label: Text(label),
          ),
        );
      }
      if (active.isEmpty) {
        return IconButton(
          onPressed: open,
          tooltip: label,
          icon: FaIcon(icon, size: 16),
        );
      }
      return TextButton.icon(
        onPressed: open,
        icon: FaIcon(icon, size: 16),
        label: Text(label),
      );
    });
  }
}

class _Tasks extends StatelessWidget {
  const _Tasks(this.controller);
  final FileController controller;
  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    title: Text('transfers'.tr),
    contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    content: SizedBox(
      width: 510,
      height: 420,
      child: Obx(() {
        final list = controller.tasks.toList();
        final error = controller.taskError.value;
        return Column(
          children: [
            if (error.isNotEmpty)
              Text(
                error,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text('emptyTransfers'.tr))
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _TaskTile(
                        key: ValueKey(list[i].id),
                        task: list[i],
                        onAction: () => controller.updateTask(list[i]),
                      ),
                    ),
            ),
          ],
        );
      }),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(MaterialLocalizations.of(context).closeButtonLabel),
      ),
    ],
  );
}

class _TaskTile extends StatefulWidget {
  const _TaskTile({super.key, required this.task, required this.onAction});
  final TransferTask task;
  final VoidCallback onAction;
  @override
  State<_TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<_TaskTile> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final upload = task.direction == 'upload';
    final canExpand = !upload || isDesktop();
    final accent = upload ? colors.primary : colors.secondary;
    final status = switch (task.state) {
      'failed' => colors.error,
      'cancelled' || 'cancelling' => colors.onSurfaceVariant,
      'completed' => colors.primary,
      _ => accent,
    };
    final progress = task.progress;
    final name = p.posix.basename(task.remote);
    final source = upload ? task.local : task.remote;
    final target = upload ? task.remote : task.local;
    final small = theme.textTheme.bodySmall!.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Material(
      color: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: expanded ? accent : colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            mouseCursor: SystemMouseCursors.basic,
            contentPadding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
            minLeadingWidth: 0,
            horizontalTitleGap: 8,
            onTap: canExpand
                ? () => setState(() => expanded = !expanded)
                : null,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    upload
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                    color: accent,
                    semanticLabel: task.direction.tr,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (canExpand)
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.expand_more_rounded,
                      size: 19,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                if (task.active) ...[
                  LinearProgressIndicator(
                    value: task.fraction,
                    color: status,
                    backgroundColor: status.withValues(alpha: .13),
                    minHeight: 5,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 6),
                ],
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      [
                        task.state.tr,
                        if (task.active && task.fraction != null)
                          '${progress.percentage}%',
                      ].join(' · '),
                      style: small.copyWith(
                        color: status,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(progress.transferredLabel, style: small),
                  ],
                ),
                if (!canExpand && task.error != null)
                  Text(task.error!, style: small.copyWith(color: colors.error)),
              ],
            ),
            trailing: IconButton(
              mouseCursor: SystemMouseCursors.basic,
              tooltip: (task.active ? 'cancel' : 'forgetTask').tr,
              onPressed: task.state == 'cancelling' ? null : widget.onAction,
              icon: Icon(
                task.active ? Icons.stop_circle_outlined : Icons.clear,
                size: 20,
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Divider(),
                        const SizedBox(height: 10),
                        Text(
                          '#${task.id} · ${task.direction.tr}',
                          style: small.copyWith(fontWeight: FontWeight.w600),
                        ),
                        for (final (icon, path) in [
                          (Icons.radio_button_unchecked_rounded, source),
                          (Icons.subdirectory_arrow_right_rounded, target),
                          if (progress.currentFile.isNotEmpty &&
                              progress.currentFile != source)
                            (Icons.description_outlined, progress.currentFile),
                          if (task.error != null)
                            (Icons.error_outline_rounded, task.error!),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  icon,
                                  size: 16,
                                  color: path == task.error
                                      ? colors.error
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SelectableText(
                                    path,
                                    style: small.copyWith(
                                      color: path == task.error
                                          ? colors.error
                                          : colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
