#!/bin/sh
# ViMoxPC Kali 扩展包 1.0.4 在线编译入口
# 用法：curl -fsSL https://awde432.github.io/vimoxpc-kali-extension-1.0/build/build-remote.sh | sudo sh
set -e

[ "$(id -u)" = 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }

if ! command -v curl >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get update -y >/dev/null 2>&1 || true
    DEBIAN_FRONTEND=noninteractive apt-get install -y curl
fi

WANT=8629df377b17fc2b264fc8a48d5a672e0565bac8a44ae8b1465c206ff3bbdc94
d=/tmp/vimox-kit
tgz=/tmp/vimox-kali-buildkit.tar.gz
rm -rf "$d"
mkdir -p "$d"

echo "下载构建套件"
ok=0
for u in \
    "https://awde432.github.io/vimoxpc-kali-extension-1.0/build/vimox-kali-buildkit.tar.gz" \
    "https://raw.githubusercontent.com/awde432/awde432.github.io/main/vimoxpc-kali-extension-1.0/build/vimox-kali-buildkit.tar.gz" \
    "https://raw.githubusercontent.com/awde432/awde432.github.io/master/vimoxpc-kali-extension-1.0/build/vimox-kali-buildkit.tar.gz" \
    "https://cdn.jsdelivr.net/gh/awde432/awde432.github.io@main/vimoxpc-kali-extension-1.0/build/vimox-kali-buildkit.tar.gz"
do
    if curl -fsSL --connect-timeout 15 --retry 2 "$u" -o "$tgz"; then
        got=$(sha256sum "$tgz" | cut -d" " -f1)
        if [ "$got" = "$WANT" ]; then
            echo "来源：$u"
            ok=1
            break
        fi
        echo "校验不符，换下一个源（$u）"
    fi
done
[ "$ok" = 1 ] || {
    echo "下载失败或文件校验不符。国内网络打不开 GitHub 的话，换手机热点重试。" >&2
    exit 1
}

tar -xzf "$tgz" -C "$d"
chmod 0755 "$d/build.sh"
exec sh "$d/build.sh"
