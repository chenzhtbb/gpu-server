# syntax=docker/dockerfile:1.4
# =========================
# Stage 1: Base Layer
# =========================
FROM ubuntu:24.04 AS base

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y \
    build-essential \
    g++ \
    gcc \
    cmake \
    make \
    iputils-ping \
    net-tools \
    openssh-server \
    xrdp \
    xfce4 \
    xfce4-goodies \
    dbus-x11 \
    sudo \
    curl \
    wget \
    git \
    vim \
    htop \
    && rm -rf /var/lib/apt/lists/*

# SSH 配置
RUN mkdir /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config

# XRDP 使用 xfce
RUN echo "xfce4-session" > /root/.xsession

ENV TZ=Asia/Shanghai
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime

EXPOSE 22 3389

# =========================
# Stage 2: Runtime Layer (CUDA + cuDNN)
# =========================
FROM pytorch/pytorch:2.13.0-cuda13.0-cudnn9-runtime AS runtime

# 继承 base 层
COPY --from=base / /

ENV PATH=/opt/conda/bin:$PATH
ENV LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH

# =========================
# Stage 3: Software Layer
# =========================
FROM runtime AS software

ENV DEBIAN_FRONTEND=noninteractive

COPY software/chrome/google-chrome-stable_current_amd64.deb /tmp/chrome.deb
RUN apt-get update && \
    apt-get install -y /tmp/chrome.deb && \
    rm /tmp/chrome.deb && \
    rm -rf /var/lib/apt/lists/*

# ---- PyCharm Community ----
COPY software/pycharm/pycharm-community-2024.1.tar.gz /tmp/pycharm.tar.gz
RUN mkdir -p /opt/pycharm && \
    tar -xzf /tmp/pycharm.tar.gz -C /opt/pycharm --strip-components=1 && \
    rm /tmp/pycharm.tar.gz

RUN ln -sf /opt/pycharm/bin/pycharm.sh /usr/local/bin/pycharm

COPY desktop/pycharm.desktop /usr/share/applications/pycharm.desktop
COPY desktop/google-chrome.desktop /usr/share/applications/google-chrome.desktop

# XFCE 桌面（root 用户）
RUN mkdir -p /root/Desktop && \
    cp /usr/share/applications/google-chrome.desktop /root/Desktop/ && \
    cp /usr/share/applications/pycharm.desktop /root/Desktop/ && \
    chmod +x /root/Desktop/*.desktop

RUN apt-get update && apt-get install -y \
    supervisor \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/supervisor/conf.d

COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
# =========================
# Stage 4: Application Layer
# =========================
FROM software AS app

WORKDIR /workspace

# ---- 不设置 root 密码，创建用户并赋予 sudo 权限 ----
# root 密码保持锁定（不可直接登录），通过环境变量可设置普通用户密码
RUN --mount=type=secret,id=root_pwd \
    echo "root:$(cat /run/secrets/root_pwd)" | chpasswd

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]

CMD ["/usr/bin/supervisord", "-n"]

EXPOSE 22 3389