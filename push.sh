#!/bin/bash
# 用法: bash push.sh https://github.com/<用户名>/<仓库名>.git
set -e
if [ -z "$1" ]; then
  echo "用法: bash push.sh https://github.com/<用户名>/<仓库名>.git"
  exit 1
fi
REMOTE="$1"
git init 2>/dev/null || true
git config user.email "you@example.com" 2>/dev/null || true
git config user.name "GameTool" 2>/dev/null || true
git add -A
git commit -m "GameTool 2.0 本地配置应用器" 2>/dev/null || echo "（没有新改动可提交）"
git branch -M main
git remote remove origin 2>/dev/null || true
git remote add origin "$REMOTE"
git push -u origin main
echo ""
echo "✅ 已推送。去 GitHub 仓库页 → Actions → Build IPA → Run workflow"
