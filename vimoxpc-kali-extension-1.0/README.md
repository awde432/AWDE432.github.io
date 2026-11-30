> 版本：1.0.8（条款与主程序口径对齐：明文分发不等于开源授权、删除不存在的隐私政策与注销账号说法；后台无终端时危险命令一律拒绝的说明写清；文档旧包名残留修正）
> 想删掉它？直接跳到第 12 章「卸载与彻底删除」。
> 程序首行已带 `#!/usr/bin/env python3`，前台启动：`sudo vimoxpc_kali_extension`

# vimoxpc_kali_extension

ViMoxPC 的 Kali 通道——装在渗透主机（Kali / Debian）上的守护进程。
Windows 侧的 ViMoxPC 用 IT 命令行 `k <IP>` 连过来，远程跑命令、看输出，
危险动作仍然要有人在 Kali 本机按 y 才放行。

- 版本：1.0.8（条款口径与主程序对齐、文档包名修正；1.0.7 完整版许可协议进包与卸载修正、1.0.6 法律适用范围与境外使用责任、1.0.5 白名单交回本机用户与卸载清理、1.0.2 连接稳定性修复均保留）
- 协议：行分隔 JSON，TLS 1.3（老系统自动退 TLS 1.2）
- 依赖：python3 ≥ 3.6、openssl 命令（自签证书用），**不需要任何第三方 Python 模块**
- 架构：x86_64 / amd64 与 aarch64 / arm64，仅 64 位；32 位系统一律不支持
- 发行版：Debian 10 / Kali 2021.1 / Ubuntu 18.04 及以上，完整门槛见下面第 0 章

---

## 0. 主机环境要求（装之前先对一遍，别拿废铁硬上）

守护进程本身很轻，真正的门槛在系统层：Python 版本、OpenSSL 版本、有没有终端。
下面这张表是全量硬指标，任一条不满足就是装上了也连不通，或者通了一半处处报错。

### 0.1 硬性最低配置

| 项目 | 最低要求 | 推荐 | 不满足会怎样 |
| --- | --- | --- | --- |
| CPU 架构 | x86_64 / amd64，或 aarch64 / arm64（ARMv8-A） | 同上 | 32 位（i386、armhf、armv7l）直接不支持 |
| 处理器 | 任意双核 1.0 GHz 以上 | 2 核 2.0 GHz+ | 单核 AVX 无要求，但低于 1 GHz 的老 Atom、树莓派 1 代延迟明显 |
| 系统内核 | Linux 3.10（x86_64）/ 4.4（aarch64）以上 | 5.x / 6.x | 内核过老时 systemd 与 TLS 都可能异常 |
| 发行版 | Debian 10 (buster) / Kali 2021.1 及以上；Ubuntu 18.04 及以上 | Debian 12 / Kali 2023+ | Debian 9 及更早自带 python3 只有 3.5，不满足 |
| glibc | 2.24 以上 | 2.28 以上 | 太老的系统里 python3 自身就起不来 |
| Python | CPython 3.6 以上（3.6 只能跑 TLS 1.2） | 3.8 及以上 | 低于 3.6 直接语法/API 缺失，跑不起来 |
| OpenSSL | openssl 命令 1.0.2 以上（生成自签证书用） | 1.1.1 及以上 | 无 openssl 又无 cryptography 时无法生成证书 |
| TLS 1.3 | 需 Python 3.7+ 且 OpenSSL 1.1.1+ | 同上 | 不满足时自动降 TLS 1.2，功能不减，仅加密套件等级下降 |
| 内存 | 64 MB 可用 | 256 MB 以上 | 低于 64 MB 时 Python 解释器都可能被 OOM 杀掉 |
| 磁盘 | 20 MB 可用 | 100 MB 以上 | 程序本体仅约 40 KB，主要留给日志与包缓存 |
| 监听端口 | 空闲的 TCP 7443（可用 `--port` 改） | 同上 | 端口被占用则 bind 失败，启动即退出 |
| 终端 | 前台模式需真实 tty（物理终端或 ssh 均可） | 物理终端 | systemd 后台无 tty，危险命令一律被拒绝 |
| 权限 | 安装需 root 或 sudo | root | 非 root 运行会退到 ~/.config，且无法监听特权配置 |
| init 系统 | systemd / sysvinit / openrc 皆可 | systemd | 无 systemd 时只能前台运行，无法开机自启 |
| 网络 | 与 ViMoxPC 客户端双向可达（TCP 7443） | 同网段直连 | 中间设备阻断则一直握手超时 |

