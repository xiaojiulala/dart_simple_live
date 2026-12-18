import 'dart:io';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:simple_live_tv_app/app/app_focus_node.dart';
import 'package:simple_live_tv_app/app/app_style.dart';
import 'package:simple_live_tv_app/app/controller/app_settings_controller.dart';
import 'package:simple_live_tv_app/app/sites.dart';
import 'package:simple_live_tv_app/app/utils.dart';
import 'package:simple_live_tv_app/modules/live_room/live_room_controller.dart';
import 'package:simple_live_tv_app/services/bilibili_account_service.dart';
import 'package:simple_live_tv_app/services/douyu_account_service.dart';
import 'package:simple_live_tv_app/services/follow_user_service.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:simple_live_tv_app/app/constant.dart';
import 'package:simple_live_tv_app/widgets/button/highlight_button.dart';
import 'package:simple_live_tv_app/widgets/card/anchor_card.dart';
import 'package:simple_live_tv_app/widgets/highlight_widget.dart';
import 'package:simple_live_tv_app/widgets/settings_item_widget.dart';
import 'package:simple_live_tv_app/widgets/status/app_empty_widget.dart';

Widget playerControls(VideoState videoState, LiveRoomController controller) {
  return buildControls(videoState, controller);
}

Widget _buildDesktopAction({
  required VoidCallback onTap,
  required Widget child,
}) {
  if (!Platform.isWindows) {
    return child;
  }
  return MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    ),
  );
}

