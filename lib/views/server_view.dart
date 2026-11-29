import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:server_express/components/icon_tile.dart';
import 'package:server_express/components/header/server_header.dart';
import 'package:server_express/components/server_item.dart';
import 'package:server_express/getx/server_controller.dart';

class ServerView extends StatefulWidget {
  const ServerView({super.key});

  @override
  State<ServerView> createState() => _ServerViewState();
}

class _ServerViewState extends State<ServerView> {

  final ServerController serverController=Get.find();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ServerHeader(title: "serverList".tr),
        const SizedBox(height: 18),
        Expanded(
          child: Obx(
            () => serverController.servers.isEmpty
                ? EmptyState(
                    icon: Icons.dns_rounded,
                    color: const Color(0xFF127B6B),
                    label: 'noServer'.tr,
                  )
                : GridView.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 300,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      mainAxisExtent:
                          156 +
                          (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(
                                0,
                                double.infinity,
                              ) *
                              4,
                    ),
                    itemBuilder: (context, index) {
                      return ServerItem(server: serverController.servers[index]);
                    },
                    itemCount: serverController.servers.length,
                  ),
          ),
        ),
      ],
    );
  }
}
