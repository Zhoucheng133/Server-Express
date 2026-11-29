import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/icon_tile.dart';
import 'package:server_express/components/dialogs/edit_server.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/getx/server_controller.dart';

class ServerItem extends StatefulWidget {
  final Server server;

  const ServerItem({super.key, required this.server});

  @override
  State<ServerItem> createState() => _ServerItemState();
}

class _ServerItemState extends State<ServerItem> {

  bool hover=false;
  final ServerController serverController=Get.find();

  Future<void> connect(BuildContext context) async {
    String message=await serverController.serverCheck(context, widget.server.addr, widget.server.port, widget.server.username, widget.server.password);
    if(message.contains("OK") && context.mounted){
      serverController.nowServer.value=widget.server;
    }else if(context.mounted){
      showGeneralOk(context, "loginFailTitle".tr, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => connect(context),
      child: MouseRegion(
        cursor: SystemMouseCursors.basic,
        onEnter: (_) => setState(() {
          hover = true;
        }),
        onExit: (_) => setState(() {
          hover = false;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: hover ? colors.primary : colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconTile(Icons.dns_rounded, Color(0xFF127B6B), size: 34),
                    const Spacer(),
                    PopupMenuButton(
                      style: IconButton.styleFrom(enabledMouseCursor: SystemMouseCursors.basic),
                      tooltip: "actions".tr,
                      onSelected: (value) async {
                        if (value == 'edit') {
                          showEditServer(context, widget.server);
                        } else if (value == 'del') {
                          bool del = await showGeneralConfirm(
                            context,
                            "delServerTitle".tr,
                            "delServerContent".tr,
                          );
                          if (del) {
                            serverController.removeServer(widget.server.id);
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(height: 35, value: "edit", child: Text('edit'.tr)),
                        PopupMenuItem(height: 35, value: "del", child: Text('delete'.tr)),
                      ],
                      icon: const Icon(Icons.more_horiz_rounded),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  widget.server.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "${widget.server.addr}:${widget.server.port}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  widget.server.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
