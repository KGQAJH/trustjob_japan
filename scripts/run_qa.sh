#!/bin/bash

# ===========================================
# TrustJob QA 실행 스크립트
# ===========================================

PROJECT_ROOT="$(dirname "$0")/.."
cd "$PROJECT_ROOT"

echo "=========================================="
echo "TrustJob QA 실행"
echo "패키지: com.itlab.saet.qa"
echo "앱이름: 사잇 QA"
echo "=========================================="

echo ""
echo "[Flutter 실행 중...]"

flutter run \
    --flavor qa \
    -t lib/main_qa.dart
