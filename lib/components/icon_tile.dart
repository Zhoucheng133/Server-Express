import 'package:flutter/material.dart';

/// The same glyph and tint are used on every surface, in both appearances.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const IconTile(this.icon, this.color, {super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final ink = dark ? Color.lerp(color, Colors.white, .50)! : color;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.alphaBlend(ink.withValues(alpha: dark ? .15 : .10), colors.surface),
        borderRadius: BorderRadius.circular(size * .28),
      ),
      child: Icon(icon, color: ink, size: size * .56),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.color, required this.label});
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTile(icon, color, size: 76),
          const SizedBox(height: 16),
          Text(label, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
