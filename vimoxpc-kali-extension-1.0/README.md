# 重要声明：ViMoxPC 主程序永久闭源

**本仓库仅开源 Kali 端配套扩展包（vimoxpc-kali-extension-1.0），以 [MIT License](LICENSE) 许可。**

ViMoxPC 主程序（含 `vimox_main_nc.py`、加密通讯引擎等全部核心代码）为闭源商业软件，不在本许可范围内，不得复制、修改或分发。原因很简单：**开发太难了，花了不少时间和心血，而且它还是免费的。** 请尊重这份劳动成果。

---

> [!CAUTION]
> # ViMoxPC 1.2.0 未上架，本扩展包仅供开发者测试
> **普通用户下载了也没用。** 请等到 ViMoxPC 1.2.0 正式上架后再安装本扩展包。
> 当前对外正式版本仍是 1.0.1，本目录为内部开发测试产物，不提供使用支持，也不保证与 1.0.1 客户端兼容。
> 正式版发布前，请勿下载、请勿安装、请勿分发。

> [!IMPORTANT]
> # 命令前面必须带 `sudo`
> 本扩展包的安装、卸载、启动全部要写系统目录（`/usr/bin`、`/etc`、`/lib/systemd`），**凡是操作它的命令，前面一律加 `sudo`**。
> - **不带 sudo**：脚本会在第一步直接退出，提示"必须用 root 执行"，这不是脚本坏了。
> - **不要用桌面弹出的图形鉴权框**（输管理员密码点"验证"的那个框）。那个框认的是管理员身份，密码完全正确也会被判"权限不够"，这是旧版卸载失败、新版装不上的头号原因。
> - 正确写法只有三种：`curl -fsSL <地址>/install.sh | sudo sh`、`sudo vimoxpc_Kali_extension`、`sudo vimoxpc-kali-uninstall`。
> - 终端里用 `sudo` 会要求输入当前用户密码，输入时屏幕不显示字符，输完直接回车即可。

# ViMoxPC Kali 扩展包 v1.0.3（开发者测试版，禁止对外使用）

ViMoxPC 在 Kali 上的配套守护进程。装好后，ViMoxPC 客户端在 IT 命令行里输入 `k <Kali的IP>` 即可连上来执行命令。

支持：所有 64 位 Kali / Debian 系（x86_64 / aarch64）。不需要额外安装任何 Python 第三方库。

## 装不上新版 / 卸载失败怎么办

先看这条：**不需要先卸载，直接装 1.0.3 就行**。安装过程是覆盖写文件，旧版文件不会造成冲突；`/etc/vimoxpc_kali_extension` 下的配置与证书会保留，客户端指纹不变。

真要先清干净，不要依赖旧版的卸载器（旧版卸载会去调 `systemctl`，从而触发图形鉴权框并误报权限不够），直接手删：

```sh
sudo systemctl stop vimoxpc-kali-extension
sudo systemctl disable vimoxpc-kali-extension
sudo rm -f /usr/bin/vimoxpc_Kali_extension /lib/systemd/system/vimoxpc-kali-extension.service
sudo rm -rf /usr/share/doc/vimoxpc-kali-extension /etc/vimoxpc_kali_extension
sudo systemctl daemon-reload
```

装完 1.0.3 之后就有离线卸载器了：`sudo vimoxpc-kali-uninstall`，一条命令、不联网、不弹鉴权框。

## 1.0.3 修了什么（卸载更干净、sudo 提示更明确）
- 卸载命令会连配置与证书一起清：`/etc/vimoxpc_kali_extension/`、`/root/.config/vimoxpc_kali_extension/`、各普通用户 `~/.config/vimoxpc_kali_extension/`（非 root 运行的回退目录）。
- 在线脚本卸载、`sudo vimoxpc-kali-uninstall`、包内 `install.sh --uninstall` 三条路径行为一致。
- 权限行为：非 root 执行时，脚本在读任何系统配置之前就退出，并打印正确的 `sudo` 写法，不再触发图形鉴权弹窗，也不再出现"密码对了还报权限不够"。
- 注意：证书删掉后重装会生成新证书，ViMoxPC 端首次连接需重新确认一次指纹。

## 1.0.2 修了什么

