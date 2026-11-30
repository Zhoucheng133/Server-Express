import 'package:flutter/material.dart';

class HeaderButtonItem extends StatelessWidget {
  final VoidCallback? func;
  final IconData icon;
  final String text;
  final bool primary;
  final bool iconOnly;
  final Color? backgroundColor;

  const HeaderButtonItem({
    super.key,
    this.func,
    required this.icon,
    required this.text,
    this.primary = false,
    this.iconOnly = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final style = headerButtonStyle(
      primary: primary,
      iconOnly: iconOnly,
      backgroundColor: backgroundColor,
    );
    final glyph = Icon(icon, size: 17);
    if (iconOnly) {
      return Tooltip(
        message: text,
        child: FilledButton(onPressed: func, style: style, child: glyph),
      );
    }
    return FilledButton.icon(onPressed: func, style: style, icon: glyph, label: Text(text));
  }
}

ButtonStyle headerButtonStyle({
  bool primary = false,
  bool iconOnly = false,
  Color? backgroundColor,
}) {
  return FilledButton.styleFrom(
    backgroundColor:
        backgroundColor ?? (primary ? const Color(0xFFAAEBD5) : const Color(0xFF355D5B)),
    disabledBackgroundColor: const Color(0x14FFFFFF),
    disabledForegroundColor: Colors.white38,
    foregroundColor: primary ? const Color(0xFF123F35) : Colors.white,
    padding: iconOnly ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 12),
    minimumSize: const Size(40, 36),
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  ).copyWith(
    elevation: const WidgetStatePropertyAll(0),
    overlayColor: WidgetStateProperty.resolveWith((states) {
      final ink = primary ? const Color(0xFF123F35) : Colors.white;
      if (states.contains(WidgetState.pressed)) return ink.withValues(alpha: .22);
      if (states.contains(WidgetState.focused)) return ink.withValues(alpha: .18);
      if (states.contains(WidgetState.hovered)) return ink.withValues(alpha: .14);
      return Colors.transparent;
    }),
  );
}
