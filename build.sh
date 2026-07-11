#!/usr/bin/env bash
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-gpu:2.8}"
SECRET_ID="${SECRET_ID:-root_pwd}"
SECRET_FILE="${SECRET_FILE:-default_pass}"

usage() {
  echo "Usage: IMAGE_NAME=gpu:2.8 SECRET_FILE=default_pass ./build.sh"
  exit 1
}

if [ ! -f "$SECRET_FILE" ]; then
  echo "ERROR: secret file '$SECRET_FILE' not found"
  usage
fi

echo "Building image: $IMAGE_NAME"
echo "Using secret : $SECRET_ID (src=$SECRET_FILE)"

DOCKER_BUILDKIT=1 docker build \
  --secret "id=${SECRET_ID},src=${SECRET_FILE}" \
  -t "$IMAGE_NAME" \
  .

echo "Build finished successfully"