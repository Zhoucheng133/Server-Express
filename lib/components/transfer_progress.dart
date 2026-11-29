import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/getx/ssh_controller.dart';

class TransferProgressView extends StatelessWidget {
  const TransferProgressView({super.key, required this.fallbackFileName});

  final String fallbackFileName;

  @override
  Widget build(BuildContext context) {
    final sshController = Get.find<SshController>();
    return Obx(() {
      final progress = sshController.transferProgress.value;
      final fileName = progress.currentFile.isEmpty
          ? fallbackFileName
          : progress.currentFile.split(RegExp(r'[/\\]')).last;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fileName.isNotEmpty) ...[
            Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
          ],
          LinearProgressIndicator(
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            value: progress.totalBytes == 0 ? null : progress.fraction,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  progress.transferredLabel,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                "${progress.percentage}%",
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}
