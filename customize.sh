#!/system/bin/sh
# ============================================================
# Pixel  国内 GNSS 修复 — 安装脚本 (customize.sh)
# 在 Magisk / KernelSU 安装阶段运行（root 权限）。
#
# 策略：优先从真机读取 /vendor/etc/gnss/gps.xml，用 sed 仅替换
#       SUPL 服务器（supl.google.com -> supl.qxwz.com）并关闭 TLS，
#       保留设备专属属性（芯片/串口/频段等），写入模块覆盖文件。
#       若读取失败，则使用随模块内置的静态模板（vendor/etc/gnss/gps.xml）。
#
# 为什么用 sed 而非整文件覆盖：Pixel 的 gps.xml 是 Google
# 专有 vendor blob（EROFS 分区，无法直接提取），其设备专属属性未知，
# 用 sed 修改可最大程度保留原配置、降低误伤风险。
# ============================================================

# ui_print 在 Magisk/KernelSU 安装器中已内置；此处仅作独立运行兜底
type ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }

SRC="/vendor/etc/gnss/gps.xml"
DST="$MODPATH/vendor/etc/gnss/gps.xml"

mkdir -p "$(dirname "$DST")" 2>/dev/null

if [ -f "$SRC" ]; then
    ui_print "  [gnss] 读取真机 $SRC"

    # 用 sed 只改 SUPL 相关项，其余保持原样
    # 实测真机：原始 acSuplServer="supl.google.com"、SuplPort="7275"(TLS端口)、
    #           tlsEnable="true"。千寻 7276 为明文端口，故端口改 7276 并关闭 TLS。
    sed -e 's/supl\.google\.com/supl.qxwz.com/g' \
        -e 's/SuplPort="7275"/SuplPort="7276"/g' \
        -e 's/SuplTlsEnable="true"/SuplTlsEnable="false"/g' \
        -e 's/tlsEnable="true"/tlsEnable="false"/g' \
        "$SRC" > "$DST" 2>/dev/null

    if grep -q "supl.qxwz.com" "$DST" 2>/dev/null; then
        ui_print "  [gnss] OK: SUPL -> supl.qxwz.com:7276 (明文)"
    else
        ui_print "  [gnss][警告] 未发现 supl.google.com，保留原文件内容"
        cp "$SRC" "$DST" 2>/dev/null
    fi
else
    ui_print "  [gnss][警告] 未找到 $SRC，使用内置静态模板"
fi
