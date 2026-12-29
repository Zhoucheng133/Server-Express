import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

typedef _Str = Pointer<Utf8>;
typedef _Zero = _Str Function();
typedef _One = _Str Function(_Str);
typedef _Two = _Str Function(_Str, _Str);
typedef _Three = _Str Function(_Str, _Str, _Str);
typedef _Four = _Str Function(_Str, _Str, _Str, _Str);

final _core = dylibPath();
final _free = _core.lookupFunction<Void Function(_Str), void Function(_Str)>(
  'FreeString',
);

String _invoke((String, List<String>) call) => using((arena) {
  final (name, args) = call;
  final values = args.map((arg) => arg.toNativeUtf8(allocator: arena)).toList();
  final result = switch (values) {
    [] => _core.lookupFunction<_Zero, _Zero>(name)(),
    [var a] => _core.lookupFunction<_One, _One>(name)(a),
    [var a, var b] => _core.lookupFunction<_Two, _Two>(name)(a, b),
    [var a, var b, var c] => _core.lookupFunction<_Three, _Three>(name)(
      a,
      b,
      c,
    ),
    [var a, var b, var c, var d] => _core.lookupFunction<_Four, _Four>(name)(
      a,
      b,
      c,
      d,
    ),
    _ => throw ArgumentError(name),
  };
  try {
    return result.toDartString();
  } finally {
    _free(result);
  }
});

DynamicLibrary dylibPath() {
  if (Platform.isWindows) {
    return DynamicLibrary.open("core.dll");
  } else if (Platform.isMacOS) {
    return DynamicLibrary.open("core.dylib");
  } else if (Platform.isIOS) {
    return DynamicLibrary.process();
  } else {
    return DynamicLibrary.open("core.so");
  }
}

class TransferProgress {
  final bool active;
  final int totalBytes;
  final int transferredBytes;
  final String currentFile;
  final int currentFileBytes;
  final int currentFileTotalBytes;

  const TransferProgress({
    required this.active,
    required this.totalBytes,
    required this.transferredBytes,
    required this.currentFile,
    required this.currentFileBytes,
    required this.currentFileTotalBytes,
  });

  factory TransferProgress.empty() => const TransferProgress(
    active: false,
    totalBytes: 0,
    transferredBytes: 0,
    currentFile: '',
    currentFileBytes: 0,
    currentFileTotalBytes: 0,
  );

  factory TransferProgress.fromJson(Map<String, dynamic> json) =>
      TransferProgress(
        active: json['active'] == true,
        totalBytes: (json['total_bytes'] as num? ?? 0).toInt(),
        transferredBytes: (json['transferred_bytes'] as num? ?? 0).toInt(),
        currentFile: json['current_file'] as String? ?? '',
        currentFileBytes: (json['current_file_bytes'] as num? ?? 0).toInt(),
        currentFileTotalBytes: (json['current_file_total_bytes'] as num? ?? 0)
            .toInt(),
      );

  double get fraction => totalBytes == 0
      ? 0
      : (transferredBytes / totalBytes).clamp(0, 1).toDouble();
  int get percentage => (fraction * 100).round();
  String get transferredLabel =>
      '${_formatBytes(transferredBytes)} / ${_formatBytes(totalBytes)}';

  static String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }
}

class SshController extends GetxController {
  final transferProgress = TransferProgress.empty().obs;
  Timer? _progressTimer;
  bool get parallelTransfers => _core.providesSymbol('SftpTransferStart');

  // These calls only access the in-memory registry. Network I/O runs in Go.
  dynamic _transfer(String method, [String? arg]) {
    final response = jsonDecode(
      _invoke(('SftpTransfer$method', [if (arg != null) arg])),
    );
    if (response['ok'] != true) throw StateError(response['error']);
    return response['data'];
  }

  List<String> startTasks(List<Map<String, String>> requests) =>
      List<String>.from(_transfer('Start', jsonEncode(requests)));
  List<TransferTask> listTasks() => [
    for (final item in _transfer('List')) TransferTask(item),
  ];
  TransferTask getTask(String id) => TransferTask(_transfer('Get', id));
  void cancelTask(String id) => _transfer('Cancel', id);
  void forgetTask(String id) => _transfer('Forget', id);

  Future<String> _call(String name, [List<String> args = const []]) =>
      compute(_invoke, (name, args));
  Future<String> sshLogin(
    String url,
    String port,
    String username,
    String password,
  ) => _call('SSHLogin', [url, port, username, password]);
  Future<String> disconnect() => _call('Disconnect');
  Future<String> sftpList(String path) => _call('SftpList', [path]);
  Future<String> sftpDelete(String path) => _call('SftpDelete', [path]);
  Future<String> sftpRename(String path, String name) =>
      _call('SftpRename', [path, name]);
  Future<String> sftpMkdir(String path, String name) =>
      _call('SftpMkdir', [path, name]);
  Future<String> sftpCopy(String path, String dest, String filesJson) =>
      _runTransfer(() => _call('SftpCopy', [path, dest, filesJson]));
  Future<String> sftpMove(String path, String dest, String filesJson) =>
      _runTransfer(() => _call('SftpMove', [path, dest, filesJson]));
  Future<String> sftpUpload(String path, String local) =>
      _call('SftpUpload', [path, local]);
  Future<String> sftpDownload(String path, String local) =>
      _call('SftpDownload', [path, local]);
  Future<String> cancelTransfer() => _call('SftpCancel');

  Future<void> _refreshTransferProgress() async {
    try {
      final response = await _call('SftpTransferProgress');
      transferProgress.value = TransferProgress.fromJson(jsonDecode(response));
    } catch (_) {}
  }

  Future<String> _runTransfer(Future<String> Function() operation) async {
    transferProgress.value = TransferProgress.empty();
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _refreshTransferProgress();
    });
    try {
      return await operation();
    } finally {
      _progressTimer?.cancel();
      _progressTimer = null;
      await _refreshTransferProgress();
    }
  }

  @override
  void onClose() {
    _progressTimer?.cancel();
    super.onClose();
  }
}

class TransferTask {
  final String id, direction, local, remote, state;
  final String? error;
  final TransferProgress progress;
  TransferTask(Map<String, dynamic> data)
    : id = data['id'],
      direction = data['direction'],
      local = data['local'],
      remote = data['remote'],
      state = data['state'],
      error = data['error'],
      progress = TransferProgress.fromJson(data);
  bool get active => progress.active;
  double? get fraction => state == 'completed'
      ? 1
      : progress.totalBytes > 0
      ? progress.fraction
      : active
      ? null
      : 0;
}
