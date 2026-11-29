import 'package:flutter/material.dart';

class SettingItem extends StatefulWidget {

  final String label;
  final Widget child;
  final bool enabled;

  const SettingItem({super.key, required this.label, required this.child, this.enabled=true});

  @override
  State<SettingItem> createState() => _SettingItemState();
}

class _SettingItemState extends State<SettingItem> {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(
                color: widget.enabled ? null : Theme.of(context).disabledColor,
              ),
            )
          ),
          widget.child
        ],
      ),
    );
  }
}