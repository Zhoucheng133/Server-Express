import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/dialogs/about.dart';
import 'package:server_express/components/dialogs/add_server.dart';
import 'package:server_express/components/dialogs/settings.dart';
import 'package:server_express/components/header/header_button_item.dart';
// import 'package:server_express/components/dialogs/settings.dart';
import 'package:server_express/getx/ssh_controller.dart';

class ServerButtons extends StatefulWidget {
  const ServerButtons({super.key});

  @override
  State<ServerButtons> createState() => _ServerButtonsState();
}

class _ServerButtonsState extends State<ServerButtons> {

  final SshController sshController=Get.find();

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      mainAxisSize: MainAxisSize.min,
      children: [
        HeaderButtonItem(
          primary: true,
          func: () => showAddServer(context),
          icon: Icons.add_rounded,
          text: "addServer".tr,
        ),
        HeaderButtonItem(
          func: () => showSettings(context),
          icon: Icons.settings_rounded,
          text: "settings".tr,
        ),
        HeaderButtonItem(
          icon: Icons.info_rounded,
          text: "about".tr,
          func: () => showAbout(context),
        ),
      ],
    );
  }
}
