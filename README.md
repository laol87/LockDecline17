# LockDecline17 (iOS 17 Rootless)

适用于 iOS 17 无根越狱（Dopamine / palera1n / NathanLR 等）的锁屏来电拒接按钮插件。

## 设计特点

- **极低功耗（省电）**：
  - `LockDecline17.plist` 仅注入 `com.apple.InCallService` 进程，不注入 `SpringBoard` 或其他 App，待机时零内存与 CPU 占用。
  - 纯事件驱动（Hook `PHBottomBar` 布局与状态切换），无 `NSTimer`、无轮询、无常驻后台动画。
  - `TelephonyUtilities.framework` 采用 `dispatch_once` + `dlopen` 懒加载，仅在点击拒接时调用。
- **原生毛玻璃视觉（美观）**：
  - 采用 `UIBlurEffectStyleSystemUltraThinMaterialDark` 毛玻璃底衬 + iOS 系统红半透明叠加层 + `0.5pt` 细腻高光描边。
  - 使用原生 SF Symbols (`phone.down.fill`) 与柔和投影，适配 iOS 17 联系人海报（Contact Poster）与暗色/亮色背景。
  - 点击带微缩放动效与 `UIImpactFeedbackGenerator` 触感反馈，居中悬浮于「滑动来接听」滑块上方，单手易触达；解锁状态下若系统已显示原生拒接按钮则自动隐藏，避免重复。

## 编译与安装

需要安装最新版 **Theos**（支持 `rootless`）及 iOS 15+ SDK：

```bash
cd LockDecline17
make package
```

编译完成后，在 `packages/` 目录生成 `com.custom.lockdecline17_1.0.0_iphoneos-arm64.deb`，通过 Sileo / Zebra / Filza 安装，或使用 `scp` 传到手机后执行：

```bash
dpkg -i com.custom.lockdecline17_1.0.0_iphoneos-arm64.deb
killall InCallService SpringBoard
```