### 0.2 明确不支持的环境

- **32 位系统**：i386、armhf、armv7l 一律不支持，本包只做 64 位。
- **极简容器镜像**：Alpine 这类 musl + busybox 系统没有 apt、没有 glibc，`install.sh` 里的依赖检查全部失效，请自行准备 python3 与 openssl 后用前台方式跑。
- **WSL 第一代**：无 systemd、终端语义不完整，按键放行不可靠。
- **Android / Termux**：架构虽是 aarch64 但无 systemd、无 /etc 写入权限，不在支持范围内。
- **无 openssl 且无 python3-cryptography 的系统**：起得来但生成不了证书，客户端永远连不上。

### 0.3 一分钟自检（在目标机上跑，全绿才算够格）

```sh
uname -m
python3 -c 'import sys; print("python", sys.version.split()[0])'
python3 -c 'import ssl; print("tls", ssl.OPENSSL_VERSION, "tls13:", ssl.HAS_TLSv1_3)'
openssl version
free -m | awk 'NR==2{print "可用内存 MB:", $7}'
df -h /usr | tail -1
ss -tlnp 2>/dev/null | grep 7443 || echo "7443 空闲"
tty && echo "有终端"
```

判读标准：

- `uname -m` 输出必须是 `x86_64` 或 `aarch64`，出现 `i686`、`armv7l` 就到此为止。
- `python` 行版本号 ≥ 3.6；`tls` 行里 `tls13: True` 表示能用 TLS 1.3，`False` 说明会退到 1.2。
- `openssl version` 必须能打印版本，报 command not found 就先 `sudo apt install -y openssl`。
- 可用内存低于 64 MB、`/usr` 剩余低于 20 MB 的机器不要再往下折腾。
- 最后一行 `有终端` 是前台按键放行的前提，只有后台 systemd 则永远只能跑只读命令。

### 0.4 老机器上的典型坑

| 现象 | 真正原因 | 处理 |
| --- | --- | --- |
| `SyntaxError` 或 `AttributeError: TLSVersion` | python3 太老（3.5 及以下） | 升级 python3 到 3.6+ 再装 |
| 启动就退出，日志写 `Address already in use` | 7443 被占用或已有一个实例在跑 | `ps -ef \| grep vimoxpc` 查进程，或 `--port 7444` 换端口 |
| 客户端一直超时 | 防火墙 / 云安全组没放通 7443 | 放通 TCP 7443，`--bind` 指定网卡地址 |
| 后台服务里什么命令都执行不了 | systemd 无 tty，高危命令 fail-closed | 改前台 `sudo vimoxpc_kali_extension` 运行 |
| 内存不足被内核杀掉 | 主机可用内存低于 64 MB | 关掉其他服务，或换机器 |
| 证书生成失败 | 没有 openssl，也没有 cryptography | `sudo apt install -y openssl` 后重启服务 |

---

## 1. 安装

装之前先过一遍第 0 章，Python 版本或架构不对的话，下面哪种方式都白费。

### 方式一：一键脚本（推荐，联网环境一条命令）

```sh
curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
```

脚本自己会多源回退下载安装包、核对整包 SHA256、解包并调用包内 `install.sh`。
没有 curl 的机器用 `wget -qO- <同一地址> | sudo sh`。卸载加 `--uninstall`。

### 方式二：本地包直装（离线 / 已经拷进虚拟机）

```sh
tar xzf vimoxpc-kali-extension-1.0.8.tar.gz
cd vimoxpc-kali-extension-1.0
sudo sh install.sh
```

卸载：在包目录执行 `sudo sh install.sh --uninstall`，程序、systemd 单元、文档、配置与证书一起清掉（详见第 12 章）。

### 方式三：deb 包

仓库不直接分发 deb，需要的话自己打：解压后在包的上级目录执行

```sh
dpkg-deb --build --root-owner-group vimoxpc-kali-extension vimoxpc-kali-extension_1.0.8_amd64.deb
sudo dpkg -i vimoxpc-kali-extension_1.0.8_amd64.deb
```

`DEBIAN/` 目录、systemd 单元、文档都已经按 deb 结构摆好，`--root-owner-group` 保证归属 root。

