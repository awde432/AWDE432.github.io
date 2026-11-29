> [!CAUTION]
> # ViMoxPC 1.2.0 未上架，本扩展包仅供开发者测试
> **普通用户下载了也没用。** 请等到 ViMoxPC 1.2.0 正式上架后再安装本扩展包。
> 当前对外正式版本仍是 1.0.1，本目录为内部开发测试产物，不提供使用支持，也不保证与 1.0.1 客户端兼容。
> 正式版发布前，请勿下载、请勿安装、请勿分发。

# ViMoxPC Kali 扩展包 v1.0.3（开发者测试版，禁止对外使用）

ViMoxPC 在 Kali 上的配套守护进程。装好后，ViMoxPC 客户端在 IT 命令行里输入 `k <Kali的IP>` 即可连上来执行命令。

支持：所有 64 位 Kali / Debian 系（x86_64 / aarch64）。不需要额外安装任何 Python 第三方库。

## 1.0.3 修了什么（卸载更干净）
- 卸载命令会连配置与证书一起清：`/etc/vimoxpc_kali_extension/`、`/root/.config/vimoxpc_kali_extension/`、各普通用户 `~/.config/vimoxpc_kali_extension/`（非 root 运行的回退目录）。
- 在线脚本卸载、`sudo vimoxpc-kali-uninstall`、包内 `install.sh --uninstall` 三条路径行为一致。
- 卸载权限行为保持 1.0.2：非 root 直接提示正确 sudo 写法，不再触发图形鉴权弹窗。
- 注意：证书删掉后重装会生成新证书，ViMoxPC 端首次连接需重新确认一次指纹。

## 1.0.2 修了什么

- 服务端推送改为 `os.read` 分块读取（4 处），大输出不再一次性塞进内存，也不再因单次读取上限截断。
- 接管新连接前先关闭旧会话（3 处），避免残留会话占住通道导致后续连接无响应。

## 一条命令安装

在 Kali 终端里粘贴下面这一行，回车，按提示输入密码即可：

```sh
curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
```

没有 curl 的机器用 wget：

```sh
wget -qO- https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
```

脚本会自动完成：下载安装包 → SHA256 校验 → 解包 → 安装到 `/usr/bin/vimoxpc_Kali_extension`。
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

也可以用在线脚本卸载（注意前面必须带 `sudo`，不带会因权限不足失败）：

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

> 提示：装和删系统文件都必须 root，请直接用 `sudo`，不要依赖桌面弹出的图形鉴权框——那个框要求的是管理员身份，密码正确也会被判权限不够。

## 手动安装（不想用在线脚本时）

1. 下载 `vimoxpc-kali-extension-1.0.3.tar.gz`
2. 校验：`sha256sum vimoxpc-kali-extension-1.0.3.tar.gz`，应为
   `9b2f83cb9793a5656435d54d85e05fe24917f81d2f902803eb998ca7f950597b`
3. 解包安装（包内自带顶层目录 `vimoxpc-kali-extension-1.0.3/`）：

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
