#!/bin/sh

set -e

SITE_DIR="vimoxpc-kali-extension-1.0"
PKG="vimoxpc-kali-extension-1.0.4.tar.gz"
PKG_SHA256="9a4db70f8d61a65eaabe19e5db4f57f0aa9ec8eae76a25fcbd2327de68aecfe4"

SITE1="https://awde432.github.io/$SITE_DIR"
SITE2="https://raw.githubusercontent.com/awde432/AWDE432.github.io/main/$SITE_DIR"
SITE3="https://cdn.jsdelivr.net/gh/awde432/AWDE432.github.io@main/$SITE_DIR"

UNINSTALLER=/usr/bin/vimoxpc-kali-uninstall

say() { echo "[ViMoxPC] $*"; }
die() { echo "[ViMoxPC] 错误：$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

require_root() {
    if [ "$(id -u)" != "0" ]; then
        echo "" >&2
        echo "============================================================" >&2
        echo "[ViMoxPC] 错误：$1 必须用 root 执行，当前是普通用户。" >&2
        echo "" >&2
        echo "  本扩展包所有操作都要写系统目录，命令前面必须加 sudo。" >&2
        echo "  正确写法：" >&2
        echo "    curl -fsSL $SITE1/install.sh | sudo sh -s -- $2" >&2
        echo "  装好之后启动也要 sudo：sudo vimoxpc_Kali_extension" >&2
        echo "  卸载同样要 sudo：sudo vimoxpc-kali-uninstall" >&2
        echo "" >&2
        echo "  不要用桌面弹出的图形鉴权框，那个框认管理员身份，" >&2
        echo "  密码输对了也会被判权限不够，这不是脚本的问题。" >&2
        echo "============================================================" >&2
        exit 1
    fi
}

purge_config() {
    rm -rf /etc/vimoxpc_kali_extension
    rm -rf /root/.config/vimoxpc_kali_extension
    [ -n "$HOME" ] && rm -rf "$HOME/.config/vimoxpc_kali_extension"
    for h in /home/*; do
        [ -d "$h" ] && rm -rf "$h/.config/vimoxpc_kali_extension"
    done
    return 0
}

if [ "$1" = "--uninstall" ] || [ "$1" = "-u" ]; then
    require_root "卸载" "--uninstall"
    say "开始卸载 ViMoxPC Kali 扩展包 ..."
    if have systemctl; then
        systemctl stop vimoxpc-kali-extension 2>/dev/null || true
        systemctl disable vimoxpc-kali-extension 2>/dev/null || true
    fi
    rm -f /usr/bin/vimoxpc_Kali_extension
    rm -f /lib/systemd/system/vimoxpc-kali-extension.service
    rm -rf /usr/share/doc/vimoxpc-kali-extension
    rm -f "$UNINSTALLER"
    have systemctl && systemctl daemon-reload 2>/dev/null || true
    purge_config
    say "已卸载：程序、服务、文档、卸载器、配置与证书均已清除。"
    say "提示：证书已删除，重装后会生成新证书，ViMoxPC 端首次连接需重新确认指纹。"
    exit 0
fi

require_root "安装" ""

warn_red() { printf '\033[1;31m%s\033[0m\n' "$*"; }
warn_red "############################################################"
warn_red "#   警告：ViMoxPC 1.2.0 版本尚未发布                       #"
warn_red "#   本扩展包（vimoxpc-kali-extension-1.0.4）                #"
warn_red "#   仅供开发者测试，现有对外正式版本为 1.0.1。             #"
warn_red "#   普通用户装了也配不上正式版客户端，下载了也没用。       #"
warn_red "#   正式版发布前请勿下载、请勿安装、请勿分发。             #"
warn_red "############################################################"
echo ""

if [ -r /dev/tty ]; then
    printf '确认已知悉并继续安装，输入 YES 回车（其它任意输入退出）：' > /dev/tty
    ans=""
    read ans < /dev/tty || ans=""
    case "$ans" in
        YES|yes|Yes) say "已确认，继续 ..." ;;
        *) echo "[ViMoxPC] 已取消安装。" >&2; exit 1 ;;
    esac
else
    echo "[ViMoxPC] 非交互终端，无法确认，已终止。" >&2
    exit 1
fi

have tar || die "系统缺少 tar，请先 sudo apt install -y tar"
have python3 || say "警告：未检测到 python3，装好后请 sudo apt install -y python3"
have openssl || say "警告：未检测到 openssl，装好后请 sudo apt install -y openssl"

if have curl; then
    fetch() { curl -fsSL --connect-timeout 15 --retry 2 -o "$2" "$1"; }
elif have wget; then
    fetch() { wget -q --timeout=15 --tries=2 -O "$2" "$1"; }
else
    die "系统既没有 curl 也没有 wget，请先 sudo apt install -y curl"
fi

TMPD=$(mktemp -d /tmp/vimoxpc-kali-ext.XXXXXX) || die "无法创建临时目录"
cleanup() { rm -rf "$TMPD"; }
trap cleanup EXIT INT TERM

ok=0
for site in "$SITE1" "$SITE2" "$SITE3"; do
    say "正在下载：$site/$PKG"
    if fetch "$site/$PKG" "$TMPD/$PKG" 2>/dev/null && [ -s "$TMPD/$PKG" ]; then
        ok=1
        break
    fi
    say "该源不可用，换下一个 ..."
done
[ "$ok" = "1" ] || die "所有下载源都失败，请检查网络或换手机热点重试。"

if have sha256sum; then
    actual=$(sha256sum "$TMPD/$PKG" | awk '{print $1}')
    [ "$actual" = "$PKG_SHA256" ] || die "安装包 SHA256 校验失败，请重新执行安装命令。"
    say "完整性校验：通过"
else
    say "完整性校验：跳过（系统无 sha256sum）"
fi

tar -xzf "$TMPD/$PKG" -C "$TMPD" || die "解包失败，安装包可能损坏"
PKG_INSTALL=$(find "$TMPD" -maxdepth 2 -name install.sh -type f | head -n 1)
[ -n "$PKG_INSTALL" ] || die "安装包不完整，缺少 install.sh"

say "开始安装 ..."
sh "$PKG_INSTALL"

cat > "$UNINSTALLER" <<'UNINSTALL_EOF'
#!/bin/sh
set -e
if [ "$(id -u)" != "0" ]; then
    echo "需要 root：sudo vimoxpc-kali-uninstall" >&2
    exit 1
fi
if command -v systemctl >/dev/null 2>&1; then
    systemctl stop vimoxpc-kali-extension 2>/dev/null || true
    systemctl disable vimoxpc-kali-extension 2>/dev/null || true
fi
rm -f /usr/bin/vimoxpc_Kali_extension
rm -f /lib/systemd/system/vimoxpc-kali-extension.service
rm -rf /usr/share/doc/vimoxpc-kali-extension
rm -f /usr/bin/vimoxpc-kali-uninstall
command -v systemctl >/dev/null 2>&1 && systemctl daemon-reload 2>/dev/null || true
rm -rf /etc/vimoxpc_kali_extension
rm -rf /root/.config/vimoxpc_kali_extension
[ -n "$HOME" ] && rm -rf "$HOME/.config/vimoxpc_kali_extension"
for h in /home/*; do
    [ -d "$h" ] && rm -rf "$h/.config/vimoxpc_kali_extension"
done
echo "已卸载：程序、服务、文档、卸载器、配置与证书均已清除。"
echo "提示：证书已删除，重装后会生成新证书，ViMoxPC 端首次连接需重新确认指纹。"
UNINSTALL_EOF
chmod 0755 "$UNINSTALLER"

say "全部完成。"
say "以后所有操作都要带 sudo，系统目录只有 root 能写。"
say "前台启动（可按键放行危险命令）：sudo vimoxpc_Kali_extension"
say "后台常驻（危险命令一律拒绝）：sudo systemctl start vimoxpc-kali-extension"
say "查看 IP 与端口：sudo vimoxpc_Kali_extension --print-config"
say "以后卸载：sudo vimoxpc-kali-uninstall"
