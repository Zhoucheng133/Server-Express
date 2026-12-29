import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/components/transfer_progress.dart';
import 'package:server_express/getx/general_controller.dart';
import 'package:server_express/getx/ssh_controller.dart';
import 'package:path/path.dart' as p;

class FileClass {
  String name;
  bool isDir;
  int? size;
  final DateTime? modified;
  String get modifiedLabel {
    final date = modified?.toLocal();
    if (date == null) return '—';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
  }

  bool selcted;
  FileClass({
    required this.name,
    required this.isDir,
    required this.size,
    this.modified,
    this.selcted = false,
  });

  factory FileClass.fromJson(Map<String, dynamic> json) {
    return FileClass(
      name: json['name'],
      isDir: json['type'] == 'dir',
      size: json['size'],
      modified: json['modified_ms'] is int
          ? DateTime.fromMillisecondsSinceEpoch(json['modified_ms'])
          : null,
    );
  }

  Map toJson() => {
    'name': name,
    'isDir': isDir,
    'size': size,
    'modified_ms': modified?.millisecondsSinceEpoch,
    'selcted': selcted,
  };
}

enum ClipBoardAction { none, copy, move }

enum FileColumn { name, modified, size }

class FileOrder {
  final current = (FileColumn.name, true).obs;

  void toggle(FileColumn column, RxList<FileClass> files) {
    final (previous, ascending) = current.value;
    current.value = (column, previous != column || !ascending);
    files.value = sorted(files.toList());
  }

  List<FileClass> sorted(List<FileClass> files) {
    final (column, ascending) = current.value;
    final keys = <String, String>{};
    String key(String name) => keys.putIfAbsent(
      name,
      () => PinyinHelper.getPinyinE(name, separator: '').toLowerCase(),
    );
    int? number(FileClass file) => switch (column) {
      FileColumn.modified => file.modified?.millisecondsSinceEpoch,
      FileColumn.size => file.size,
      FileColumn.name => null,
    };
    files.sort((a, b) {
      if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
      final x = number(a), y = number(b);
      if (x == null && y != null) return 1;
      if (y == null && x != null) return -1;
      var result = x?.compareTo(y!) ?? 0;
      if (result == 0) result = key(a.name).compareTo(key(b.name));
      if (result == 0) result = a.name.compareTo(b.name);
      return ascending ? result : -result;
    });
    return files;
  }
}

class FileController extends GetxController {
  final remoteOrder = FileOrder();
  final localOrder = FileOrder();
  RxString path = "/".obs;
  RxList<FileClass> files = <FileClass>[].obs;
  RxBool selectMode = false.obs;

  Rx<ClipBoardAction> clipboardAction = Rx(ClipBoardAction.none);
  String? clipboardSourcePath;
  List<FileClass> clipboardFiles = [];

  // 移动端
  RxString downloadDir = "".obs;
  RxList<FileClass> localFiles = <FileClass>[].obs;

  Future<void> getFiles(BuildContext context) => _loadFiles(context);
  int _revision = 0;
  Future<void> _loadFiles(BuildContext? context) async {
    final revision = ++_revision;
    final SshController sshController = Get.find();
    final requestedPath = path.value;
    final String msg = await sshController.sftpList(requestedPath);
    if (revision != _revision || requestedPath != path.value) return;
    final selected = {
      for (final file in files)
        if (context == null && file.selcted) file.name,
    };
    try {
      final List<dynamic> list = jsonDecode(msg);
      files.value = remoteOrder.sorted([
        for (final item in list)
          FileClass.fromJson(item)..selcted = selected.contains(item['name']),
      ]);
    } catch (_) {
      if (context == null) return;
      path.value = "/";
      if (context.mounted) {
        if (msg.startsWith("ERR:") || !msg.startsWith("[")) {
          showGeneralOk(context, "error".tr, msg);
        } else {
          showGeneralOk(context, "noPath".tr, msg);
        }
        if (requestedPath != "/") await getFiles(context);
      }
    }
  }

