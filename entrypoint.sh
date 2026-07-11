#!/bin/sh
set -e

PASSWD_FLAG="/.root_password_set"

# 如果注入了环境变量，就设置密码
if [ -n "$PASSWORD" ] && [ ! -f "$PASSWD_FLAG" ]; then
  echo "root:$PASSWORD" | chpasswd
  touch "$PASSWD_FLAG"
fi

# 启动容器主进程
exec "$@"