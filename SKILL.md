---
name: titopwatcher-ops
description: 在 Linux systemd 服务器上在线或离线首次安装 TiTopWatcher 主程序，启动、停止或查询管理平台与 TiTopStreamer 的状态。用户明确请求时加装一种 TiTopWatcher 视频 AI 离线插件。
---

# TiTopWatcher 运维

## 确定目标

收到安装请求，先让用户指定目标服务器和连接方式。可一次询问“请提供目标服务器的 SSH 别名，或 IP/域名、端口（默认 22）、用户名及认证方式。也可以指定管理服务器的 Skill 和项目或主机名称。”只补问缺失项。

- 用户指定项目或配置 Skill 时，用对应工具解析唯一匹配的目标，核实项目和环境，禁止回退到不匹配的默认项目。尊重 SSH 别名中的端口和身份配置。
- 通过 SSH Agent、已有私钥路径或安全交互登录，保持主机身份校验。不要在聊天中索要、保存或输出密码、私钥、授权码。连接失败或目标有歧义时停下说明原因。只有明确指定本机时才在本机安装。
- 核实主机名、账号权限和服务路径。把所需脚本传到目标机的受信任目录，以下命令均在目标机执行，路径相对本 Skill。只有用户要求的操作才能改变服务。不要为状态查询启动任何进程或重装。

## 主程序首次安装

1. 核对 Linux x86_64、glibc、systemd、root 或 sudo 权限、磁盘空间，确认有 Bash、GNU coreutils、flock、tar、gzip、curl 和 Python 3（状态检查读取 JSON）。用 systemctl、ss 核对同名服务、监听端口和当前程序目录。存在同名服务、版本目录、软链接或端口冲突时先报告，不覆盖、不卸载。不要改动防火墙、代理或其他服务。
2. 使用用户指定的安装父目录，未指定时建议 `/opt`。父目录须为 root 控制的真实绝对路径。以 root 执行以下两条准备命令中的一条。离线包若在连接端，先传到目标机并使用目标机路径。离线模式不访问官网。

   ```bash
   bash scripts/install.sh prepare /opt
   bash scripts/install.sh prepare /opt /root/TiTopWatcher-0.1.0.tar.gz
   ```

3. 目前支持[官网主包](https://www.ttstream.com/download/) 0.1.0。摘要不匹配时停止，不跳过校验。核对版本目录下 `conf/server.json` 和相关配置的地址、端口与用户指定的访问范围，确认无冲突。保持 `conf/inference.json` 的 `enabled=false`。不下载或解压插件。
4. 仅对刚刚准备且可信的版本目录执行 `bash scripts/install.sh register /opt`，使用同一父目录。随包脚本创建两项 systemd 服务，默认以 root 运行、开机自启并立即启动。出错时检查实际状态，禁止盲目重跑注册。运行 `bash scripts/service.sh status`，核对管理台首页、管理接口和两个服务。媒体引擎未就绪时检查日志，若缺少授权，提示进入「系统设置 → 授权」保存授权码后重启媒体引擎。
5. 报告主机、版本、目录、管理台实际访问地址、两项服务和自启状态。不要把回环地址当成远程入口。**安装完成时必须主动说明 AI 选项**，例如

   > 已安装 TiTopWatcher 主程序。视频监控可独立使用，预置模型已随主包提供，AI 检测默认关闭，三种离线插件均未安装。以后可让我加装其中一种。CPU 版无需独立显卡，GPU 完整版支持 NVIDIA 加速和 PyTorch 的 .pt 模型，GPU 精简版适用于已有 CUDA 12.x 和 cuDNN 9 的 NVIDIA 服务器，支持 ONNX 和 OpenVINO，不支持 .pt。

   如已有推理环境或用户同时明确要求加装，请按实际情况报告保留或安装了什么。不能误称已有环境未安装。

## 启停和状态

确认两个单元属于用户指定的同一实例后，按请求执行 `bash scripts/service.sh start`、`bash scripts/service.sh stop` 或 `bash scripts/service.sh status`。启停需要 root。启动先等平台接口就绪再启引擎，停止顺序相反。核对最终状态，失败时检查对应单元和脱敏日志，不自行修改配置。状态查询在未就绪时返回非零。

## 按需加装一种离线插件

仅在用户明确要求安装后执行。咨询区别或检测到 GPU 均不触发安装。

1. 核对主程序版本、硬件、可用空间和可信离线包。未指定版本类型时先帮助用户选定一种。CPU、GPU 完整版和 GPU 精简版的文件名前缀依次为 `TiTopWatcher-AI-CPU-`、`TiTopWatcher-AI-GPU-` 和 `TiTopWatcher-AI-GPU-LITE-`。核对 NVIDIA 驱动和所需运行库。精简版需 CUDA 12.x、cuDNN 9。
2. 从单元的 WorkingDirectory 确定根目录。若有 inference 目录、已启用推理或外部推理配置，不覆盖或切换，说明现状。备份推理配置。核对发布方提供的摘要及包内路径，仅允许预期的 inference 目录，拒绝越界路径、外部链接和特殊文件。来源或完整性不明时停止。
3. 仅将选定插件解压到程序根目录。确认 `inference/runtime/bin/python3`、`inference/main.py` 可用，精简版检查 ONNX Runtime CUDA provider 的动态库无缺失。只修改 `conf/inference.json` 的启用项及必要设备配置。无需 pip。提示短暂中断，按用户授权重启 TiTopWatcher，无需重注册。
4. 核对配置中的推理地址，默认 `http://127.0.0.1:9500/v1/health` 返回 status 为 ok 且 engines 包含所需引擎。用管理台测试对应模型，GPU 推理需核对实例实际 provider。无法实测时说明。启动失败恢复原配置和原服务状态，保留诊断信息。
