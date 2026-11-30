import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/components/header/header_button_item.dart';
import 'package:server_express/components/transfer_progress.dart';
import 'package:server_express/getx/file_controller.dart';
import 'package:server_express/getx/server_controller.dart';
import 'package:server_express/getx/ssh_controller.dart';
import 'package:path/path.dart' as p;

class FileButtons extends StatefulWidget {
  const FileButtons({super.key});

  @override
  State<FileButtons> createState() => _FileButtonsState();
}

class _FileButtonsState extends State<FileButtons> {

  final SshController sshController=Get.find();
  final ServerController serverController=Get.find();
  final FileController fileController=Get.find();

  // 上传相关
  RxString progressFileName=RxString("");

  void disconnectServer(BuildContext context) async {
    bool ok=await showGeneralConfirm(context, "disconnect".tr, "disconnectContent".tr);
    if(ok){
      await sshController.disconnect();
      fileController.clipboardAction.value = ClipBoardAction.none;
      fileController.clipboardFiles = [];
      serverController.nowServer.value=null;
      fileController.path.value="/";
    }
  }

  void refreshFiles(BuildContext context) async {
    await fileController.getFiles(context);
  }

  bool matchName(List<String> names){
    List listNames = fileController.files.map((file) => file.name).toList();
    return names.any((name) => listNames.contains(name));
  }

