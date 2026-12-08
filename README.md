# Pixel 8 Pro 国内 GNSS 修复（KernelSU/Magisk 模块）

针对 Pixel 8 Pro 刷 LineageOS 24（Android 17）+ gapps 后，在国内
**无法获得有效卫星定位**（地图一直处于"正在定位"）的问题。

## 根因（两层）

1. **A-GPS/SUPL 被墙**：Pixel 8 Pro 的 GNSS 是 Broadcom 芯片，Google 的
   `android.hardware.gnss@2.1-impl-google.so` 默认用
   `supl.google.com:7275`（TLS）做辅助定位（SUPL），该服务器在国内被墙，
   冷启动无法下载星历/历书，首次定位极慢甚至失败。
2. **授时被墙**：框架层 NTP 默认 `time.android.com` 同样被墙，系统时钟
   同步失败，进一步拖慢 GNSS 冷启动 TTFF。

> 注意：定位**位置偏移**（能定位但偏 50~500m）是另一回事，那是国内地图
> 的 GCJ-02"火星坐标"加密导致的，与本模块无关，需地图 App 侧适配。

## 本模块做了什么

- **customize.sh**（安装时）：从真机读取 `/vendor/etc/gnss/gps.xml`，
  用 sed 把 `supl.google.com` 替换为国内千寻位置 `supl.qxwz.com`，
  端口 `7275` 改为 `7276`（千寻明文端口），并把 `tlsEnable` 由 true 改为 false。
  保留其余设备专属属性，避免整文件覆盖的误伤。
- **service.sh**（开机时）：`settings put global ntp_server ntp.aliyun.com`
  把框架 NTP 切到国内阿里云。
- **vendor/etc/gnss/gps.xml**：静态兜底模板（仅当安装时读不到真机文件才用）。

## 服务器实测结果（2026-11，Asia/Shanghai）

| 服务器 | 端口 | 协议 | 结果 |
|---|---|---|---|
| `supl.google.com` | 7275 | SUPL/TLS | ❌ CLOSED（被墙） |
| `supl.google.com` | 7276 | SUPL/TLS | ❌ CLOSED（被墙） |
| `supl.qxwz.com` | 7276 | SUPL 明文 | ✅ OPEN（可用） |
| `supl.qxwz.com` | 7275 | SUPL/TLS | ✅ OPEN（加密端口，需 TLS+证书） |
| `ntp.aliyun.com` | 123 | NTP/UDP | ✅ 正常返回 |
| `cn.pool.ntp.org` | 123 | NTP/UDP | ✅ 正常返回 |
| `time.android.com` | 123 | NTP/UDP | ❌ 超时（被墙） |

千寻官方公告确认：`7275` 为**加密**端口，`7276` 为**明文**端口。
真机实测：Pixel 8 Pro 默认 `SuplPort="7275"` + `tlsEnable="true"`
（指向 Google 的 TLS SUPL 端点），故模块将其改为 `supl.qxwz.com:7276`
+ 关闭 TLS（明文端口，无需证书，最可靠）。

## 安装

1. 用 KernelSU / Magisk 安装本模块 zip。
2. 重启。
3. 到室外开阔地（首次定位务必到户外，能看到天空），打开地图测试。

## 验证

```sh
# 1) 确认覆盖文件已生效（应为 supl.qxwz.com / 7276 / TLS false）
adb shell su -c 'cat /vendor/etc/gnss/gps.xml | grep -iE "supl|tls"'

# 2) 确认 NTP 已切换
adb shell settings get global ntp_server     # 期望: ntp.aliyun.com

# 3) 查看 GNSS 是否搜到星（sv 计数 > 0 即正常）
adb shell dumpsys location | grep -iE "gnss|svCount|sattel"

# 4) 设备端连通性（可选）
adb shell su -c 'echo | nc supl.qxwz.com 7276'  # 或 toybox nc
```

## 构建

模块无需编译，直接打包即可（产物在项目根目录，已被 `.gitignore` 忽略）：

```sh
sh build.sh            # 输出 pixel-cn-gnss-<version>.zip
sh build.sh --canary   # 输出 pixel-cn-gnss-canary.zip（CI 用）
```

版本号以 `module.prop` 为准；推送 tag `v<version>` 会触发 Release 工作流，
自动校验 tag 与 `module.prop` 版本一致后发布 GitHub Release。

## 备用 NTP

若阿里云 NTP 不可用，可把 `service.sh` 与 `README` 中的 `ntp.aliyun.com`
改为 `cn.pool.ntp.org`（实测同样可用）。

## 局限

- 室内/无卫星环境仍无法定位：本模块只修复**卫星定位**（GNSS）路径；
  gapps 的网络定位（Fused Location）依赖被墙的 Google 服务，本模块不处理，
  如需室内定位可改用 microG 或依赖国内 App 自身的基站/WiFi 定位。
- 若真机 gps.xml 未出现字面 `supl.google.com`（属异常情况），sed 不会命中，
  安装日志会提示手动检查。

## 更新日志

- **v1.1**（2026-11-24）：修复端口遗漏——真机实测发现 Pixel 8 Pro 默认
  `SuplPort="7275"`（不是此前依据三星参考文件假设的 7276），而 v1.0 的
  `customize.sh` 未改端口，导致指向千寻加密端口 7275 却关闭了 TLS（协议不匹配）。
  现补上 `7275 → 7276` 的 sed 替换，并修正文档。
- **v1.0**（2026-11-24）：初始版本。

## 许可证

本项目采用 [Apache License 2.0](LICENSE) 授权。
