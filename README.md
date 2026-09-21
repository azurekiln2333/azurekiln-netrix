# Netrix

Netrix 是一个基于 Flutter 和 Material 3 的跨平台网络工具箱。它把常见
的网络诊断、地址计算、Web 请求和文本编解码集中在一个可搜索的工具面板中。

## 简体中文

### 功能（31 项）

- 诊断：TCP 连通性、单端口检测、受限端口探测、RDAP 注册信息、HTTP 状态码、
  常用端口参考。
- 地址规划：IPv4/CIDR 子网计算、子网拆分、IP 范围转 CIDR、CIDR 聚合、通配符
  掩码、IPv4 进制转换、IPv4/IPv6 查看、MAC 地址规范化、公网 IP、本机网卡。
- DNS：系统主机解析、DNS-over-HTTPS 记录查询、Cloudflare/Google/AdGuard
  多解析器对比。
- Web 与协议：HTTP 请求、请求头分析、cURL 命令生成、WebSocket 测试、URL 解析、
  TLS 证书查看。
- 文本与安全辅助：JSON、Base64、URL、Hex、MD5/SHA 摘要、JWT 本地解码。

### 运行与测试

```powershell
flutter pub get
flutter run
flutter analyze
flutter test
```

### 边界与隐私

“主机连通性”使用 TCP 连接，不等同于需要系统权限的 ICMP Ping。端口探测
单次最多 256 个端口，并限制并发。HTTP、DNS-over-HTTPS 和公网 IP 工具会访问
远程服务：Cloudflare DNS-over-HTTPS 用于 DNS 记录，ipify 用于公网 IP。不要在
公共网络或未授权目标上进行探测，也不要在工具输入中放入敏感凭据。

## 繁體中文

Netrix 是以 Flutter 與 Material 3 建立的跨平台網路工具箱，提供 31 項可搜尋的
診斷、DNS 多解析器、IP/CIDR 規劃、RDAP、TLS、HTTP、WebSocket、本機網路、JSON、
Base64、URL、Hex、摘要與 JWT 檢視工具。

請使用以下指令執行與驗證：

```powershell
flutter pub get
flutter run
flutter analyze
flutter test
```

主機連通性是 TCP 連線測試，不是 ICMP Ping；批次連接埠探測限制為每次 256
個連接埠。DNS 記錄透過 Cloudflare、Google、AdGuard DNS-over-HTTPS，RDAP 與
TLS 檢查也會連接遠端服務，公網 IP 透過 ipify。請只
對獲得授權的目標進行診斷，並避免輸入敏感資訊。

## English

Netrix is a Flutter Material 3 network toolbox with a searchable responsive UI.
It provides 31 tools: TCP reachability and bounded port checks, hostname and
multi-resolver DNS-over-HTTPS lookups, IPv4/CIDR planning and aggregation,
IPv4/IPv6 inspection, MAC normalization, RDAP registration lookup, TLS
certificate inspection, public IP and local interface inspection, HTTP,
headers, cURL and WebSocket probes, URL parsing, offline HTTP status and port
references, JSON formatting, Base64, URL and Hex codecs, common digests, and
local JWT decoding.

Run and verify it with:

```powershell
flutter pub get
flutter run
flutter analyze
flutter test
```

Flutter OHOS tooling currently expects the platform project at `./ohos`, while
the actual DevEco project is intentionally named `./netrix_ohos`. Use the local
wrapper for OHOS commands; it creates a temporary compatibility link and
removes it after Flutter exits:

```powershell
.\tool\ohos_flutter.ps1 build hap --debug
.\tool\ohos_flutter.ps1 run -d ohos
```

When running Hvigor directly from DevEco Studio, initialize the same local
compatibility link once before opening or syncing `netrix_ohos`:

```powershell
.\tool\ensure_ohos_link.ps1
```

The link is local and ignored by Git; `netrix_ohos` remains the real project
directory.

The reachability tool uses TCP rather than privileged ICMP. Batch port probing
is capped at 256 ports with bounded concurrency. DNS propagation comparison
uses Cloudflare, Google, and AdGuard; RDAP and TLS inspection also make
external requests, and public IP detection uses ipify. Use diagnostic features
only on systems you are authorized to test, and do not enter credentials or
other sensitive data.

## License

This repository does not currently declare a separate license.