---

## 2. 启动

### 前台（推荐）

```sh
sudo vimoxpc_kali_extension
```

首次启动会自动生成自签证书（`server.crt` / `server.key`），并打印一段
带证书指纹的横幅。**前台运行才有终端能按键**，危险命令才放得过去。

v1.0.1 起，前台窗口会一路告诉你"现在卡在谁身上"：

| 屏幕出现 | 含义 |
| --- | --- |
| `有设备连进来了：x.x.x.x —— 正在握手…` | 网络通了，正在做 TLS 握手 |
| `x.x.x.x 连上但握手失败…` | 端口填错或客户端版本过老，这次连接已丢弃 |
| `客户端已接入 x.x.x.x，现在等它发命令` | 握手成功，球在客户端那边 |
| `待机中：客户端 x.x.x.x 已接入但还没发命令…` | 你按 y/n 不会有任何反应，因为还没有待确认的请求 |
| `现在没有任何待确认的请求，你按的「y」不生效` | 你按早了，这次按键被丢弃，不会顺延到下一次 |
| `客户端连上 60 秒了却一条命令都没发` | 客户端那侧卡住了（没敲命令 / 敲在别的窗口 / 顺序搞反） |
| `会话结束：x.x.x.x` | 客户端断开或被 `k off` |

常用参数：

```sh
sudo vimoxpc_kali_extension --port 7444          # 换端口（默认 7443）
sudo vimoxpc_kali_extension --bind 127.0.0.1     # 只许本机连
sudo vimoxpc_kali_extension --confirm-mode never # 高危一律拒，只跑只读
sudo vimoxpc_kali_extension --print-config       # 看当前生效配置与证书路径
```

参数会被写回配置文件；只想临时生效加 `--no-config-save`。

### 后台（systemd）

```sh
sudo systemctl enable --now vimoxpc-kali-extension
```

注意：后台没有终端，**按键放行这条路断了**，所有需要确认的命令会被直接拒绝
（返回 code 126）。后台模式适合"只让它跑 nmap/ls/cat 这类只读活"。

---

## 3. 在 ViMoxPC 客户端连接

IT 命令行里：

| 命令 | 作用 |
| --- | --- |
| `k 192.168.1.50` | 连过去（默认 7443），首次会显示证书指纹让你确认（TOFU） |
| `k 192.168.1.50:7444` | 指定端口 |
| `k` | 断线后重连 |
| `k 1` / `k 2` | 切换普通档 / root 档（2 档要 Kali 本机按 y，有时限） |
| `k st` | 看通道状态（连接、档位、指纹、剩余时限） |
| `k off` | 断开 |
| `k ?` | 通道帮助 |
| `x` | 撤回正在等确认的那一条 |

连上之后，命令行里输入的东西就直接在 Kali 上以 bash 执行。

---

## 4. 配置

路径：`/etc/vimoxpc_kali_extension/config.json`（普通用户无权限时退到
`~/.config/vimoxpc_kali_extension/config.json`）。证书同目录。

| 键 | 默认 | 说明 |
| --- | --- | --- |
| `bind` | `0.0.0.0` | 监听地址，只给本机用就填 `127.0.0.1` |
| `port` | `7443` | 监听端口 |
| `confirm_mode` | `risk` | `risk`=只问动手的；`always`=每条都问；`never`=高危直接拒 |
| `confirm_seconds` | `40` | 等本机按键的秒数，到点算拒绝 |
| `perm_ttl` | `600` | root 档有效期（秒），到点自动掉回普通档 |
| `max_runtime` | `300` | 单条命令最长跑多久，超时 SIGKILL |
| `allow_remote_root` | `true` | 是否允许非 127.x 的地址申请 root 档（仍要本机按 y） |
| `log_level` | `INFO` | 日志级别 |

---

## 5. 哪些命令免确认、哪些必须确认

**免确认（`risk` 模式，只读直通）**：`ls cat head tail pwd id whoami uname df du
free uptime date which whereis file stat wc ps ss netstat ip ifconfig lsblk lscpu
lsusb lspci env printenv echo grep who w last history hostname arch`，以及扫描类
`nmap masscan whois dig host nslookup searchsploit whatweb gobuster ffuf dirb nikto
wpscan enum4linux`。

