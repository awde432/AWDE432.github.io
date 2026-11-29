---
AIGC:
    Label: "1"
    ContentProducer: 001191440300708461136T1XGW3
    ProduceID: 7704eacd33856f435c6c9daab56667e8_4f71ea3eebc911f1961f525400f8a581
    ReservedCode1: lrkodOBf68NrbejhqxiEM3gd2tcjuLYr33LoQFSAxsz5Q5X4YDQUtugCA/8/E0j9cL1tVY2DF5op+Qht8IyAKkL/6Y6y5qfo+IQUdC5REc6S1mvqDF+DfE5RYijAMH4/Rux+3N+xA7CxTJXeEr9F9YDi8wUyZDOHvpOIX9LJw1rH2IrdoA8MG0TOZT0=
    ContentPropagator: 001191440300708461136T1XGW3
    PropagateID: 7704eacd33856f435c6c9daab56667e8_4f71ea3eebc911f1961f525400f8a581
    ReservedCode2: lrkodOBf68NrbejhqxiEM3gd2tcjuLYr33LoQFSAxsz5Q5X4YDQUtugCA/8/E0j9cL1tVY2DF5op+Qht8IyAKkL/6Y6y5qfo+IQUdC5REc6S1mvqDF+DfE5RYijAMH4/Rux+3N+xA7CxTJXeEr9F9YDi8wUyZDOHvpOIX9LJw1rH2IrdoA8MG0TOZT0=
---

> [!CAUTION]
> # 1.2.0 版本未上架，本扩展包仅供开发者测试
> **普通用户下载了也没用。** 请等到 ViMoxPC 1.2.0 正式上架后再安装本扩展包。
> 当前对外正式版本仍是 1.0.1，本目录为内部开发测试产物，不提供使用支持，也不保证与 1.0.1 客户端兼容。
> 正式版发布前，请勿下载、请勿安装、请勿分发。

# ViMoxPC Kali 扩展包 v1.0（开发者测试版，禁止对外使用）

ViMoxPC 在 Kali 上的配套守护进程。装好后，ViMoxPC 客户端在 IT 命令行里输入 `k <Kali的IP>` 即可连上来执行命令。

支持：所有 64 位 Kali / Debian 系（x86_64 / aarch64）。不需要额外安装任何 Python 第三方库。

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

```sh
bash <(curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh) --uninstall
```

配置与证书保留在 `/etc/vimoxpc_kali_extension`，要彻底清除再执行 `sudo rm -rf /etc/vimoxpc_kali_extension`。

## 手动安装（不想用在线脚本时）

1. 下载 `vimoxpc-kali-extension-1.0.tar.gz`
2. 校验：`sha256sum vimoxpc-kali-extension-1.0.tar.gz`，应为
   `916a014911ad79b2f4aae4deeb41c72a1e5b32caa3f51a6fcd5904a94b6560cc`
3. 解包安装：

```sh
tar -xzf vimoxpc-kali-extension-1.0.tar.gz
cd vimoxpc-kali-extension-1.0
sudo sh install.sh
```

## 目录说明

| 文件 | 用途 |
| --- | --- |
| `install.sh` | 在线一键安装 / 卸载脚本（本文档第一条命令用的就是它） |
| `vimoxpc-kali-extension-1.0.tar.gz` | 完整安装包（含守护进程、systemd 单元、deb 打包脚本、SHA256SUMS） |
| `SHA256SUMS` | 安装包校验值 |

## 打包成 deb（可选）

包内已带 deb 目录树与 `pack-deb.sh`，在 Kali 上执行：

```sh
tar -xzf vimoxpc-kali-extension-1.0.tar.gz
cd vimoxpc-kali-extension-1.0
sudo sh pack-deb.sh
```

生成的 deb 可用 `sudo dpkg -i` 安装。
*（内容由AI生成，仅供参考）*
