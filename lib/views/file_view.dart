import 'package:server_express/components/file_sort_header.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/path_bar.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/components/file_item.dart';
import 'package:server_express/components/header/file_header.dart';
import 'package:server_express/getx/file_controller.dart';
import 'package:server_express/getx/server_controller.dart';
import 'package:path/path.dart' as p;

class FileView extends StatefulWidget {
  const FileView({super.key});

  @override
  State<FileView> createState() => _FileViewState();
}

class _FileViewState extends State<FileView> {
  final FileController fileController = Get.find();
  final ServerController serverController = Get.find();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fileController.getFiles(context);
    });
  }

  Future<void> dragUpload(BuildContext context, List<DropItem> files) async {
    bool upload = await showGeneralConfirm(
      context,
      "upload".tr,
      "upload_content".tr,
    );
    if (upload && context.mounted) {
      await fileController.uploadPaths(
        context,
        files.map((f) => f.path).toList(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragDone: (detail) {
        dragUpload(context, detail.files);
      },
      child: Obx(
        () => Column(
          children: [
            FileHeader(),
            PathBar(
              parts: ["Root", ...p.split(fileController.path.value).skip(1)],
              onSelected: (index) {
                if (index == 0) {
                  fileController.path.value = "/";
                  fileController.getFiles(context);
                } else {
                  fileController.path.value = p
                      .split(fileController.path.value)
                      .sublist(0, index + 1)
                      .join("/");
                }
                fileController.selectMode.value = false;
                fileController.getFiles(context);
              },
            ),
            Expanded(
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 540;
                    return Column(
                      children: [
                        FileSortHeader(compact: compact),
                        Expanded(
                          child: Obx(
                            () => ListView.separated(
                              separatorBuilder: (_, _) =>
                                  const Divider(indent: 68),
                              itemCount: fileController.files.length,
                              itemBuilder: (BuildContext context, int index) {
                                return FileItem(
                                  file: fileController.files[index],
                                  index: index,
                                  compact: compact,
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