**一律要本机按 y（`never` 模式下则直接拒绝）**：`rm` 到系统目录、`dd of=/dev/*`、
`mkfs/wipefs/shred/fdisk/parted`、`shutdown/reboot`、`passwd/useradd/userdel`、
`iptables -F`、`ufw disable`、`crontab -r`、`insmod/rmmod`、`chattr`、
`curl ... | sh`、fork 炸弹等 34 类模式。

**root 档**：`k 2` 之后命令用 `sudo -n bash -c` 跑；机器没配 sudo 免密又没以
root 启动守护进程时，会明确告诉你"提不上去"。

---

## 6. 协议速查（自己写对接时用）

一行一条 JSON，`t` 是类型。

客户端 → 服务端：`hello`(proto)、`grant`(perm)、`exec`(id, cmd)、`cancel`(pid)、`bye`
服务端 → 客户端：`pin`(fp)、`welcome`(os/user/perm_max/daemon)、`out`(data)、
`exit`(code, id)、`confirm`(pid, kind, seconds, cmd/why)、`state`(allow/deny/timeout/cancel)、`err`(msg)

- 高危命令：`confirm` → 本机 y 则 `state allow` 再 `out/exit 0`；否则 `state deny` + `exit 126`
- 超时：`state timeout` + `exit 126`
- 输出是流式的，`exit` 一定是最后一条
- 排队上限 20 条，命令长度上限 8000 字符

---

## 7. 排错

| 现象 | 原因 / 处理 |
| --- | --- |
| `端口 7443 已被占用` | 已在跑一个实例，或换端口：`--port 7444`，客户端 `k IP:7444` |
| `本机没有 openssl` | `sudo apt install -y openssl` 后重启 |
| 客户端报 TLS 握手失败 | 检查端口/防火墙；太老的系统只有 TLS 1.2，看守护进程日志里的降级提示 |
| 命令全被拒、日志有"没有终端" | 后台跑的，改成前台 `sudo vimoxpc_kali_extension` |
| root 档提不上去 | 用 root 启动守护进程，或给 sudo 免密 |
| 指纹对不上 | 证书重新生成过，客户端里清掉旧指纹重连 |
| 按了 y 或 n 但完全没反应 | 命令根本还没从客户端发过来。看窗口有没有"待机中"或"没有待确认的请求"；先在客户端 `k <IP>` 连上，再敲命令 |
| 一直等不到 y/n 提示 | 同上；另外确认客户端连的是本机 IP 与本端口（`k IP:端口`） |
| 敲了命令客户端没动静 | 顺序搞反了：没连上时敲的内容不会发到本机，先 `k <IP>` 看到连上再敲命令 |
| 报 `200-sudo: 未找到命令` 之类 | 复制命令时把提示符一起复制了，见第 9 节 |
| 报 `xxxxx: 未找到命令`，命令看着没错 | 程序名是 `vimoxpc_kali_extension`（v-i-m-o-x-p-c），常见误写 `vimoxp_Kali_extension` |
| 按 Ctrl-C 之后程序没了 | Ctrl-C 是退出程序，不是拒绝当前命令；重新前台启动即可 |
| 按 Ctrl-Z 后程序像死了 | 被挂起到后台了，输入 `fg` 回车恢复 |

防火墙要放行端口（例）：`sudo ufw allow 7443/tcp`

---

## 8. 安全说明

- 自签证书 + TOFU：客户端第一次连会记指纹，之后指纹变了会警告
- 危险动作的最终决定权在**坐在 Kali 前面的人**，不在远端
- root 档有时限（`perm_ttl`，默认 10 分钟），过期自动回落
- 后台模式默认最保守：需要确认的一律拒绝
- 不要把 `bind` 开到公网；真需要远连就走已有隧道

---

## 8.1 命令白名单：决定权在 Kali 本机用户

前面第 5 节是「厂商预置的规则」，这一节是「你自己的规则」。两者同时生效，取更严的那个。

**为什么单独做一份**：远程能连上，不等于远程能决定这台机器能干什么。白名单的所有权在本机：

- 名单文件：`/etc/vimoxpc_kali_extension/allowlist.json`，由你以 root 维护
- 协议里**没有任何指令**可以改这份名单。远端（ViMoxPC 客户端等上游控制端）发消息只能被名单约束，改不了名单本身
- 名单文件属主不是 root、或 group/other 可写时，程序判定它**不可信**，按拒绝处理（防别人偷偷改）
- `bash`、`sh`、`python`、`sudo`、`find`、`awk`、`sed`、`nc`、`ssh` 这类解释器/包装器，**写进名单也不直通**——否则一条 `bash -c "..."` 就绕开了全部限制

