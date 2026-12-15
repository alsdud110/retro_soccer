#!/usr/bin/env bash
# gdUnit4 헤드리스 시험 실행기 (M0).
# gdUnit4 단독으로는 "시험 0건"을 성공(exit 0)으로 끝내므로, 실행된 시험 수가
# 0이면 실패(exit 2)로 바꾼다. 사용법: tools/run_tests.sh [res://경로] [보고서 폴더]
# 환경 변수 GODOT_BIN: Godot 4.8 콘솔 실행 파일 경로.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-V:/intellij/tools/godot/4.8-stable/Godot_v4.8-stable_win64_console.exe}"
TARGET="${1:-res://tests}"
REPORT_DIR="${2:-reports/run}"
LOG="$(mktemp)"
cd "$ROOT/game" || exit 3
"$GODOT_BIN" --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a "$TARGET" --ignoreHeadlessMode -rd "$REPORT_DIR" 2>&1 \
  | sed 's/\x1b\[[0-9;]*m//g' | tee "$LOG"
CODE=${PIPESTATUS[0]}
EXECUTED=$(grep -oE "Executed test cases : \([0-9]+/" "$LOG" | grep -oE "[0-9]+" | tail -1)
rm -f "$LOG"
if [ "$CODE" -eq 0 ] && [ "${EXECUTED:-0}" -eq 0 ]; then
  echo "[run_tests] 실패: 실행된 시험이 0건이다(빈 시험 묶음)."
  exit 2
fi
echo "[run_tests] gdUnit4 exit=$CODE, executed=${EXECUTED:-0}"
exit "$CODE"