- 服务端推送改为 `os.read` 分块读取（4 处），大输出不再一次性塞进内存，也不再因单次读取上限截断。
- 接管新连接前先关闭旧会话（3 处），避免残留会话占住通道导致后续连接无响应。

## 一条命令安装

在 Kali 终端里粘贴下面这一行，回车，按提示输入密码（**`sudo` 不能省**）：

```sh
curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
```

没有 curl 的机器用 wget：

```sh
wget -qO- https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
```

脚本会自动完成：检查 root → 下载安装包 → SHA256 校验 → 解包 → 安装到 `/usr/bin/vimoxpc_Kali_extension`。
下载源依次尝试 GitHub Pages、raw.githubusercontent、jsDelivr CDN，前面不通会自动换下一个。

## 启动

```sh
sudo vimoxpc_Kali_extension
```

- 前台运行：可以在 Kali 本机按 `y` 放行危险命令（推荐日常这样开）。
- 后台常驻：`sudo systemctl start vimoxpc-kali-extension`。注意后台没有终端，任何需要确认的命令一律自动拒绝（安全默认）。

查看本机监听地址、端口和证书指纹：

```sh
sudo vimoxpc_Kali_extension --print-config
```

## 卸载

装好之后系统里会有一个卸载器，一条命令即可：

```sh
sudo vimoxpc-kali-uninstall
```

也可以用在线脚本卸载（**前面必须带 `sudo`**，不带会在第一步直接退出）：

```sh
curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh -s -- --uninstall
```

完全手删（不依赖任何脚本）：

```sh
sudo systemctl stop vimoxpc-kali-extension
sudo systemctl disable vimoxpc-kali-extension
sudo rm -f /usr/bin/vimoxpc_Kali_extension
sudo rm -f /lib/systemd/system/vimoxpc-kali-extension.service
sudo rm -rf /usr/share/doc/vimoxpc-kali-extension
sudo systemctl daemon-reload
```

上面两条卸载命令（以及包内 `sudo sh install.sh --uninstall`）**默认连配置与证书一起清**：
`/etc/vimoxpc_kali_extension/`、`/root/.config/vimoxpc_kali_extension/` 与各普通用户
`~/.config/vimoxpc_kali_extension/` 都会删除。想保留配置重装复用，请改用手删步骤（手删不动 /etc）。

> 再强调一次：装和删系统文件都必须 root，请直接用 `sudo`，不要依赖桌面弹出的图形鉴权框。

## 手动安装（不想用在线脚本时）

1. 下载 `vimoxpc-kali-extension-1.0.3.tar.gz`
2. 校验：`sha256sum vimoxpc-kali-extension-1.0.3.tar.gz`，应为
   `9b2f83cb9793a5656435d54d85e05fe24917f81d2f902803eb998ca7f950597b`
3. 解包安装（包内自带顶层目录 `vimoxpc-kali-extension-1.0.3/`，最后一条命令的 `sudo` 同样不能省）：

```sh
tar xzf vimoxpc-kali-extension-1.0.3.tar.gz
cd vimoxpc-kali-extension-1.0.3
sudo sh install.sh
```

## 目录说明

| 文件 | 用途 |
| --- | --- |
| `install.sh` | 在线一键安装 / 卸载脚本（本文档第一条命令用的就是它） |
| `vimoxpc-kali-extension-1.0.3.tar.gz` | 完整安装包（含守护进程、systemd 单元、deb 目录树、包内 SHA256SUMS） |
| `SHA256SUMS` | 包内文件校验清单 |
| `vimoxpc-kali-extension/` | 安装包内的实际文件树（解包后在 `vimoxpc-kali-extension-1.0.3/` 下出现） |

## 打包成 deb（可选）

包内根目录的 `vimoxpc-kali-extension/` 就是标准 deb 目录树，在 Kali 上执行：

```sh
tar xzf vimoxpc-kali-extension-1.0.3.tar.gz
cd vimoxpc-kali-extension-1.0.3
sudo dpkg-deb --build vimoxpc-kali-extension vimoxpc-kali-extension_1.0.3_amd64.deb
sudo dpkg -i vimoxpc-kali-extension_1.0.3_amd64.deb
```
