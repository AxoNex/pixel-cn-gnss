#!/system/bin/sh
# ============================================================
# Pixel 8 Pro 国内 GNSS 修复 — 开机服务 (service.sh)
# 在 late_start 阶段以 root 运行。
#
# 作用：把 Android 框架层 NTP 服务器改为国内阿里云，
#       替代被墙的 time.android.com。
#       框架 NTP key: ntp_server (= Settings.Global.NTP_SERVER)。
#       正确授时能显著缩短 GNSS 冷启动首次定位时间 (TTFF)。
# ============================================================

# 后台等待开机完成后再设置，避免 settings 提供者尚未就绪
(
    until [ "$(getprop sys.boot_completed)" = "1" ]; do
        sleep 3
    done
    for _i in 1 2 3 4 5; do
        if settings put global ntp_server ntp.aliyun.com 2>/dev/null; then
            break
        fi
        sleep 2
    done
) &
