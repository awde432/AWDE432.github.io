#!/bin/sh
# ============================================================
# ViMoxPC Kali 扩展包 一键在线安装脚本（v1.0）
# 支持环境：所有 64 位 Kali / Debian 系（x86_64 / aarch64）
#
# 客户只需在 Kali 终端粘贴一条命令：
#   curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
#
# 没有 curl 就用 wget：
#   wget -qO- https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh | sudo sh
#
# 卸载：
#   bash <(curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/install.sh) --uninstall
# ============================================================
set -e

NAME="vimoxpc-kali-extension-1.0"
PKG="$NAME.tar.gz"
PKG_SHA256="d05691e2667e25cbd5cdb6a26ed9ed667d552874bf46f67387b4c3e526eaeae0"

# 下载源：依次尝试，前面失败自动换下一个
SITE1="https://awde432.github.io/$NAME"
SITE2="https://raw.githubusercontent.com/awde432/AWDE432.github.io/main/$NAME"
SITE3="https://cdn.jsdelivr.net/gh/awde432/AWDE432.github.io@main/$NAME"

say() { echo "[ViMoxPC] $*"; }
die() { echo "[ViMoxPC] 错误：$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

[ "$(id -u)" = "0" ] || die "需要 root 权限，请用：curl -fsSL <本脚本地址> | sudo sh"

# ---------- 卸载 ----------
if [ "$1" = "--uninstall" ] || [ "$1" = "-u" ]; then
    say "开始卸载 ViMoxPC Kali 扩展包 ..."
    if have systemctl; then
        systemctl stop vimoxpc-kali-extension 2>/dev/null || true
        systemctl disable vimoxpc-kali-extension 2>/dev/null || true
    fi
    rm -f /usr/bin/vimoxpc_Kali_extension
    rm -f /lib/systemd/system/vimoxpc-kali-extension.service
    rm -rf /usr/share/doc/vimoxpc-kali-extension
    have systemctl && systemctl daemon-reload 2>/dev/null || true
    say "已卸载。配置与证书仍保留在 /etc/vimoxpc_kali_extension"
    say "如需一并清除：sudo rm -rf /etc/vimoxpc_kali_extension ~/.config/vimoxpc_kali_extension"
    exit 0
fi

# ---------- 强制警示（1.2.0 未上架） ----------
warn_red() { printf '\033[1;31m%s\033[0m\n' "$*"; }
warn_red "############################################################"
warn_red "#                                                          #"
warn_red "#   警告：ViMoxPC 1.2.0 版本尚未上架                       #"
warn_red "#                                                          #"
warn_red "#   本扩展包（vimoxpc-kali-extension-1.0）仅为开发者测试   #"
warn_red "#   产物，当前对外正式版本仍是 1.0.1。                     #"
warn_red "#   普通用户下载安装后也无法与正式版客户端配合使用，       #"
warn_red "#   下载了也没用。                                         #"
warn_red "#                                                          #"
warn_red "#   正式版发布前请勿下载、请勿安装、请勿分发。             #"
warn_red "#                                                          #"
warn_red "#   开发测试请继续。                                       #"
warn_red "############################################################"
echo ""

if [ -r /dev/tty ]; then
    printf '\033[1;31m确认已知悉上述提示并继续安装，请输入 YES 后回车（其它任意输入将退出）：\033[0m' > /dev/tty
    ans=""
    read ans < /dev/tty || ans=""
    case "$ans" in
        YES|yes|Yes) say "已确认，继续 ..." ;;
        *) echo "[ViMoxPC] 已取消安装。" >&2; exit 1 ;;
    esac
else
    echo "[ViMoxPC] 当前不是交互式终端，无法确认，已终止安装。" >&2
    exit 1
fi

# ---------- 环境检查 ----------
have tar || die "系统缺少 tar，请先 sudo apt install -y tar"
have python3 || say "警告：未检测到 python3，装好后请 sudo apt install -y python3"
have openssl || say "警告：未检测到 openssl，装好后请 sudo apt install -y openssl"

# ---------- 下载器 ----------
if have curl; then
    fetch() { curl -fsSL --connect-timeout 15 --retry 2 -o "$2" "$1"; }
    fetch_text() { curl -fsSL --connect-timeout 15 --retry 2 "$1"; }
elif have wget; then
    fetch() { wget -q --timeout=15 --tries=2 -O "$2" "$1"; }
    fetch_text() { wget -q --timeout=15 --tries=2 -O - "$1"; }
else
    die "系统既没有 curl 也没有 wget，请先 sudo apt install -y curl"
fi

TMPD=$(mktemp -d /tmp/vimoxpc-kali-ext.XXXXXX) || die "无法创建临时目录"
cleanup() { rm -rf "$TMPD"; }
trap cleanup EXIT INT TERM

# ---------- 下载安装包（多源回退） ----------
ok=0
for site in "$SITE1" "$SITE2" "$SITE3"; do
    say "正在下载：$site/$PKG"
    if fetch "$site/$PKG" "$TMPD/$PKG" 2>/dev/null && [ -s "$TMPD/$PKG" ]; then
        ok=1
        break
    fi
    say "该源不可用，换下一个 ..."
done
[ "$ok" = "1" ] || die "所有下载源都失败。请检查网络，或改用手机热点后重试；也可到官网下载页面手动获取安装包。"

# ---------- 完整性校验 ----------
if have sha256sum; then
    actual=$(sha256sum "$TMPD/$PKG" | awk '{print $1}')
    if [ "$actual" != "$PKG_SHA256" ]; then
        die "安装包 SHA256 校验失败（可能下载被截断或被篡改），请重新执行安装命令。"
    fi
    say "完整性校验：通过"
else
    say "完整性校验：跳过（系统无 sha256sum）"
fi

# ---------- 解包并安装 ----------
tar -xzf "$TMPD/$PKG" -C "$TMPD" || die "解包失败，安装包可能损坏"
[ -f "$TMPD/$NAME/install.sh" ] || die "安装包内容不完整，缺少 install.sh"

say "开始安装 ..."
sh "$TMPD/$NAME/install.sh"

say "全部完成。"
say "前台启动（可在 Kali 本机按 y 放行危险命令）：sudo vimoxpc_Kali_extension"
say "后台常驻（无终端，危险命令一律自动拒绝）：sudo systemctl start vimoxpc-kali-extension"
say "查看本机 IP 与端口：sudo vimoxpc_Kali_extension --print-config"