  Future<void> getLocalFiles(String path) async {
    final sameFolder = _localPath == path;
    _localPath = path;
    final directory = Directory(path);
    if (!await directory.exists()) return;
    List<FileClass> list = [];
    await for (final entity in directory.list()) {
      if (entity is! File && entity is! Directory) continue;
      final stat = await entity.stat();
      if (stat.type == FileSystemEntityType.notFound) continue;
      list.add(
        FileClass(
          name: p.basename(entity.path),
          isDir: entity is Directory,
          size: entity is File ? stat.size : null,
          modified: stat.modified,
        ),
      );
    }
    if (_localPath != path) return;
    if (sameFolder) {
      final selected = {
        for (final file in localFiles)
          if (file.selcted) file.name,
      };
      for (final file in list) {
        file.selcted = selected.contains(file.name);
      }
    }
    localFiles.value = localOrder.sorted(list);
  }

  Future<void> deleteFile(BuildContext context, String path) {
    return _confirmRemoteDelete(context, [path], selection: false);
  }

  Future<void> renameFile(BuildContext context, String path) async {
    final controller = TextEditingController(text: p.basename(path));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("rename".tr),
        content: StatefulBuilder(
          builder: (context, setState) => TextField(
            decoration: InputDecoration(labelText: "newName".tr),
            controller: controller,
            onSubmitted: (val) async {
              if (controller.text.isEmpty) {
                showGeneralOk(context, "renameFail".tr, "renameEmpty".tr);
                return;
              }
              String message = await Get.find<SshController>().sftpRename(
                path,
                controller.text,
              );
              if (context.mounted && !message.contains("OK")) {
                showGeneralOk(context, "renameFail".tr, message);
              } else if (context.mounted) {
                Navigator.pop(context);
                getFiles(context);
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("cancel".tr),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isEmpty) {
                showGeneralOk(context, "renameFail".tr, "renameEmpty".tr);
                return;
              }
              String message = await Get.find<SshController>().sftpRename(
                path,
                controller.text,
              );
              if (!message.contains("OK")) {
                showGeneralOk(Get.context!, "renameFail".tr, message);
              } else {
                Navigator.pop(Get.context!);
                getFiles(Get.context!);
              }
            },
            child: Text('rename'.tr),
          ),
        ],
      ),
    );
  }

  Future<void> deleteSelected(BuildContext context) async {
    final paths = [
      for (final file in files)
        if (file.selcted) p.join(path.value, file.name),
    ];
    if (paths.isEmpty) {
      await showGeneralOk(context, 'noSelect'.tr, 'noSelectContent'.tr);
      return;
    }
    await _confirmRemoteDelete(context, paths, selection: true);
  }

  Future<void> _confirmRemoteDelete(
    BuildContext context,
    List<String> paths, {
    required bool selection,
  }) async {
    // A mobile action sheet or file row can disappear while the dialog is open.
    final navigator = Navigator.of(context, rootNavigator: true);
    final pageContext = navigator.overlay!.context;
    final confirmed = await showGeneralConfirm(
      context,
      selection ? 'deleteSelected'.tr : 'deleteFileTitle'.tr,
      selection
          ? 'deleteSelectedContent'.tr
          : "${'delete'.tr}: ${p.basename(paths.single)}\n${'deleteFileContent'.tr}",
      okText: 'delete'.tr,
    );
    if (!confirmed || !pageContext.mounted) return;

    final progress = DialogRoute<void>(
      context: pageContext,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text('deleting'.tr),
          content: const LinearProgressIndicator(),
        ),
      ),
    );
    navigator.push(progress);
    final failures = <String>[];
    String? refreshError;
    try {
      final ssh = Get.find<SshController>();
      for (final target in paths) {
        try {
          final message = await ssh.sftpDelete(target);
          if (message != 'OK') failures.add('${p.basename(target)} — $message');
        } catch (error) {
          failures.add('${p.basename(target)} — $error');
        }
      }
      if (pageContext.mounted && (selection || failures.isEmpty)) {
        try {
          await getFiles(pageContext);
        } catch (error) {
          refreshError = error.toString();
        }
      }
    } finally {
      if (selection) selectMode.value = false;
      if (progress.isActive) navigator.removeRoute(progress);
    }
    if (failures.isNotEmpty && pageContext.mounted) {
      await showGeneralOk(pageContext, 'cantDelete'.tr, failures.join('\n'));
    }
    if (refreshError != null && pageContext.mounted) {
      await showGeneralOk(pageContext, 'error'.tr, refreshError);
    }
  }

  void toggleSelectMode() {
    selectMode.value = !selectMode.value;
    for (var file in files) {
      file.selcted = false;
    }
    for (var file in localFiles) {
      file.selcted = false;
    }
    files.refresh();
  }

  final tasks = <TransferTask>[].obs;
  final taskError = ''.obs;
  Timer? _timer;
  final _pending = <String>{};
  String? _localPath;
  SshController get _ssh => Get.find<SshController>();

  void refreshTasks() {
    _timer?.cancel();
    if (isClosed) return;
    try {
      final list = _ssh.listTasks();
      tasks.value = list.reversed.toList();
      taskError.value = '';
      final finished = list
          .where((t) => !t.active && _pending.remove(t.id))
          .toList();
      if (finished.any(
        (t) =>
            t.direction == 'upload' && p.posix.dirname(t.remote) == path.value,
      )) {
        _loadFiles(null);
      }
      final dir = _localPath;
      if (dir != null &&
          finished.any(
            (t) => t.direction == 'download' && p.dirname(t.local) == dir,
          )) {
        getLocalFiles(dir).catchError((Object error) {
          debugPrint('Refreshing downloads failed: $error');
        });
      }
      if (!list.any((t) => t.active)) return;
    } catch (e) {
      taskError.value = e.toString();
      if (_pending.isEmpty) return;
    }
    _timer = Timer(
      Duration(milliseconds: taskError.isEmpty ? 350 : 2000),
      refreshTasks,
    );
  }

  void updateTask(TransferTask task) {
    try {
      if (task.active) {
        _ssh.cancelTask(task.id);
      } else {
        _ssh.forgetTask(task.id);
      }
      refreshTasks();
    } catch (e) {
      taskError.value = e.toString();
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  Future<void> uploadPaths(BuildContext context, List<String> paths) =>
      _submit(context, [
        for (final local in paths)
          {
            'direction': 'upload',
            'local': local,
            'remote': p.posix.join(
              p.posix.normalize(path.value),
              p.basename(local),
            ),
          },
      ]);

  void downloadSelected(BuildContext context) => downloadNames(context, [
    for (final file in files)
      if (file.selcted) file.name,
  ]);

  Future<void> downloadNames(BuildContext context, List<String> names) async {
    if (names.isEmpty) {
      showGeneralOk(context, "noSelect".tr, "noSelectContent".tr);
      return;
    }
    final source = p.posix.normalize(path.value);
    final dir = isDesktop()
        ? await FilePicker.getDirectoryPath()
        : downloadDir.value;
    if (dir == null || !context.mounted) return;
    if (dir.isEmpty ||
        names.any(
          (name) =>
              name != p.basename(name) ||
              name == '.' ||
              name == '..' ||
              p.isAbsolute(name),
        )) {
      showGeneralOk(context, 'cantDownload'.tr, 'noPath'.tr);
      return;
    }
    await _submit(context, [
      for (final name in names)
        {
          'direction': 'download',
          'local': p.join(dir, name),
          'remote': p.posix.join(source, name),
        },
    ]);
  }

  Future<void> _submit(
    BuildContext context,
    List<Map<String, String>> requests,
  ) async {
    if (requests.isEmpty) return;
    try {
      if (_ssh.parallelTransfers) {
        _pending.addAll(_ssh.startTasks(requests));
        refreshTasks();
      } else {
        await _legacyBatch(context, requests);
      }
      if (selectMode.value) toggleSelectMode();
    } catch (e) {
      if (context.mounted) showGeneralOk(context, 'error'.tr, e.toString());
    }
  }

  Future<void> _legacyBatch(
    BuildContext context,
    List<Map<String, String>> requests,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final dialog = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(
            (requests.first['direction'] == 'upload'
                    ? 'uploading'
                    : 'downloading')
                .tr,
          ),
          content: const LinearProgressIndicator(),
        ),
      ),
    );
    navigator.push(dialog);
    try {
      for (final item in requests) {
        final local = item['local']!, remote = item['remote']!;
        final upload = item['direction'] == 'upload';
        if (upload
            ? files.any((f) => f.name == p.posix.basename(remote))
            : FileSystemEntity.typeSync(local) !=
                  FileSystemEntityType.notFound) {
          throw StateError('alreadyExists'.tr);
        }
        final result = upload
            ? await _ssh.sftpUpload(remote, local)
            : await _ssh.sftpDownload(remote, p.dirname(local));
        if (result != 'OK') throw StateError(result);
        if (upload) await _loadFiles(null);
      }
    } finally {
      if (dialog.isActive) navigator.removeRoute(dialog);
    }
  }

  void prepareCopy(BuildContext context, List<FileClass> selectedFiles) {
    if (selectedFiles.isEmpty) return;
    clipboardAction.value = ClipBoardAction.copy;
    clipboardSourcePath = path.value;
    clipboardFiles = selectedFiles;
    selectMode.value = false;
  }

  void prepareMove(BuildContext context, List<FileClass> selectedFiles) {
    if (selectedFiles.isEmpty) return;
    clipboardAction.value = ClipBoardAction.move;
    clipboardSourcePath = path.value;
    clipboardFiles = selectedFiles;
    selectMode.value = false;
  }

  void prepareCopySingle(BuildContext context, FileClass file) {
    clipboardAction.value = ClipBoardAction.copy;
    clipboardSourcePath = path.value;
    clipboardFiles = [file];
  }

  void prepareMoveSingle(BuildContext context, FileClass file) {
    clipboardAction.value = ClipBoardAction.move;
    clipboardSourcePath = path.value;
    clipboardFiles = [file];
  }

  void cancelCopyMove() {
    clipboardAction.value = ClipBoardAction.none;
    clipboardFiles = [];
  }

  Future<void> pasteFiles(BuildContext context) async {
    if (clipboardAction.value == ClipBoardAction.none ||
        clipboardFiles.isEmpty ||
        clipboardSourcePath == null) {
      return;
    }
    final sshController = Get.find<SshController>();
    final filesJson = jsonEncode(
      clipboardFiles.map((item) => item.name).toList(),
    );
    final isCopy = clipboardAction.value == ClipBoardAction.copy;

    bool cancelled = false;
    RxString progressFileName = RxString(clipboardFiles.first.name);

    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(isCopy ? "copy".tr : "move".tr),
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
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text("cancel".tr),
              onPressed: () {
                cancelled = true;
                sshController.cancelTransfer();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      );
    }

    String msg = "";
    if (isCopy) {
      msg = await sshController.sftpCopy(
        clipboardSourcePath!,
        path.value,
        filesJson,
      );
    } else {
      msg = await sshController.sftpMove(
        clipboardSourcePath!,
        path.value,
        filesJson,
      );
    }

    if (context.mounted && !cancelled) {
      Navigator.pop(context);
    }

    if (msg.contains("OK") || cancelled) {
      clipboardAction.value = ClipBoardAction.none;
      clipboardFiles = [];
      clipboardSourcePath = null;
      if (context.mounted) {
        getFiles(context);
      }
    } else {
      if (context.mounted) {
        showGeneralOk(context, isCopy ? "copyFail".tr : "moveFail".tr, msg);
      }
    }
  }
}