  Future<void> uploadFile(BuildContext context) async {
    List<PlatformFile> files = await FilePicker.pickFiles();
    if (files.isNotEmpty) {
      List paths = files.map((item)=>item.path!).toList();

      List<String> fileNames=files.map((item)=>item.name).toList();
      
      if(matchName(fileNames) && context.mounted){
        showGeneralOk(context, "uploadFail".tr, "fileNameRepeat".tr);
        return;
      }
      
      bool cancelled=false;
      if(context.mounted){
        showDialog(
          context: context, 
          barrierDismissible: false, 
          builder: (context)=>AlertDialog(
            title: Text("uploading".tr),
            content: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(
                    () => TransferProgressView(
                      fallbackFileName: progressFileName.value,
                    ),
                  ),
                ]
              ),
            ),
            actions: [
              TextButton(
                child: Text("cancel".tr),
                onPressed: (){
                  cancelled=true;
                  sshController.cancelTransfer();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      }

      for(String path in paths){
        if(cancelled) break;
        progressFileName.value=p.basename(path);
        String msg=await sshController.sftpUpload(p.join(fileController.path.value, p.basename(path)), path);
        if(msg.contains("OK") || cancelled){
          if(context.mounted) await fileController.getFiles(context);
        }else{
          if(context.mounted) Navigator.pop(context);
          if(context.mounted) showGeneralOk(context, "uploadFail".tr, msg);
          return;
        }
      }

      if(context.mounted && !cancelled) Navigator.pop(context);
      progressFileName.value = "";
    }
  }

  void uploadDir(BuildContext context) async {
    String? selectedDirectory = await FilePicker.getDirectoryPath();
    if (selectedDirectory != null) {
      
      if(matchName([p.basename(selectedDirectory)]) && context.mounted){
        showGeneralOk(context, "uploadFail".tr, "fileNameRepeat".tr);
        return;
      }

      bool cancelled=false;
      if(context.mounted){
        showDialog(
          context: context, 
          barrierDismissible: false, 
          builder: (context)=>AlertDialog(
            title: Text("uploading".tr),
            content: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(
                    () => TransferProgressView(
                      fallbackFileName: progressFileName.value,
                    ),
                  ),
                ]
              ),
            ),
            actions: [
              TextButton(
                child: Text("cancel".tr),
                onPressed: (){
                  cancelled=true;
                  sshController.cancelTransfer();
                  Navigator.pop(context);
                },
              ),
            ],
          )
        );
      }
      progressFileName.value=p.basename(selectedDirectory);
      String msg=await sshController.sftpUpload(p.join(fileController.path.value, p.basename(selectedDirectory)), selectedDirectory);
      if(context.mounted){
        if(msg.contains("OK") || cancelled){
          await fileController.getFiles(context);
        }else{
          showGeneralOk(context, "uploadFail".tr, msg);
        }
        if(context.mounted && !cancelled) Navigator.pop(context);
      }
      progressFileName.value = "";
    }
  }

  Future<void> upload(BuildContext context) async {
    final rootContext = context;
    showDialog(
      context: context, 
      builder: (context)=>AlertDialog(
        clipBehavior: Clip.antiAlias,
        contentPadding: EdgeInsets.all(0),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              mouseCursor: SystemMouseCursors.basic,
              leading: const Icon(Icons.upload_file_rounded),
              title: Text('uploadFile'.tr),
              onTap: (){
                Navigator.pop(context);
                uploadFile(rootContext);
              }
            ),
            ListTile(
              mouseCursor: SystemMouseCursors.basic,
              leading: const Icon(Icons.folder_rounded),
              title: Text('uploadDir'.tr),
              onTap: (){
                Navigator.pop(context);
                uploadDir(rootContext);
              },
            )
          ],
        ),
      )
    );
  }

  void addFolder(BuildContext context){
    TextEditingController controller=TextEditingController();
    FocusNode focusNode=FocusNode();
    showDialog(
      context: context, 
      builder: (context)=>AlertDialog(
        title: Text("addFolder".tr),
        content: StatefulBuilder(
          builder: (context, setState)=>TextField(
            decoration: InputDecoration(
              labelText: "name".tr,
            ),
            controller: controller,
            focusNode: focusNode,
            onSubmitted: (String val) async {
              if(controller.text.isEmpty){
                showGeneralOk(context, "addFolderFail".tr, "nameNotEmpty".tr);
                return;
              }else if(fileController.files.any((file) => file.name==controller.text)){
                showGeneralOk(context, "addFolderFail".tr, "fileNameRepeat".tr);
                return;
              }else{
                String msg = await sshController.sftpMkdir(fileController.path.value, controller.text);
                if(context.mounted){
                  if(!msg.contains("OK")){
                    showGeneralOk(context, "error".tr, msg);
                  }else{
                    fileController.getFiles(context);
                    Navigator.pop(context);
                  }
                }
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: ()=>Navigator.pop(context), 
            child: Text('cancel'.tr)
          ),
          ElevatedButton(
            onPressed: () async {
              if(controller.text.isEmpty){
                showGeneralOk(context, "addFolderFail".tr, "nameNotEmpty".tr);
                return;
              }else if(fileController.files.any((file) => file.name==controller.text)){
                showGeneralOk(context, "addFolderFail".tr, "fileNameRepeat".tr);
                return;
              }else{
                String msg = await sshController.sftpMkdir(fileController.path.value, controller.text);
                if(context.mounted){
                  if(!msg.contains("OK")){
                    showGeneralOk(context, "error".tr, msg);
                  }else{
                    fileController.getFiles(context);
                    Navigator.pop(context);
                  }
                }
              }
            }, 
            child: Text('ok'.tr)
          )
        ]
      )
    );
    focusNode.requestFocus();
  }

  void selectAll(BuildContext context) async {
    int selectCount=0;
    for(var file in fileController.files){
      if(file.selcted){
        selectCount++;
      }
    }
    if(selectCount==fileController.files.length){
      for(var file in fileController.files){
        file.selcted=false;
      }
    }else{
      for(var file in fileController.files){
        file.selcted=true;
      }
    }
    fileController.files.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selecting = fileController.selectMode.value;
      final hasSelection = selecting && fileController.files.any((file) => file.selcted);
      return Row(
        spacing: 6,
        mainAxisSize: MainAxisSize.min,
        children: selecting
            ? [
                HeaderButtonItem(
                  func: () => selectAll(context),
                  icon: Icons.check_box_rounded,
                  text: "selectAll".tr,
                ),
                HeaderButtonItem(
                  iconOnly: true,
                  func: hasSelection ? () => fileController.deleteSelected(context) : null,
                  icon: Icons.delete_rounded,
                  text: "delete".tr,
                ),
                HeaderButtonItem(
                  iconOnly: true,
                  func: hasSelection ? () => fileController.downloadSelected(context) : null,
                  icon: Icons.download_rounded,
                  text: "download".tr,
                ),
                PopupMenuButton<ClipBoardAction>(
                  enabled: hasSelection,
                  tooltip: "${'copy'.tr} / ${'move'.tr}",
                  icon: const Icon(Icons.file_copy_outlined, size: 17),
                  position: PopupMenuPosition.under,
                  offset: const Offset(0, 4),
                  style: headerButtonStyle(iconOnly: true).copyWith(
                    shape: Theme.of(context).filledButtonTheme.style?.shape,
                  ),
                  popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
                      ? AnimationStyle.noAnimation
                      : const AnimationStyle(duration: Duration(milliseconds: 180)),
                  itemBuilder: (_) => [
                    for (final action in [ClipBoardAction.copy, ClipBoardAction.move])
                      PopupMenuItem(
                        value: action,
                        height: 40,
                        child: Row(
                          children: [
                            Icon(action == ClipBoardAction.copy
                                ? Icons.copy_rounded : Icons.drive_file_move_rounded, size: 18),
                            const SizedBox(width: 10),
                            Text(action.name.tr),
                          ],
                        ),
                      ),
                  ],
                  onSelected: (action) {
                    final selected = fileController.files.where((file) => file.selcted).toList();
                    if (action == ClipBoardAction.copy) {
                      fileController.prepareCopy(context, selected);
                    } else {
                      fileController.prepareMove(context, selected);
                    }
                  },
                ),
                HeaderButtonItem(
                  func: () => fileController.toggleSelectMode(),
                  icon: Icons.cancel_rounded,
                  text: "unselect".tr,
                ),
              ]
            : [
                if (fileController.clipboardAction.value == ClipBoardAction.none)
                  HeaderButtonItem(
                    primary: true,
                    func: () => upload(context),
                    icon: Icons.upload_file_rounded,
                    text: "upload".tr,
                  ),
                HeaderButtonItem(
                  func: () => addFolder(context),
                  icon: Icons.create_new_folder_rounded,
                  text: "addFolder".tr,
                ),
                if (fileController.clipboardAction.value != ClipBoardAction.none &&
                    fileController.clipboardFiles.isNotEmpty)
                  HeaderButtonItem(
                    func: () => fileController.pasteFiles(context),
                    icon: Icons.paste_rounded,
                    text: fileController.clipboardAction.value == ClipBoardAction.copy
                        ? "paste".tr
                        : "move".tr,
                  ),
                if (fileController.clipboardAction.value == ClipBoardAction.none)
                  HeaderButtonItem(
                    func: () => fileController.toggleSelectMode(),
                    icon: Icons.check_box_rounded,
                    text: "select".tr,
                  ),
                if (fileController.clipboardAction.value != ClipBoardAction.none)
                  HeaderButtonItem(
                    func: () => fileController.cancelCopyMove(),
                    icon: Icons.cancel_rounded,
                    text: "cancel".tr,
                  ),
                HeaderButtonItem(
                  iconOnly: true,
                  func: () => refreshFiles(context),
                  icon: Icons.refresh_rounded,
                  text: "refresh".tr,
                ),
                if (fileController.clipboardAction.value == ClipBoardAction.none)
                  HeaderButtonItem(
                    iconOnly: true,
                    backgroundColor: const Color(0xFFB8323C),
                    func: () => disconnectServer(context),
                    icon: Icons.link_off_rounded,
                    text: "disconnect".tr,
                  ),
              ],
      );
    });
  }
}
