# TiTopWatcher 运维 Skill

用自然语言让 AI 助手在 Linux 服务器上安装、启动、停止和检查 [TiTopWatcher](https://www.ttstream.com/) 视频安防监控平台。首次安装支持官网下载和离线主包，当前版本为 **0.1.0**。

## 安装 Skill

在运行 Codex 的电脑上执行以下命令，然后重启 Codex。此步骤只安装 Skill，不会修改服务器。

```bash
git clone https://github.com/robinwang4463/titopwatcher-ops.git "$HOME/.codex/skills/titopwatcher-ops"
```

如果设置了 `CODEX_HOME`，请将仓库克隆到该目录下的 `skills/titopwatcher-ops`。其他支持 Agent Skills 的助手可按各自的说明导入包含 [SKILL.md](./SKILL.md) 的目录。

## 开始使用

在新会话中输入以下请求即可开始。

> 使用 $titopwatcher-ops 帮我安装 TiTopWatcher。

助手会先询问目标服务器。你可以提供 SSH 主机别名、指定已有的服务器配置 Skill 和目标名称，或提供 IP / 域名、SSH 端口、用户名和认证方式。请通过 SSH Agent、密钥路径或安全交互界面完成认证，不要把密码、私钥内容或授权码发到聊天里。

| 场景 | 可以这样说 |
| --- | --- |
| 官网下载安装 | 在 SSH 别名为 video-test 的服务器上安装 TiTopWatcher，安装目录用 /opt。 |
| 离线安装 | 在 video-test 上使用服务器已有的 /root/TiTopWatcher-0.1.0.tar.gz 安装，不联网。 |
| 使用其他 Skill | 用我的服务器配置 Skill 查找视频项目的测试机，在那台机器上安装 TiTopWatcher。 |
| 检查状态 | 查看 video-test 上 TiTopWatcher 和媒体引擎的运行状态，不做更改。 |
| 启动或停止 | 启动 video-test 上的 TiTopWatcher。或说，停止 video-test 上的 TiTopWatcher。 |

## 安装前须知

- 目标服务器需使用 Linux x86_64、glibc 和 systemd。安装和启停需要 root 或相应 sudo 权限。助手需能执行终端命令并访问目标机。
- 安装使用 Bash、GNU coreutils、flock、tar、gzip 和 curl。状态检查使用 Python 3 读取管理台配置。完整流程见 [SKILL.md](./SKILL.md)。
- 仅支持首次安装。请使用由 root 管理的安装父目录。检测到已有实例时会停止，不自动覆盖、卸载或升级。
- [官网主包](https://www.ttstream.com/download/)的下载链接可能重定向到 HTTP。在线和离线安装均在解压前核对固定的 SHA-256。校验不通过时请核对发布版本和包来源。
- 随包脚本默认以 root 注册并启动 TiTopWatcher 和 TiTopStreamer，同时启用开机自启。管理台默认端口为 8088，请按实际访问范围设置监听地址。需要授权时，在管理台的「系统设置 → 授权」中完成配置。

## 需要视频 AI 检测时

首次安装仅使用主包。预置模型已包含在主包内，AI 检测默认关闭。助手会在安装结束时说明以下选项。需要时再明确要求加装其中一种离线插件。

| 插件 | 适用环境 |
| --- | --- |
| CPU 版 | 无需独立显卡 |
| GPU 完整版 | NVIDIA GPU 加速，支持 PyTorch 的 `.pt` 模型 |
| GPU 精简版 | 已有 CUDA 12.x 和 cuDNN 9 的 NVIDIA 服务器，支持 ONNX 和 OpenVINO，不支持 `.pt` |

例如「帮我在 video-test 上加装 TiTopWatcher 的 CPU 版离线插件，先核对主程序版本」。已有推理环境时，助手会先报告现状，不会自动切换插件。