**三个开关级别**（`allowlist_mode`）：

| 策略 | 名单外的命令 | 适用 |
| --- | --- | --- |
| `off` | 不参与判定（只有第 5 节的高危拦截） | 默认，装了不影响原有习惯 |
| `deny` | 直接拒绝，连 y/n 都不问 | 想要一台"只准跑这几样"的靶机 |
| `confirm` | 仍可跑，但必须你在本机按 y | 想留活口又不放心全放开 |

**怎么用**（都需要 root）：

```bash
sudo vimoxpc_kali_extension --allowlist-add ls
sudo vimoxpc_kali_extension --allowlist-add nmap
sudo vimoxpc_kali_extension --allowlist-add 're:^curl\s+-sS\s+https://'   # re: 前缀=整条命令正则
sudo vimoxpc_kali_extension --allowlist-mode deny      # 生效
sudo vimoxpc_kali_extension --allowlist-list           # 看当前名单与策略
sudo vimoxpc_kali_extension --allowlist-del nmap       # 移出
sudo vimoxpc_kali_extension --allowlist-clear          # 清空（清空即等于不启用）
```

改完重启守护进程生效：`systemctl restart vimoxpc-kali-extension`，或前台重开。

**判定粒度说明**：一条命令里有 `;` `&&` `||` `|` 拼接时，每一段的首个程序都要命中名单才算通过。例如名单里只有 `ls`，`ls -l | grep x` 会被拒，因为 `grep` 不在名单里。

**授权粒度也在你手里**：`confirm_mode`（`risk`/`always`/`never`）、`confirm_seconds`、`perm_ttl`、`allow_remote_root` 同样只在本机配置，远端改不了。

---

---

## 9. 经典故障：从网页/聊天里复制命令，把「提示符」一起复制进去了

**现象**（真实案例，一字未改）：

```
(user1@user1)-[~]- 200-sudo vimoxp_Kali_extension --print-config ~
```

粘进 Kali 终端回车，报：

```
200-sudo：未找到命令
```

**原因**：粘进去的不是命令，是别人终端屏幕上的一整行。拆开看：

| 片段 | 它是什么 | 该不该复制 |
| --- | --- | --- |
| `(user1@user1)-[~]-` | 对方终端的提示符 | 不要 |
| `200-` | 对方 shell 的历史命令序号 | 不要 |
| `~` | 提示符里代表"家目录"的占位符，不是命令的一部分 | 不要 |
| `sudo vimoxpc_kali_extension --print-config` | 真正的命令 | 要 |

实际还会混进来的东西：`$`（普通用户提示符）、`#`（root 提示符）、
`kali@kali:~/桌面$`、全角括号 `（）`、中文引号 `“”`、行尾的 `^[[` 控制字符、
网页复制产生的零宽字符、`200-`这类行号。

**正确做法**：

1. 只从 `sudo`（或 `vimoxpc_kali_extension`）开始选，到最后一个参数结束，前后多一个字符都别带；
2. 粘进终端后**先别回车**，肉眼过一遍首尾：前面没有数字、后面没有 `~`；
3. 拿不准就直接手敲，命令很短：

   ```sh
   sudo vimoxpc_kali_extension
   ```

4. 顺手对一下版本，输出对得上就说明命令本身没问题：

   ```sh
   sudo vimoxpc_kali_extension --version      # 应显示 vimoxpc_Kali_extension 1.0.8
   ```

**顺带一个高频误抄**：程序名是 `vimoxpc_kali_extension` —— v、i、m、o、x、p、c，
少写一个 `c`、或把 `Kali_extension` 大小写写错，都会是"未找到命令"，
跟复制带提示符的报错长得一模一样，别混在一起排查。

---

## 10. 「明明按了 y 却没反应」——不是卡死，是命令还没到

`y/n` 提示**只在远端真的发来一条需要确认的命令时才出现**。没有提示时按 y/n，
程序以前什么都不说，看着就像死机；v1.0.1 起会明确讲清楚：

