# PC端O+互联多设备兼容补丁（非官方） / O+ Connect Multi-Device Patch (Unofficial)

**非官方兼容性补丁：面向 ColorOS 16/17 设备，让 Windows 端的 OPPO 互联（O+ Connect）支持手机 + 平板同时连接同一台 PC，并修复双设备在线时的屏幕协同问题。**

[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-blue)](#)
[![Target](https://img.shields.io/badge/target-O%2B%20Connect%2017.100.15-informational)](#)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**作者**：SaneDkttnbss、DeepSeek V4.1 Flash 1214

> **非官方项目 / Unofficial project**：与 OPPO、一加、真我及其关联公司无任何隶属、授权或背书关系。本项目只包含补丁脚本和补丁定义，**不包含任何 OPPO 软件二进制文件**；脚本仅在用户本机已安装的 O+ Connect `17.100.15` 上校验哈希后原地修补，且不修改账号、云端服务或付费/授权校验逻辑。请仅用于自己设备的兼容性研究，并遵守当地法律与软件许可协议；请勿重新分发修改后的 OPPO 安装文件。

## 功能

- **手机 + 平板同时连接同一台 PC**：去除 `devicespace.exe` 的单设备冲突策略，不再弹出「同时只能连接一台手机」或要求断开已有设备。
- **双设备屏幕协同修复**：
  - 双设备在线时，平板主动发起屏幕协同/键鼠共享不再被跳过。
  - 修复先连接手机、后连接平板时，平板的 `switchStatus` 被错误写入手机，导致平板界面不显示「屏幕协同」的问题。
- **一键脚本**：自动检测 OPPO 互联安装路径，自动申请管理员权限（隐藏子窗口），生成日志，可随时还原。
- **安全校验**：只支持经验证的 O+ Connect `17.100.15`；哈希或字节不匹配时直接中止，不会覆盖未知版本。
- **无需 Root / LSPosed**：所有修改都在 PC 端完成，平板和手机不需要解锁或安装模块。

## 工作原理

| 模块 | 目标文件 | 修改内容 |
|---|---|---|
| 多设备并发 | `daemon\devicespace.exe` | 2 处字节补丁（偏移 `0x6a3d08`、`0x6a3d60`），关闭 PC 端单设备冲突策略 |
| 屏幕协同 v2 | `resources\app.asar` | 2 处等长原地替换（`background.js` 内 `0xcf5a0`、`0xce573`），修复 `screen_synergy` 与 `switchStatus` 缺失 `deviceId` 时的设备归属 |

详细偏移、原始/补丁字节与哈希见 [TECHNICAL.md](TECHNICAL.md) 和 [app_asar_patch_blocks.json](app_asar_patch_blocks.json)。

## 环境要求

- Windows 10 / 11 x64（已在 Windows Build 26100 x64 实测）
- Windows PowerShell 5.1 或更高版本
- 已安装官方 **OPPO 互联 17.100.15**
- 管理员权限（脚本会请求提权）

## 使用方法

### 打补丁

1. 解压或克隆本仓库。
2. 双击 `apply.bat`。
3. 等待脚本自动检测安装路径、关闭客户端、写入补丁并重启客户端。
4. 看到 `全部补丁已生效 (PATCHED)` 即完成。

也可以直接运行 PowerShell：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1
```

### 检查状态（只读，不修改文件）

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1 -Check
```

### 卸载 / 恢复原厂

双击 `restore.bat`，或运行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1 -Revert
```

### 手动指定安装目录

自动检测失败时：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1 -InstallPath "D:\Apps\Oppo Connect"
```

## 目录结构

```text
OPlusConnect-MultiDevice-Patch/
├── apply.bat                          # 一键打补丁
├── restore.bat                        # 一键恢复原厂
├── apply_patches.ps1                  # 主补丁脚本（检查/打补丁/还原）
├── revert_patches.ps1                 # 还原包装脚本
├── TECHNICAL.md                       # 根因、偏移、补丁格式与安全设计
├── VERIFICATION.md                    # 实测验证记录（已脱敏）
├── app_asar_patch_blocks.json         # app.asar 两处补丁的原始/补丁字节
├── CHANGELOG.md
├── LICENSE
├── .gitignore
└── README.md
```

## 备份与恢复

- 首次打补丁前，脚本会把原厂 `devicespace.exe` / `app.asar` 备份到：
  `%ProgramData%\OPlusConnectMultiDevicePatch\backup\original\`
- 还原脚本会按补丁字节反向写回原厂字节，并校验整文件 SHA256。
- 每次检查/打补丁/还原的日志保存在仓库目录的 `logs\`（已加入 `.gitignore`）。

## 已测试结果

- 真我 GT7（ColorOS 17.0.2.300）与联想小新 Pad Pro 12.7 2025（酷安 @游佚 的 TB375FC_ColorOS16.0.10_Ver3_261004，ColorOS 16.0.10）在 PC 端 O+ 互联 `17.100.15` 下同时连接同一台 PC 成功，互联功能正常。
- 手机先连接、平板后连接时，两台设备均显示「已连接」，平板卡片正常出现「屏幕协同」。
- 平板端主动开启屏幕协同（键鼠共享）成功，手机保持在线。
- 卸载后恢复到原厂状态，再次打补丁可正常生效；两个方向均通过哈希校验。
- 详见 [VERIFICATION.md](VERIFICATION.md)。

## 限制与注意事项

- **仅适配 O+ Connect 17.100.15**。客户端升级后偏移/哈希可能变化，脚本会中止而不会盲写，需要重新分析适配。补丁位于 PC 端，与手机/平板系统版本无直接绑定；已在 ColorOS 17 手机 + ColorOS 16 平板组合实测，理论上也适用于两台 ColorOS 16 设备或其他 ColorOS 16/17 组合，但尚未逐一验证。
- 设计目标是 **1 台手机 + 1 台平板** 并发；更多设备数量未做完整验证。
- OPPO 互联更新或重装会覆盖补丁，需要重新运行 `apply.bat`。
- 只修改 `devicespace.exe` 与 `app.asar`，不会修改系统目录、不会执行 ADB 命令。
- 本项目为第三方设备互操作研究项目，与 OPPO / 一加 / 真我官方无关；使用风险自负，请先保留备份。
- 不提供任何形式的付费功能绕过、账号共享、云端鉴权修改或官方客户端下载；如官方更新改变了行为或策略，请以官方版本为准并停止使用本项目。
- 本项目不保证适用于其他 O+ Connect 版本、其他操作系统或商业分发场景。

## 相关项目

以下项目与本项目解决的问题相关，但目标不同：

- [RemnantCloudGodofWar/oppo-pad-cast-unlock](https://github.com/RemnantCloudGodofWar/oppo-pad-cast-unlock)：让电脑端 OPPO 互联解锁 OPPO Pad 独立投屏与电脑控制（LSPosed 模块 + PC 端 `app.asar` 补丁）。
- [ReubenChe/OPPO-Mouse-Sharing](https://github.com/ReubenChe/OPPO-Mouse-Sharing)：复用 OPPO 互联原生协同模块，为非大屏 OPPO 设备提供键鼠穿越/屏幕协同。
- [bsthg1280/oplus-connect-linux](https://github.com/bsthg1280/oplus-connect-linux)：O+ Connect 在 Linux（Wine/Proton）上的安装与二进制补丁。
- [choinage/elish-coloros-padconnect-modules](https://github.com/choinage/elish-coloros-padconnect-modules)：ColorOS 跨屏互联 Hook 模块（针对移植平板）。

## English Summary

This repository provides a Windows PowerShell patcher for **O+ Connect 17.100.15** that enables a phone and a tablet to stay connected to the same PC simultaneously, and fixes screen synergy handling when two devices are online. It edits `daemon\devicespace.exe` (two byte patches) and `resources\app.asar` (two equal-length in-place replacements after strict hash verification). No OPPO binaries are distributed. Run `apply.bat` to patch and `restore.bat` to revert. Tested on Windows 11 x64 (Build 26100) with O+ Connect `17.100.15`, realme GT7 (ColorOS 17) + Lenovo Xiaoxin Pad Pro 12.7 2025 (TB375FC, ColorOS 16). Use at your own risk; not affiliated with OPPO.

## License

[MIT](LICENSE)
