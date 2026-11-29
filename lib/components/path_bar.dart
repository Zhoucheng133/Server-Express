import 'package:flutter/material.dart';

class PathBar extends StatelessWidget {
  const PathBar({super.key, required this.parts, required this.onSelected});
  final List<String> parts;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: parts.length,
        separatorBuilder: (_, _) =>
            Icon(Icons.chevron_right_rounded, size: 16, color: colors.onSurfaceVariant),
        itemBuilder: (context, index) {
          final active = index == parts.length - 1;
          return Align(
            child: TextButton(
              onPressed: () => onSelected(index),
              style: TextButton.styleFrom(
                minimumSize: const Size(40, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                backgroundColor: active ? colors.primaryContainer : null,
                foregroundColor: active ? colors.onPrimaryContainer : colors.onSurfaceVariant,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (index == 0) ...[
                    const Icon(Icons.folder_open_rounded, size: 17),
                    const SizedBox(width: 6),
                  ],
                  Text(parts[index]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
