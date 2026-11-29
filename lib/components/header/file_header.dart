import 'package:flutter/material.dart';
import 'package:server_express/components/header/workspace_header.dart';
import 'package:get/get.dart';
import 'package:server_express/components/header/file_buttons.dart';
import 'package:server_express/getx/server_controller.dart';

class FileHeader extends StatefulWidget {
  const FileHeader({super.key});

  @override
  State<FileHeader> createState() => _FileHeaderState();
}

class _FileHeaderState extends State<FileHeader> {

  final ServerController serverController=Get.find();

  @override
  Widget build(BuildContext context) {
    return WorkspaceHeader(
      title: serverController.nowServer.value?.name ?? "",
      icon: Icons.folder_open_rounded,
      actions: const FileButtons(),
    );
  }
}