Widget buildControls(VideoState videoState, LiveRoomController controller) {
  return Stack(
    children: [
      Container(),
      buildDanmuView(videoState, controller),
      _buildLiveEventFlowOverlay(controller),
      // 鼠标悬停显示控制栏（桌面端）及点击播放器打开设置/切换控制栏
      Positioned.fill(
        child: Platform.isWindows
            ? Obx(
                () => MouseRegion(
                  cursor: (controller.fullScreenState.value &&
                          !controller.showControlsState.value)
                      ? SystemMouseCursors.none
                      : MouseCursor.defer,
                  onHover: controller.handleMouseHover,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      if (controller.showControlsState.value) {
                        controller.hideControls();
                      } else {
                        controller.showControls();
                      }
                    },
                    onDoubleTap: () => controller.toggleFullScreen(),
                    onSecondaryTap: () => showPlayerSettings(controller),
                  ),
                ),
              )
            : GestureDetector(onTap: () => showPlayerSettings(controller)),
      ),
      Center(
        child: // 中间
            StreamBuilder(
          stream: videoState.widget.controller.player.stream.buffering,
          initialData: videoState.widget.controller.player.state.buffering,
          builder: (_, s) => Visibility(
            visible: s.data ?? false,
            child: SizedBox(
              width: 64.w,
              height: 64.w,
              child: CircularProgressIndicator(
                strokeWidth: 8.w,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),

      // 顶部
      Obx(
        () {
          final visible = controller.showControlsState.value &&
              !controller.lockControlsState.value;
          return AnimatedPositioned(
            left: 0,
            right: 0,
            top: visible ? 0 : -240.w,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !visible,
              child: AnimatedOpacity(
                opacity: visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
            padding: EdgeInsets.only(
              left: 32.w,
              right: 32.w,
              top: 24.w,
              bottom: 24.w,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (Platform.isWindows) ...[
                  _buildDesktopAction(
                    onTap: () => Get.back(),
                    child: Padding(
                      padding: EdgeInsets.only(right: 24.w, top: 4.w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_back, color: Colors.white, size: 40.w),
                          AppStyle.hGap8,
                          Text("返回", style: AppStyle.textStyleWhite),
                        ],
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        controller.detail.value?.title ?? '正在读取直播信息...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.textStyleWhite,
                      ),
                      Text(
                        controller.rxSite.value.id == Constant.kXiaohongshu
                            ? "${controller.detail.value?.userName} · 手机投送直播 (单场次)"
                            : "${controller.detail.value?.userName} · ${controller.followed.value ? "已关注" : "未关注"}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.textStyleWhite.copyWith(fontSize: 24.w),
                      ),
                    ],
                  ),
                ),
                Obx(
                  () => Text(
                    controller.datetime.value,
                    style: AppStyle.titleStyleWhite,
                  ),
                ),
              ],
            ),
          ),
              ),
            ),
          );
        },
      ),
      // 底部
      Obx(
        () {
          final visible = controller.showControlsState.value &&
              !controller.lockControlsState.value;
          return AnimatedPositioned(
            left: 0,
            right: 0,
            bottom: visible ? 0 : -320.w,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !visible,
              child: AnimatedOpacity(
                opacity: visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
            padding: EdgeInsets.only(
              left: 32.w,
              right: 32.w,
              bottom: 24.w,
              top: 24.w,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    //清晰度
                    Obx(
                      () => Text(
                        "清晰度: ${controller.currentQualityInfo.value}",
                        style: AppStyle.textStyleWhite,
                      ),
                    ),
                    //线路
                    AppStyle.hGap32,
                    Obx(
                      () => Text(
                        "线路：${controller.currentLineInfo.value}",
                        style: AppStyle.textStyleWhite,
                      ),
                    ),
                    //弹幕开关
                    AppStyle.hGap32,
                    Obx(
                      () => Text(
                        "弹幕: ${controller.showDanmakuState.value ? "开" : "关"}",
                        style: AppStyle.textStyleWhite,
                      ),
                    ),
                    //分辨率
                    AppStyle.hGap32,
                    Obx(
                      () => Text(
                        "分辨率: ${controller.width.value}x${controller.height.value}",
                        style: AppStyle.textStyleWhite,
                      ),
                    ),
                  ],
                ),
                AppStyle.vGap12,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildDesktopAction(
                      onTap: controller.prevChannel,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_circle_up_rounded,
                            color: Colors.white,
                            size: 40.w,
                          ),
                          AppStyle.hGap16,
                          Text("上一频道", style: AppStyle.textStyleWhite),
                        ],
                      ),
                    ),
                    AppStyle.hGap32,
                    _buildDesktopAction(
                      onTap: controller.nextChannel,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_circle_down_rounded,
                            color: Colors.white,
                            size: 40.w,
                          ),
                          AppStyle.hGap16,
                          Text("下一频道", style: AppStyle.textStyleWhite),
                        ],
                      ),
                    ),
                    AppStyle.hGap32,
                    _buildDesktopAction(
                      onTap: () => showFollowUser(controller),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_circle_left_outlined,
                            color: Colors.white,
                            size: 40.w,
                          ),
                          AppStyle.hGap16,
                          Text("关注列表", style: AppStyle.textStyleWhite),
                        ],
                      ),
                    ),
                    AppStyle.hGap32,
                    _buildDesktopAction(
                      onTap: () => showPlayerSettings(controller),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_circle_right_outlined,
                            color: Colors.white,
                            size: 40.w,
                          ),
                          AppStyle.hGap16,
                          Icon(Icons.menu, color: Colors.white, size: 44.w),
                          AppStyle.hGap16,
                          Text("设置", style: AppStyle.textStyleWhite),
                        ],
                      ),
                    ),
                    if (Platform.isWindows) ...[
                      const Spacer(),
                      _buildDesktopAction(
                        onTap: () => controller.toggleFullScreen(),
                        child: Obx(
                          () => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                controller.fullScreenState.value
                                    ? Icons.fullscreen_exit
                                    : Icons.fullscreen,
                                color: Colors.white,
                                size: 44.w,
                              ),
                              AppStyle.hGap8,
                              Text(
                                controller.fullScreenState.value ? "退出全屏" : "全屏",
                                style: AppStyle.textStyleWhite,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
              ),
            ),
          );
        },
      ),
    ],
  );
}

