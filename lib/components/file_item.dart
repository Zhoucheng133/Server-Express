import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:server_express/components/file_type_icon.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/components/file_info.dart';
import 'package:server_express/components/transfer_progress.dart';
import 'package:server_express/getx/file_controller.dart';
import 'package:server_express/getx/ssh_controller.dart';
import 'package:path/path.dart' as p;

class FileItem extends StatefulWidget {

  final FileClass file;
  final int index;

  const FileItem({super.key, required this.file, required this.index});

  @override
  State<FileItem> createState() => _FileItemState();
}

String formatSize(int bytes) {
  if (bytes <= 0) return "0 B";
  const units = ["B", "KB", "MB", "GB", "TB"];
  int unitIndex = 0;
  double size = bytes.toDouble();

  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }

  String result = size.toStringAsFixed(2);
  result = result.replaceFirst(RegExp(r'\.?0+$'), '');

  return "$result ${units[unitIndex]}";
}

class _FileItemState extends State<FileItem> {

  final FileController fileController=Get.find();

  Future<void> showInfo(BuildContext context) async {
    await showDialog(
      context: context, 
      builder: (context)=>StatefulBuilder(
        builder: (context, setState)=>AlertDialog(
          title: Text(widget.file.isDir ? "dirInfo".tr : "fileInfo".tr),
          content: FileInfo(item: widget.file),
          actions: [
            ElevatedButton(
              onPressed: ()=>Navigator.pop(context),
              child: Text("ok".tr)
            )
          ],
        )
      )
    );
  }

  Future<void> showFuncMenu(BuildContext context, TapDownDetails details) async {
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final Offset position = overlay.localToGlobal(details.globalPosition);
    var val=await showMenu(
      context: context,
      // 菜单位置
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx + 50,
        position.dy + 50,
      ),
      items: [
        if(widget.file.isDir) PopupMenuItem(
          height: 35,
          value: "open",
          child: Row(
            children: [
              Icon(
                Icons.open_in_new_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('open'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "download",
          child: Row(
            children: [
              Icon(
                Icons.download_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('download'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "rename",
          child: Row(
            children: [
              Icon(
                Icons.edit_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('rename'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "delete",
          child: Row(
            children: [
              Icon(
                Icons.delete_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('delete'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "copy",
          child: Row(
            children: [
              Icon(
                Icons.copy_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('copy'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "move",
          child: Row(
            children: [
              Icon(
                Icons.drive_file_move_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('move'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "copyPath",
          child: Row(
            children: [
              Icon(
                Icons.copy_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('copyPath'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "copyDirPath",
          child: Row(
            children: [
              Icon(
                Icons.copy_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text('copyDirPath'.tr),
            ],
          ),
        ),
        PopupMenuItem(
          height: 35,
          value: "info",
          child: Row(
            children: [
              Icon(
                Icons.info_rounded,
                size: 20,
              ),
              const SizedBox(width: 5,),
              Text(widget.file.isDir ? 'dirInfo'.tr : 'fileInfo'.tr),
            ],
          ),
        ),
      ]
    );
    switch (val) {
      case "open":
        if(context.mounted) openHandler(context);
        break;
      case "download":
        if(context.mounted) downloadHandler(context);
        break;
      case "rename":
        if(context.mounted) fileController.renameFile(context, p.join(fileController.path.value, widget.file.name));
        break;
      case "delete":
        if(context.mounted) fileController.deleteFile(context, p.join(fileController.path.value, widget.file.name));
        break;
      case "copyPath":
        Clipboard.setData(ClipboardData(text: p.join(fileController.path.value, widget.file.name)));
        break;
      case "copyDirPath":
        Clipboard.setData(ClipboardData(text: fileController.path.value));
        break;
      case "copy":
        if(context.mounted) fileController.prepareCopySingle(context, widget.file);
        break;
      case "move":
        if(context.mounted) fileController.prepareMoveSingle(context, widget.file);
        break;
      case "info":
        if(context.mounted) showInfo(context);
        break;
    }
  }

  void downloadHandler(BuildContext context) async {
    String? selectedDirectory = await FilePicker.getDirectoryPath();
    if (selectedDirectory != null && context.mounted) {

      bool cancelled=false;
      final navigator = Navigator.of(context);

      showDialog(
        context: context, 
        barrierDismissible: false, 
        builder: (context)=>AlertDialog(
          title: Text("downloading".tr),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TransferProgressView(fallbackFileName: widget.file.name),
              ]
            ),
          ),
          actions: [
            TextButton(
              child: Text("cancel".tr),
              onPressed: (){
                cancelled=true;
                Get.find<SshController>().cancelTransfer();
                Navigator.pop(context);
              },
            ),
          ],
        )
      );
      final message=await fileController.downloadFile(context, p.join(fileController.path.value, widget.file.name), selectedDirectory);
      if(!cancelled){
        if(message.contains("OK")){
          navigator.pop();
        }else{
          navigator.pop();
          if(context.mounted){
            showGeneralOk(context, "cantDownload".tr, message);
          }
        }
      }
    }
  }

  Future<void> openHandler(BuildContext context) async {
    if(fileController.selectMode.value){
      fileController.files[widget.index].selcted=!fileController.files[widget.index].selcted;
      fileController.files.refresh();
    }else if(widget.file.isDir){
      fileController.path.value=p.join(fileController.path.value, widget.file.name);
      fileController.getFiles(context);
    }else{
      downloadHandler(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onSecondaryTapDown: (val) => showFuncMenu(context, val),
      child: ListTile(
        mouseCursor: SystemMouseCursors.basic,
        leading: Obx(
          () => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (fileController.selectMode.value)
                Checkbox(
                  mouseCursor: SystemMouseCursors.basic,
                  splashRadius: 0,
                  value: widget.file.selcted,
                  onChanged: (val) {
                    fileController.files[widget.index].selcted = val!;
                    fileController.files.refresh();
                  },
                ),
              FileTypeIcon(name: widget.file.name, isDirectory: widget.file.isDir),
            ],
          ),
        ),
        title: Text(widget.file.name, overflow: TextOverflow.ellipsis),
        trailing: Text(
          widget.file.size != null ? formatSize(widget.file.size!) : "",
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        onTap: () => openHandler(context),
      ),
    );
  }
}
