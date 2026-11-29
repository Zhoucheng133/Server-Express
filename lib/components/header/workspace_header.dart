import 'package:flutter/material.dart';

class WorkspaceHeader extends StatelessWidget {
  const WorkspaceHeader({
    super.key,
    required this.title,
    required this.actions,
    required this.icon,
  });
  final String title;
  final Widget actions;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: dark
              ? const [Color(0xFF163D40), Color(0xFF203338)]
              : const [Color(0xFF123D40), Color(0xFF205750)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Icon(icon, color: const Color(0xFF99EBD0), size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge!.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              // Reserve space for the title even when localized actions are wide.
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .8),
              child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: actions),
            ),
          ],
        ),
      ),
    );
  }
}
