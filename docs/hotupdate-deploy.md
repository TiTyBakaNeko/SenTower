# 千言塔（SenTower）热更新部署参考（方案 1a + 2b）

> 说明：本文仅提供只读静态分发与 Nginx 缓存配置参考，不包含任何服务器私钥、账号、内部路径或敏感运维信息。

## 1. 静态目录结构

在主源站点（`https://tityneko.cn/sentower/`）下部署以下只读静态目录：

```text
sentower/
├── manifest.json                         # 始终禁止强缓存，供客户端双源检测
├── patches/
│   └── sentower-1.1.0-p1.pck             # Godot 4 PCK v2 增量补丁（不可变长缓存）
└── apk/
    └── SenTower-v1.1.0.apk               # 正式 Release 安装包（不可变长缓存）
```

## 2. Nginx 推荐配置片段

```nginx
location /sentower/ {
    alias /var/www/sentower/;
    autoindex off;
    add_header X-Content-Type-Options nosniff always;

    # manifest.json 必须实时生效，禁止浏览器/CDN 强缓存
    location = /sentower/manifest.json {
        default_type application/json;
        add_header Cache-Control "no-cache, no-store, must-revalidate" always;
        add_header Pragma "no-cache" always;
        expires -1;
    }

    # .pck 补丁与 .apk 整包文件名包含版本号，开启长缓存与 Range 断点传输支持
    location ~* ^/sentower/(patches|apk)/.*\.(pck|apk)$ {
        default_type application/octet-stream;
        add_header Cache-Control "public, max-age=31536000, immutable" always;
        sendfile on;
        tcp_nopush on;
    }
}
```

## 3. 双源备灾（GitHub Releases）

- 主源：`https://tityneko.cn/sentower/manifest.json`
- 备源：`https://github.com/TiTyBakaNeko/SenTower/releases/latest/download/manifest.json`

发布补丁或新 APK 时，只需将以下产物同时上传到阿里云静态目录与 GitHub Release Latest：

1. `manifest.json`
2. `sentower-<patch_version>.pck`（如有增量热更）
3. `SenTower-v<version>.apk`（如有整包更新）

## 4. 一键打包与验证命令

### 4.1 导出正式 Release 包并注入 Android 原生安装器插件

```bash
godot --headless --path . --export-release Android build/SenTower-v1.1.0.apk
python tools/inject_android_installer.py --apk build/SenTower-v1.1.0.apk --env-file /path/to/sentower-release.env
```

### 4.2 生成增量 `.pck` 补丁与 `manifest.json`

```bash
# 按文件列表打包并直接调用本机 Godot 实弹挂载校验
python tools/build_patch.py \
  --files data/vocab_n5.json scripts/scenes/TitleScene.gd \
  --patch-version 1.1.0-p1 \
  --patch-code 1 \
  --base-version 1.1.0 \
  --base-version-code 16 \
  --patch-notes "修复 N5 词条释义与标题页细节" \
  --apk build/SenTower-v1.1.0.apk \
  --verify-godot
```

或基于 Git 基线自动提取改动文件：

```bash
python tools/build_patch.py \
  --base v1.0.0 \
  --patch-version 1.1.0-p1 \
  --patch-code 1 \
  --base-version 1.1.0 \
  --base-version-code 16 \
  --verify-godot
```

## 5. 防变砖与应急回滚

1. **客户端自动回滚**：每次挂载 `.pck` 前都会写入 `pending_boot.flag`，若连续启动未能在标题页稳定运行 3 秒（强退/崩溃），下次启动会自动拉黑该 `patch_code`、删除坏补丁并回退到内置版本。
2. **服务端快速止血**：将 `manifest.json` 中的 `patch.patch_code` 维持为已验证的稳定版本或置为 `0`，新设备将不再拉取问题补丁。
3. **跨基线自动清理**：发布更高 `versionCode` 的整包 APK 后，客户端启动检测到 `base_version_code != current_version_code` 会自动清空旧基线补丁与黑名单。