Widget _buildLiveEventFlowOverlay(LiveRoomController controller) {
  return Positioned(
    right: 32.w,
    top: 108.w,
    child: Obx(() {
      final settings = AppSettingsController.instance;
      if (!settings.liveEventFlowEnable.value ||
          !settings.liveEventFlowOverlayEnable.value ||
          controller.liveEventFlows.isEmpty) {
        return const SizedBox.shrink();
      }
      return IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final item in controller.liveEventFlows.take(3))
              TweenAnimationBuilder<double>(
                key: ValueKey("${item.text}-${item.count}"),
                tween: Tween(begin: 1.08, end: 1),
                duration: const Duration(milliseconds: 180),
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    alignment: Alignment.centerRight,
                    child: child,
                  );
                },
                child: Container(
                  constraints: BoxConstraints(maxWidth: 420.w),
                  margin: EdgeInsets.only(bottom: 10.w),
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 10.w,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(6.w),
                  ),
                  child: Text(
                    item.displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.textStyleWhite.copyWith(
                      fontSize: 24.w,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }),
  );
}

Widget buildDanmuView(VideoState videoState, LiveRoomController controller) {
  var padding = MediaQuery.of(videoState.context).padding;
  controller.danmakuView ??= DanmakuScreen(
    key: controller.globalDanmuKey,
    createdController: controller.initDanmakuController,
    option: DanmakuOption(
      fontSize: AppSettingsController.instance.danmuSize.value.w,
      area: AppSettingsController.instance.danmuArea.value,
      duration: AppSettingsController.instance.danmuSpeed.value.toInt(),
      opacity: AppSettingsController.instance.danmuOpacity.value,
    ),
  );
  return Positioned.fill(
    top: padding.top,
    bottom: padding.bottom,
    child: Obx(
      () => Offstage(
        offstage: !controller.showDanmakuState.value,
        child: Padding(
          padding: controller.fullScreenState.value
              ? EdgeInsets.only(
                  top: AppSettingsController.instance.danmuTopMargin.value,
                  bottom:
                      AppSettingsController.instance.danmuBottomMargin.value,
                )
              : EdgeInsets.zero,
          child: controller.danmakuView!,
        ),
      ),
    ),
  );
}

// void showLinesInfo(LiveRoomController controller) {
//   Utils.showRightDialog(
//     title: "线路",
//     useSystem: true,
//     child: ListView.builder(
//       padding: EdgeInsets.zero,
//       itemCount: controller.playUrls.length,
//       itemBuilder: (_, i) {
//         return ListTile(
//           selected: controller.currentLineIndex == i,
//           title: Text.rich(
//             TextSpan(
//               text: "线路${i + 1}",
//               children: [
//                 WidgetSpan(
//                     child: Container(
//                   decoration: BoxDecoration(
//                     borderRadius: AppStyle.radius4,
//                     border: Border.all(
//                       color: Colors.grey,
//                     ),
//                   ),
//                   padding: AppStyle.edgeInsetsH4,
//                   margin: AppStyle.edgeInsetsL8,
//                   child: Text(
//                     controller.playUrls[i].contains(".flv") ? "FLV" : "HLS",
//                     style: const TextStyle(
//                       fontSize: 12,
//                     ),
//                   ),
//                 )),
//               ],
//             ),
//             style: const TextStyle(fontSize: 14),
//           ),
//           minLeadingWidth: 16,
//           onTap: () {
//             Utils.hideRightDialog();
//             //controller.currentLineIndex = i;
//             //controller.setPlayer();
//             controller.changePlayLine(i);
//           },
//         );
//       },
//     ),
//   );
// }

// void showQualitesInfo(LiveRoomController controller) {
//   Utils.showRightDialog(
//     title: "清晰度",
//     useSystem: true,
//     child: ListView.builder(
//       padding: EdgeInsets.zero,
//       itemCount: controller.qualites.length,
//       itemBuilder: (_, i) {
//         var item = controller.qualites[i];
//         return ListTile(
//           selected: controller.currentQuality == i,
//           title: Text(
//             item.quality,
//             style: const TextStyle(fontSize: 14),
//           ),
//           minLeadingWidth: 16,
//           onTap: () {
//             Utils.hideRightDialog();
//             controller.currentQuality = i;
//             controller.getPlayUrl();
//           },
//         );
//       },
//     ),
//   );
// }