- `待机中：客户端 192.168.1.7 已接入但还没发命令；在客户端敲命令后本机才会跳出 y/n。`
  —— 球在客户端那边，去客户端敲命令，别在本机乱按。
- `现在没有任何待确认的请求，你按的「y」不生效。`
  —— 你按早了，这个 y 已经被扔掉，**不会顺延到下一次确认**（安全上这是故意的：
  提前按键不能预支放行）。
- `客户端连上 60 秒了却一条命令都没发——卡在客户端那边，不是本机的问题。`
  —— 客户端要么没敲命令，要么敲在没连上的窗口里。

另外这几种"按了没反应"也一并说清楚：

| 情况 | 实际行为 |
| --- | --- |
| 按 `Y` / `N`（大写） | 一样认 |
| 直接按回车 | 视为**拒绝**，不是确认 |
| 按了 y/n/回车 以外的键 | v1.0.1 起会提示"只认 y/n"，并且**不当作拒绝**，继续等剩余秒数 |
| 等确认期间又敲了一条命令 | 自动排队（最多 20 条），确认结束后自动续发，不会丢 |
| 等确认期间想撤回 | 在客户端敲 `x` |
| 40 秒没按 | 按拒绝处理，客户端收到 `state timeout` + `exit 126` |

---

## 11. 反人类操作清单（都有人兜底，但先看一眼省时间）

| 你会做的骚操作 | 会发生什么 | 正确姿势 |
| --- | --- | --- |
| 先敲命令、再敲 `k <IP>`（顺序搞反） | 没连上时敲的内容不会发到本机，只在客户端本地晃一下 | 先 `k <IP>` 连上，看到连上提示，再敲命令 |
| 没连上就在 Kali 前台等 y/n | 永远等不到，键盘按穿也没用 | 先连上，再看待机提示 |
| 客户端 `k` 之后直接输 `1` / `2` | 那是切权限档，不是执行命令 `1` / `2` | 切档用 `k 1`、`k 2`；命令要带完整命令行 |
| 改了 `--port` 没告诉客户端 | 客户端连 7443 连不上，本机看到"有设备连进来"后握手失败 | 客户端写 `k <IP>:<端口>` |
| 两个终端各起一个守护进程 | 后起的报"端口已被占用"，直接退出 | 同时只留一个；换端口或先杀旧的 |
| 在后台 `systemctl` 里等按键 | 后台没有终端，按键这条路断了，高危命令直接拒（126） | 需要按键放行就前台跑 |
| 前台按 Ctrl-C | 退出整个程序（不是拒绝当前这一条） | 想拒绝当前命令就按 `n` |
| 前台按 Ctrl-Z | 程序被挂起，窗口像死了 | 输入 `fg` 回车恢复 |
| SSH 进 Kali 起程序，然后断开 SSH | 程序随 SIGHUP 一起没了 | 用 `tmux` / `screen`，或干脆走 `systemctl` 后台档 |
| 手打 `vimoxp_Kali_extension` | 未找到命令（少个 c） | `vimoxpc_kali_extension` |
| 看到 y/n 就猛按 y 想"先放行着" | 一次 y 只放行当前这一条，不会连续放行 | 每条单独确认，这是设计如此 |
| 拿 root 跑到一半去泡茶 | root 档 600 秒后自动掉回普通档 | 回来重新 `k 2` |

---

## 12. 卸载与彻底删除（装错了、不想用了、要换机器，全看这一章）

先看一眼它是不是还在跑：`systemctl status vimoxpc-kali-extension`。

### 12.1 用安装脚本卸载（推荐，一条命令清干净）

进入解压出来的包目录（和安装时同一个目录）：

```sh
sudo sh install.sh --uninstall
```

它会依次做：停服务 → 禁用开机自启 → 删 `/usr/bin/vimoxpc_kali_extension` 与旧名软链 `/usr/bin/vimoxpc_Kali_extension` → 删 `/lib/systemd/system/vimoxpc-kali-extension.service` 并 `daemon-reload` → 删 `/usr/share/doc/vimoxpc-kali-extension/` → 删配置与证书 `/etc/vimoxpc_kali_extension` → 删各用户目录下的 `~/.config/vimoxpc_kali_extension`。

### 12.2 手动删（包里文件已删、只想清干净时照这条走）

