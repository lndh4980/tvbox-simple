# TVBox Simple iOS App

极简 iOS 视频播放器，支持 TVBox JSON 配置格式。

## 功能

- ✅ 支持 TVBox JSON 配置（频道 + 影视）
- ✅ 支持搜索
- ✅ VLCKit 播放器，流畅播放流媒体
- ✅ 支持 iOS 16+
- ✅ 无需签名，TrollStore 永久安装

## 安装 TrollStore

TrollStore 是一款免越狱的永久签名工具，参考项目：
- [opa334/TrollStore](https://github.com/opa334/TrollStore)
- [GitHub 官方指南](https://docs.github.com/en/get-started/quickstart/setting-up-to-git-and-github-about-remote-repositories)

## 编译

本项目使用 GitHub Actions 自动编译，每次 push 或手动触发即可生成 IPA。

### 手动触发编译

1. Fork 本仓库
2. 进入 **Actions** 页面
3. 选择 **Build IPA** workflow
4. 点击 **Run workflow**
5. 下载生成的 IPA 文件

### 本地编译（需要 Mac + Xcode）

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project tvbox.xcodeproj -scheme tvbox -configuration Release \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```

## 使用方法

1. 用 TrollStore 安装生成的 IPA
2. 打开 App，进入「设置」
3. 输入 TVBox 配置地址（JSON 格式）
4. 点击「加载配置」
5. 返回首页浏览频道

## 推荐配置地址

| 名称 | 地址 |
|------|------|
| FongMi | `https://ghproxy.com/https://raw.githubusercontent.com/gaotianliuyun/fongmi/main/json/config.json` |
| 唐三 | `https://gh.t4tv.hz.cz/newtang.bmp` |
| 俊于 | `https://agit.ai/YuanOps/raw/branch/master/tvbox/junyu.json` |

## 技术栈

- Swift 5.9 / SwiftUI
- iOS 16.0+
- MobileVLCKit（视频播放）
- XcodeGen（工程生成）

## 开源协议

MIT License
