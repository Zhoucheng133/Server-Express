import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/getx/file_controller.dart';

class FileSortHeader extends StatelessWidget {
  const FileSortHeader({super.key, required this.compact, this.local = false});
  final bool compact, local;
  static const dateWidth = 170.0, sizeWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<FileController>();
    final order = local ? controller.localOrder : controller.remoteOrder;
    final files = local ? controller.localFiles : controller.files;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Obx(() {
      final (current, ascending) = order.current.value;
      final inset = compact ? 6.0 : 16.0;
      Widget button(FileColumn column) {
        final active = current == column;
        final color = active ? colors.primary : colors.onSurfaceVariant;
        final title = column.name.tr;
        return InkWell(
          splashColor: colors.primary.withValues(alpha: .16),
          hoverColor: colors.primary.withValues(alpha: .08),
          highlightColor: colors.primary.withValues(alpha: .18),
          focusColor: colors.primary.withValues(alpha: .12),
          mouseCursor: SystemMouseCursors.basic,
          onTap: () => order.toggle(column, files),
          child: Container(
            height: 46,
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: Row(
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : column == FileColumn.size
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  !active
                      ? Icons.unfold_more_rounded
                      : ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 16,
                  color: color,
                ),
              ],
            ),
          ),
        );
      }

      return Material(
        color: colors.primary.withValues(alpha: .055),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(child: button(FileColumn.name)),
            if (compact) ...[
              Expanded(child: button(FileColumn.modified)),
              Expanded(child: button(FileColumn.size)),
            ] else ...[
              SizedBox(width: dateWidth, child: button(FileColumn.modified)),
              SizedBox(
                width: sizeWidth + 2 * inset,
                child: button(FileColumn.size),
              ),
            ],
          ],
        ),
      );
    });
  }
}
