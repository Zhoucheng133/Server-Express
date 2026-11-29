import 'package:flutter/material.dart';
import 'package:server_express/components/header/workspace_header.dart';
import 'package:server_express/components/header/server_buttons.dart';

class ServerHeader extends StatefulWidget {

  final String title;

  const ServerHeader({super.key, required this.title});

  @override
  State<ServerHeader> createState() => _ServerHeaderState();
}

class _ServerHeaderState extends State<ServerHeader> {
  @override
  Widget build(BuildContext context) {
    return WorkspaceHeader(
      title: widget.title,
      icon: Icons.dns_rounded,
      actions: const ServerButtons(),
    );
  }
}