void showPlayerSettings(LiveRoomController controller) {
  // 移除焦点
  controller.focusNode.unfocus();

  var followFocusNode = AppFocusNode();
  var qualityFoucsNode = AppFocusNode();
  var lineFoucsNode = AppFocusNode();
  var scaleFoucsNode = AppFocusNode();
  var danmakuFoucsNode = AppFocusNode();
  var danmakuSizeFoucsNode = AppFocusNode();
  var danmakuSpeedFoucsNode = AppFocusNode();
  var danmakuAreaFoucsNode = AppFocusNode();
  var danmakuOpacityFoucsNode = AppFocusNode();
  Utils.showSystemRightDialog(
    width: 800.w,
    child: Column(
      children: [
        AppStyle.vGap24,
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppStyle.hGap48,
            HighlightButton(
              focusNode: AppFocusNode(),
              iconData: Icons.arrow_back,
              text: "返回",
              onTap: () {
                //Utils.hideRightDialog();
                Get.back();
              },
            ),
            AppStyle.hGap32,
            Text(
              "设置",
              style: AppStyle.titleStyleWhite.copyWith(
                fontSize: 36.w,
                fontWeight: FontWeight.bold,
              ),
            ),
            AppStyle.hGap24,
            const Spacer(),
          ],
        ),
        Expanded(
          child: ListView(
            padding: AppStyle.edgeInsetsA48,
            children: [
              Obx(
                () => controller.rxSite.value.id == Constant.kXiaohongshu
                    ? HighlightWidget(
                        focusNode: followFocusNode,
                        autofocus: true,
                        borderRadius: AppStyle.radius16,
                        color: Colors.white10,
                        onTap: () {
                          SmartDialog.showToast(
                            "小红书为单场次直播，不支持常驻关注。\n下次观看请直接通过手机分享链接投送。",
                          );
                        },
                        child: Padding(
                          padding: AppStyle.edgeInsetsA24,
                          child: Row(
                            children: [
                              Text(
                                "关注用户",
                                style: TextStyle(
                                  fontSize: 28.w,
                                  color: (followFocusNode.isFoucsed.value && followFocusNode.hasFocus)
                                      ? Colors.black
                                      : Colors.grey,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                "单场次不可关注 (推荐手机投送)",
                                style: TextStyle(
                                  fontSize: 24.w,
                                  color: (followFocusNode.isFoucsed.value && followFocusNode.hasFocus)
                                      ? Colors.black54
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SettingsItemWidget(
                        foucsNode: followFocusNode,
                        autofocus: true,
                        title: "关注用户",
                        items: const {false: "否", true: "是"},
                        value: controller.followed.value,
                        onChanged: (e) {
                          if (e) {
                            controller.followUser();
                          } else {
                            controller.removeFollowUser();
                          }
                        },
                      ),
              ),

              Divider(color: Colors.grey.withAlpha(50), height: 36.w),
              AppStyle.vGap24,
              Padding(
                padding: AppStyle.edgeInsetsH20,
                child: Text(
                  "清晰度与线路",
                  style: AppStyle.textStyleWhite.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              AppStyle.vGap24,

              // 清晰度切换
              Obx(
                () => SettingsItemWidget(
                  title: _getQualityTitle(controller),
                  foucsNode: qualityFoucsNode,
                  autofocus: qualityFoucsNode.isFoucsed.value,
                  items: controller.qualites
                      .asMap()
                      .map((i, e) => MapEntry(i, e.quality))
                      .cast<int, String>(),
                  value: controller.currentQuality,
                  onChanged: (e) {
                    Get.back();
                    controller.currentQuality = e;
                    controller.getPlayUrl();
                  },
                ),
              ),

              AppStyle.vGap32,
              // 线路切换
              Obx(
                () => SettingsItemWidget(
                  title: "线路",
                  foucsNode: lineFoucsNode,
                  autofocus: lineFoucsNode.isFoucsed.value,
                  items: controller.playUrls
                      .asMap()
                      .map((i, e) => MapEntry(i, "线路${i + 1}"))
                      .cast<int, String>(),
                  value: controller.currentLineIndex,
                  onChanged: (e) {
                    Get.back();
                    controller.changePlayLine(e);
                  },
                ),
              ),
              Divider(color: Colors.grey.withAlpha(50), height: 36.w),
              Padding(
                padding: AppStyle.edgeInsetsH20,
                child: Text(
                  "播放器",
                  style: AppStyle.textStyleWhite.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: scaleFoucsNode,
                  autofocus: scaleFoucsNode.isFoucsed.value,
                  title: "画面比例",
                  items: const {0: "适应", 1: "拉伸", 2: "铺满", 3: "16:9", 4: "4:3"},
                  value: AppSettingsController.instance.scaleMode.value,
                  onChanged: (e) {
                    AppSettingsController.instance.setScaleMode(e);
                    controller.updateScaleMode();
                  },
                ),
              ),
              Divider(color: Colors.grey.withAlpha(50), height: 36.w),
              Padding(
                padding: AppStyle.edgeInsetsH20,
                child: Text(
                  "弹幕",
                  style: AppStyle.textStyleWhite.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: danmakuFoucsNode,
                  autofocus: danmakuFoucsNode.isFoucsed.value,
                  title: "弹幕开关",
                  items: const {0: "关", 1: "开"},
                  value: controller.showDanmakuState.value ? 1 : 0,
                  onChanged: (e) {
                    controller.showDanmakuState.value = e == 1;
                    AppSettingsController.instance.setDanmuEnable(e == 1);
                  },
                ),
              ),
              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: danmakuSizeFoucsNode,
                  autofocus: danmakuSizeFoucsNode.isFoucsed.value,
                  title: "弹幕大小",
                  items: {
                    24.0: "24",
                    32.0: "32",
                    40.0: "40",
                    48.0: "48",
                    56.0: "56",
                    64.0: "64",
                    72.0: "72",
                  },
                  value: AppSettingsController.instance.danmuSize.value,
                  onChanged: (e) {
                    AppSettingsController.instance.setDanmuSize(e);
                    controller.updateDanmuOption(
                      controller.danmakuController?.option.copyWith(
                        fontSize: (e as double).w,
                      ),
                    );
                  },
                ),
              ),
              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: danmakuSpeedFoucsNode,
                  autofocus: danmakuSpeedFoucsNode.isFoucsed.value,
                  title: "弹幕速度",
                  items: {
                    18.0: "很慢",
                    14.0: "较慢",
                    12.0: "慢",
                    10.0: "正常",
                    8.0: "快",
                    6.0: "较快",
                    4.0: "很快",
                  },
                  value: AppSettingsController.instance.danmuSpeed.value,
                  onChanged: (e) {
                    AppSettingsController.instance.setDanmuSpeed(e);
                    controller.updateDanmuOption(
                      controller.danmakuController?.option.copyWith(
                        duration: (e as double).toInt(),
                      ),
                    );
                  },
                ),
              ),

              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: danmakuAreaFoucsNode,
                  autofocus: danmakuAreaFoucsNode.isFoucsed.value,
                  title: "显示区域",
                  items: {0.25: "1/4", 0.5: "1/2", 0.75: "3/4", 1.0: "全屏"},
                  value: AppSettingsController.instance.danmuArea.value,
                  onChanged: (e) {
                    AppSettingsController.instance.setDanmuArea(e);
                    controller.updateDanmuOption(
                      controller.danmakuController?.option.copyWith(
                        area: e as double,
                      ),
                    );
                  },
                ),
              ),
              AppStyle.vGap24,
              Obx(
                () => SettingsItemWidget(
                  foucsNode: danmakuOpacityFoucsNode,
                  autofocus: danmakuOpacityFoucsNode.isFoucsed.value,
                  title: "不透明度",
                  items: {
                    0.1: "10%",
                    0.2: "20%",
                    0.3: "30%",
                    0.4: "40%",
                    0.5: "50%",
                    0.6: "60%",
                    0.7: "70%",
                    0.8: "80%",
                    0.9: "90%",
                    1.0: "100%",
                  },
                  value: AppSettingsController.instance.danmuOpacity.value,
                  onChanged: (e) {
                    AppSettingsController.instance.setDanmuOpacity(e);
                    controller.updateDanmuOption(
                      controller.danmakuController?.option.copyWith(
                        opacity: e as double,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ).then((value) {
    // 还原焦点
    controller.focusNode.requestFocus();
  });

  WidgetsBinding.instance.addPostFrameCallback((_) {
    followFocusNode.requestFocus();
  });
}

void showFollowUser(LiveRoomController controller) {
  var currentIndex = 0;
  if (controller.followed.value) {
    currentIndex = FollowUserService.instance.livingList.indexWhere(
      (e) =>
          e.id ==
          "${controller.rxSite.value.id}_${controller.detail.value?.roomId}",
    );
    if (currentIndex == -1) {
      currentIndex = 0;
    }
  }

  Utils.showSystemRightDialog(
    width: 800.w,
    child: Column(
      children: [
        AppStyle.vGap24,
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppStyle.hGap48,
            HighlightButton(
              focusNode: AppFocusNode(),
              iconData: Icons.arrow_back,
              text: "返回",
              autofocus: currentIndex == 0 &&
                  FollowUserService.instance.livingList.isEmpty,
              onTap: () {
                // Utils.hideRightDialog();
                Get.back();
              },
            ),
            AppStyle.hGap32,
            Text(
              "我的关注",
              style: AppStyle.titleStyleWhite.copyWith(
                fontSize: 36.w,
                fontWeight: FontWeight.bold,
              ),
            ),
            AppStyle.hGap24,
            const Spacer(),
          ],
        ),
        Expanded(
          child: Stack(
            children: [
              Obx(
                () => ListView.separated(
                  itemCount: FollowUserService.instance.livingList.length,
                  separatorBuilder: (context, index) => AppStyle.vGap32,
                  padding: AppStyle.edgeInsetsA40.copyWith(
                    left: 48.w,
                    right: 48.w,
                  ),
                  itemBuilder: (_, i) {
                    var item = FollowUserService.instance.livingList[i];
                    var site = Sites.allSites[item.siteId]!;
                    return AnchorCard(
                      face: item.face,
                      name: item.userName,
                      siteId: item.siteId,
                      liveStatus: item.liveStatus.value,
                      roomId: item.roomId,
                      autofocus: i == currentIndex,
                      onTap: () {
                        controller.resetRoom(site, item.roomId);
                        Get.back();
                      },
                    );
                  },
                ),
              ),
              Obx(
                () => Visibility(
                  visible: FollowUserService.instance.list.isEmpty,
                  child: const AppEmptyWidget(text: "关注列表为空，快去关注一些主播吧"),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ).then((value) {
    // 还原焦点
    controller.focusNode.requestFocus();
  });
}

String _getQualityTitle(LiveRoomController controller) {
  if (controller.rxSite.value.id == Constant.kDouyu) {
    final douyu = DouyuAccountService.instance;
    if (!douyu.logined.value || douyu.cookie.isEmpty) {
      return "清晰度 (斗鱼未登录)";
    }
    if (douyu.isExpired) {
      return "清晰度 (⚠️斗鱼授权已过期)";
    }
    if (douyu.remainingDays <= 1) {
      return "清晰度 (斗鱼·⚠️余${douyu.remainingHours}小时)";
    }
    return "清晰度 (斗鱼已登录·余${douyu.remainingDays}天)";
  } else if (controller.rxSite.value.id == Constant.kBiliBili) {
    final bili = BiliBiliAccountService.instance;
    if (!bili.logined.value || bili.cookie.isEmpty) {
      return "清晰度 (B站未登录·限720P)";
    }
    if (bili.isExpired) {
      return "清晰度 (⚠️B站授权已过期)";
    }
    return "清晰度 (B站已登录·余${bili.remainingDays}天)";
  }
  return "清晰度";
}