```sh
sudo systemctl stop vimoxpc-kali-extension
sudo systemctl disable vimoxpc-kali-extension
sudo rm -f /lib/systemd/system/vimoxpc-kali-extension.service
sudo rm -f /usr/bin/vimoxpc_kali_extension /usr/bin/vimoxpc_Kali_extension
sudo rm -rf /usr/share/doc/vimoxpc-kali-extension
sudo rm -rf /etc/vimoxpc_kali_extension
sudo rm -rf /root/.config/vimoxpc_kali_extension
sudo rm -rf /home/*/.config/vimoxpc_kali_extension
sudo systemctl daemon-reload
```

### 12.3 只删证书（连接指纹对不上、或被控端换了机器）

```sh
sudo systemctl stop vimoxpc-kali-extension
sudo rm -rf /etc/vimoxpc_kali_extension
sudo vimoxpc_kali_extension
```

重启后会重新生成自签证书，ViMoxPC 端首次连接会再弹一次指纹确认，确认一次即可。

### 12.4 卸完自查

```sh
command -v vimoxpc_kali_extension || echo "程序已删除"
ls /etc/vimoxpc_kali_extension 2>/dev/null || echo "配置与证书已删除"
systemctl status vimoxpc-kali-extension 2>&1 | head -3
```

最后一条出现 `could not be found` 或 `not-found`，说明服务单元已经清掉了。

本扩展包没有防卸载机制，也不留后台进程；卸载后若发现还有残留，就是上面列出的那几处路径，手动删掉即可。

## 兼容性说明（v1.0.1，适配所有 64 位 Kali/Debian 系）

- 架构：仅 amd64 打包；脚本本身无架构相关代码，其他 64 位架构拷 usr/bin 里的脚本直接跑也可用。
- 系统：Kali / Debian / Ubuntu 系，Python 3.6+，纯标准库，不装第三方 Python 包。
- TLS：优先 TLS 1.3；对端不支持时自动降到 TLS 1.2（老 OpenSSL 的发行版也能连）。
- 证书：优先调用 openssl 生成自签（3650 天）；机器没 openssl 时自动用 cryptography 兜底；两者都没有才报错。
- 路径：优先 /etc/vimoxpc_kali_extension，无写权限回退 ~/.config/vimoxpc_kali_extension（非 root 也能跑）。
- 权限档：非 root 运行 perm_max 自动降为 1，root 档直接拒绝。
- 端口：默认 7443，被占用时报错并提示用 --port 换端口。
- 确认机制：前台有 tty 才等 y/n（默认 40 秒）；后台无 tty 一律 deny（fail-closed）。
- 交互提示（v1.0.1 新增）：连接/握手/会话建立/断开/待机/按键无效/60 秒无指令都有明确文字提示；
  空闲输入直接丢弃，不会积压成"预授权"。
- 短参数：`-b` = `--bind`，`-p` = `--port`，`-m` = `--confirm-mode`，`-s` = `--confirm-seconds`。

## 怎么装进自己的 Kali 虚拟机（三步）

### 第 1 步：把 tar.gz 弄进 Kali（选一种）

| 方式 | 做法 |
|---|---|
| 拖拽 | 直接在 VMware 窗口把 tar.gz 拖进 Kali 桌面（需 open-vm-tools-desktop，桌面版一般自带） |
| 共享文件夹 | VM 设置 → 选项 → 共享文件夹 → 添加 Windows 目录；Kali 里执行 `sudo mount -t fuse.vmhgfs-fuse .host:/ /mnt/hgfs -o allow_other`，文件在 `/mnt/hgfs/共享名/` |
| scp | Windows 终端：`scp vimoxpc-kali-extension-1.0.8.tar.gz kali@虚拟机IP:/tmp/` |
| 临时 HTTP | Windows 在该目录执行 `python -m http.server 8000`；Kali 执行 `wget http://Windows的IP:8000/vimoxpc-kali-extension-1.0.8.tar.gz -O /tmp/vimoxpc-kali-extension-1.0.8.tar.gz` |

### 第 2 步：三条命令装完

```bash
cd /tmp
tar -xzf vimoxpc-kali-extension-1.0.8.tar.gz
cd vimoxpc-kali-extension-1.0 && sudo sh install.sh
```

`install.sh` 会自动：核对包内文件 SHA256（坏了直接停，不装半成品）→ 装主程序到 /usr/bin → 装 systemd 单元 → 装文档；缺 python3 / openssl 会提示你补。

