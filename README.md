# GPU Server

一个面向深度学习开发的 GPU 容器镜像，基于 **Ubuntu 24.04 + PyTorch (CUDA 13.0 / cuDNN 9)** 构建，内置 XFCE4 桌面、SSH 与 XRDP 远程桌面，并预装 PyCharm、Chrome 等常用开发工具，开箱即用。

## 特性

- **基础系统**：Ubuntu 24.04，时区 `Asia/Shanghai`，UTF-8 语言环境
- **深度学习环境**：基于 `pytorch/pytorch:2.13.0-cuda13.0-cudnn9-runtime`
- **远程访问**：
  - SSH 服务（端口 `22`，允许 root 登录）
  - XRDP 远程桌面（端口 `3389`，XFCE4 桌面环境）
- **预装软件**：Google Chrome、PyCharm Community 2024.1
- **进程管理**：使用 `supervisord` 统一守护 `sshd`、`xrdp`、`xrdp-sesman`
- **常用工具**：build-essential、cmake、git、vim、htop、net-tools 等

## 目录结构

```
gpu-server/
├── Dockerfile          # 多阶段构建定义
├── build.sh            # 构建脚本（通过 secret 注入 root 密码）
├── entrypoint.sh       # 容器入口，支持运行时设置 root 密码
├── supervisord.conf    # supervisor 进程配置（sshd / xrdp）
├── default_pass        # 默认 root 密码（构建时作为 secret 注入）
├── desktop/            # XFCE 桌面快捷方式（.desktop）
│   ├── google-chrome.desktop
│   └── pycharm.desktop
└── software/           # 预装软件安装包
    ├── chrome/         # google-chrome-stable_current_amd64.deb
    └── pycharm/        # pycharm-community-2024.1.tar.gz
```

## 构建镜像

构建前请确认以下安装包已放置到位：

- [software/chrome/google-chrome-stable_current_amd64.deb](https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb)
- [software/pycharm/pycharm-community-2024.1.tar.gz](https://download.jetbrains.com/python/pycharm-community-2024.1.tar.gz)

使用提供的脚本进行构建（需要 Docker BuildKit）：

```bash
cd gpu-server
./build.sh
```

可通过环境变量自定义镜像名称与密码文件：

```bash
IMAGE_NAME=gpu:2.8 SECRET_FILE=default_pass ./build.sh
```

| 变量          | 默认值         | 说明                     |
| ------------- | -------------- | ------------------------ |
| `IMAGE_NAME`  | `gpu:2.8`      | 生成的镜像名称与标签     |
| `SECRET_ID`   | `root_pwd`     | 构建时使用的 secret ID   |
| `SECRET_FILE` | `default_pass` | 存放 root 密码的文件路径 |

> 构建时会通过 `--secret` 将 `default_pass` 中的密码写入镜像作为 root 密码，避免密码出现在镜像层历史中。

## 运行容器

需要主机已安装 [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) 以启用 GPU。

```bash
docker run -d \
  --name gpu-server \
  --gpus all \
  -p 2222:22 \
  -p 3389:3389 \
  -v $(pwd)/workspace:/workspace \
  gpu:2.8
```

如需在运行时覆盖 root 密码，可通过 `PASSWORD` 环境变量注入：

```bash
docker run -d \
  --name gpu-server \
  --gpus all \
  -e PASSWORD=your_password \
  -p 2222:22 -p 3389:3389 \
  gpu:2.8
```

> `entrypoint.sh` 会在首次启动时读取 `PASSWORD` 设置 root 密码，并写入标记文件 `/.root_password_set`，后续重启不会重复设置。

## 连接方式

### SSH

```bash
ssh root@<主机IP> -p 2222
```

### 远程桌面（RDP）

使用任意 RDP 客户端（Windows 远程桌面、Remmina、Microsoft Remote Desktop 等）连接：

- 地址：`<主机IP>:3389`
- 用户名：`root`
- 密码：`default_pass` 中设置的密码（或运行时通过 `PASSWORD` 指定的密码）

登录后进入 XFCE4 桌面，桌面上已放置 Chrome 与 PyCharm 快捷方式。

## 端口说明

| 端口   | 服务 | 说明           |
| ------ | ---- | -------------- |
| `22`   | SSH  | 命令行远程登录 |
| `3389` | XRDP | 图形化远程桌面 |

## 验证 GPU

进入容器后可执行以下命令验证环境：

```bash
nvidia-smi
python -c "import torch; print(torch.__version__, torch.cuda.is_available())"
```

## 注意事项

- `default_pass` 为敏感文件，请勿提交到公开仓库；建议在实际使用时替换为自定义密码。
- 镜像默认允许 root 直接登录，生产环境请酌情收紧 SSH 配置。
- `/workspace` 为默认工作目录，建议挂载宿主机目录以持久化数据。
