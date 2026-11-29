import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/icon_tile.dart';
import 'package:server_express/components/dialogs/add_server.dart';
import 'package:server_express/components/dialogs/edit_server.dart';
import 'package:server_express/components/dialogs/general.dart';
import 'package:server_express/getx/server_controller.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {

  final ServerController serverController=Get.find();

  Future<void> connect(BuildContext context, Server server) async {
    String message=await serverController.serverCheck(context, server.addr, server.port, server.username, server.password);
    if(message.contains("OK") && context.mounted){
      serverController.nowServer.value=server;
    }else if(context.mounted){
      showGeneralOk(context, "loginFailTitle".tr, message);
    }
  }

  void showServerOption(BuildContext context, int index){
    showModalBottomSheet(
      context: context, 
      clipBehavior: Clip.antiAlias,
      builder: (context)=> Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text("edit".tr),
            onTap: (){
              Navigator.pop(context);
              showEditServer(context, serverController.servers[index]);
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error),
            title: Text("delete".tr),
            onTap: () async {
              Navigator.pop(context);
              bool del=await showGeneralConfirm(context, "delServerTitle".tr, "delServerContent".tr);
              if(del){
                serverController.removeServer(serverController.servers[index].id);
              }
            }
          ),
          SizedBox(
            height: MediaQuery.of(context).padding.bottom,
          )
        ]
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("home".tr)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home-add-server',
        child: Icon(Icons.add_rounded),
        onPressed: () => showAddServer(context),
      ),
      body: Obx(
        () => serverController.servers.isEmpty
            ? EmptyState(
                icon: Icons.dns_rounded,
                color: const Color(0xFF127B6B),
                label: "noServer".tr,
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemCount: serverController.servers.length,
                itemBuilder: (context, index) {
                  return Material(
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const IconTile(Icons.dns_rounded, Color(0xFF127B6B)),
                      title: Text(
                        serverController.servers[index].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        "${serverController.servers[index].addr}:${serverController.servers[index].port}",
                      ),
                      onTap: () => connect(context, serverController.servers[index]),
                      onLongPress: () => showServerOption(context, index),
                      trailing: Transform.translate(
                        offset: Offset(10, 0),
                        child: IconButton(
                          onPressed: () => showServerOption(context, index),
                          icon: Icon(Icons.more_vert_rounded),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