### 第 3 步：起服务并连上

```bash
sudo vimoxpc_kali_extension --bind 0.0.0.0 --port 7443
```

ViMoxPC 侧 `k 虚拟机IP` 连接，首次确认证书指纹。要后台常驻就 `sudo systemctl enable --now vimoxpc-kali-extension`，但**后台没有终端，所有高危命令会被自动拒绝**，调试期建议前台跑。

### 只想核对完整性？

```bash
cd vimoxpc-kali-extension-1.0 && sha256sum -c SHA256SUMS
```

整包校验（下载后立刻核对，不用解压）：`sha256sum vimoxpc-kali-extension-1.0.8.tar.gz` 与发布页给出的值比对即可。

---

## v1.0.2 修了什么（连接稳定性）

| 现象 | 原因 | 1.0.2 的处理 |
| --- | --- | --- |
| 客户端动不动就断，报 `The read operation timed out` | 客户端把 8 秒读超时当成断线，本机只要 8 秒没数据就断 | 空闲改为心跳保活：本机每 10 秒发一次 `hb`，客户端 90 秒完全收不到数据才判死链 |
| 刚连上就瞬间断 | 客户端重连时旧会话没关，新旧会话抢同一把作业锁 | 新连接进来先彻底关闭旧会话，由新会话接管 |
| 命令执行了但看不到输出/报错 | 输出用阻塞 `read(n)`，不足 48KB 就一直压在管道里 | 改成 `os.read` 逐块推送，输出与报错实时到客户端 |

---

## v1.0.5 改了什么（白名单交回本机用户）

- 新增命令白名单：`allowlist.json` + `--allowlist-add/del/list/clear` + `--allowlist-mode off|deny|confirm`
- 白名单只认本机 root 维护的文件，协议层不提供任何远程修改入口；文件属主/权限异常一律视为不可信
- 解释器与包装器（`bash`/`sh`/`python`/`sudo`/`find`/`awk`/`sed`/`nc`/`ssh` 等）写进名单也不直通
- 启动横幅多一行：当前白名单条数、文件路径与策略，一眼看清是否真的启用了
- `SHA256SUMS` 改为 `sha256sum -c` 能真正校验的标准格式（旧格式是 BSD 括号式，`sha256sum -c` 一直静默跳过）

## v1.0.5 改了什么（卸载更干净 + 环境门槛写清）

- 卸载命令 `sudo sh install.sh --uninstall`，会停服务、禁用开机自启，再删程序、unit、文档、配置与证书
  现在会**一并删除配置与证书**：
  - `/etc/vimoxpc_kali_extension/`（config.json 与自签证书、私钥）
  - `/root/.config/vimoxpc_kali_extension/` 以及各普通用户家目录下的
    `~/.config/vimoxpc_kali_extension/`（非 root 运行时的回退目录）
- 想留配置重装复用，就别用卸载命令，改手动删程序三件套（见上文手动卸载步骤）。
- **注意**：证书被删后，重新安装会生成全新自签证书，ViMoxPC 端首次连接时的指纹确认提示
  会重新出现，确认一次即可。
- 源码与脚本内部注释全部清空，只保留 shebang 与代码本身，不再有说明性文字混在实现里。
- 新增第 0 章「主机环境要求」：硬件下限、发行版下限、Python / OpenSSL 版本线、端口与终端
  前提、不支持的环境清单、一分钟自检命令、老机器典型坑对照表，装之前先对一遍。

---

## v1.0.8 改了什么（条款与主程序对齐，用法一点没变）

- 包内《专项条款》和主程序（vimox_main_nc.py）的条款口径对齐，不再出现两边互相矛盾的说法
- 明确“本包以明文 Python 分发”不等于开源授权：你可以打开读、可以自己审计，但不等于可以改个名再分发或二次销售
- 删掉两处根本不存在的引用：本扩展包没有《隐私政策》，也没有账号体系，所以不再提“注销账号”
- 后台 systemd 模式没有终端，需要本机按 y 的危险命令一律拒绝——这是设计不是 bug；要放行就前台跑 `sudo vimoxpc_kali_extension`
- root 档（perm=2）有时限，默认 600 秒，到点自动降权，要用得在本机重新按 y
- 文档里残留的旧包名（1.0.6）全部换成当前包名，照抄命令不会再出现“文件不存在”

---
