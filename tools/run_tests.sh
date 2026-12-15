#!/usr/bin/env bash
# gdUnit4 헤드리스 시험 실행기 (M0.1: R1 새 체크아웃·무한 대기 방지, R2 누락·거짓 성공 검출).
#
# 사용법(저장소 어디서든):
#   tools/run_tests.sh                       전체 실행. 통과 시 FULL_PASS
#   tools/run_tests.sh --partial <res://…>…  명시한 대상만 실행. 통과해도 PARTIAL(전체 검증 아님)
#   tools/run_tests.sh --update-manifest     시험 소스를 스캔해 game/tests/TEST_MANIFEST.txt 갱신(diff를 커밋)
#   tools/run_tests.sh --verify-xml <xml> [--partial <res://…>]  이미 있는 결과 XML만 검증(도구 자체 시험용)
#
# 환경 변수: GODOT_BIN(Godot 4.8 콘솔 실행 파일), TEST_TIMEOUT(초, 기본 600), IMPORT_TIMEOUT(초, 기본 300)
#            RUN_TESTS_FAULT=delete_report|corrupt_report  (도구 자체 시험용 결함 주입. 평소 사용 금지)
#            RUN_TESTS_GDUNIT_FAILFAST=1  (진단용: gdUnit4 기본 fail-fast 유지. F-6 재현용, 평소 사용 금지)
#
# 종료 코드: 0 통과 · 2 기대 시험 0건 · 3 대조 실패 · 4 임포트 실패 · 5 시간 초과(강제 종료)
#            · 6 결과 보고서 없음·손상 · 7 시험 프로세스 비정상 종료 · 64 사용법 · 그 밖의 0 아닌 값 = gdUnit4 종료 코드(100 = 시험 실패)
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME="$ROOT/game"
GODOT_BIN="${GODOT_BIN:-V:/intellij/tools/godot/4.8-stable/Godot_v4.8-stable_win64_console.exe}"
TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
IMPORT_TIMEOUT="${IMPORT_TIMEOUT:-300}"
VERIFY_TIMEOUT=120

say() { echo "[run_tests] $*"; }

MODE="full"; TARGETS=(); VERIFY_XML=""
while [ $# -gt 0 ]; do
  case "$1" in
    --partial) MODE="partial"; shift
               while [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; do TARGETS+=("$1"); shift; done ;;
    --update-manifest) MODE="update"; shift ;;
    --verify-xml) VERIFY_XML="${2:-}"; shift 2 ;;
    *) say "사용법 오류: 알 수 없는 인자 '$1' (부분 실행은 --partial <res://경로>)"; exit 64 ;;
  esac
done
if [ "$MODE" = "partial" ] && [ ${#TARGETS[@]} -eq 0 ]; then say "사용법 오류: --partial 뒤에 대상이 없다"; exit 64; fi
if [ ! -f "$GODOT_BIN" ]; then say "Godot 실행 파일 없음: $GODOT_BIN (GODOT_BIN 지정)"; exit 64; fi

# Godot 실행. stdin을 닫아 입력 대기를 막고, timeout으로 상한을 둔다(-d 로컬 디버거는 쓰지 않는다: R1 근본 원인).
# gdUnit4 CLI는 기본이 fail-fast(첫 실패 뒤 그 묶음의 남은 시험을 실행·보고하지 않음, GdUnitTestCIRunner.gd:107). -c로 끈다(F-6 원인).
godot_run() { local limit="$1"; shift; timeout -k 10 "$limit" "$GODOT_BIN" "$@" < /dev/null; }

# ---- 1. 임포트(새 체크아웃 초기화: .godot/ 클래스 캐시 생성) ----
import_project() {
  say "임포트(클래스 캐시 생성) 시작"
  godot_run "$IMPORT_TIMEOUT" --headless --path "$GAME" --import > "$1" 2>&1
  local c=$?
  if [ $c -eq 124 ] || [ $c -eq 137 ]; then say "임포트 시간 초과(${IMPORT_TIMEOUT}s)"; tail -20 "$1"; exit 5; fi
  if [ $c -ne 0 ]; then say "임포트 실패 exit=$c"; tail -20 "$1"; exit 4; fi
  if ! grep -q "GdUnitTestCIRunner" "$GAME/.godot/global_script_class_cache.cfg" 2>/dev/null; then
    say "임포트 후 클래스 캐시에 GdUnitTestCIRunner 없음"; exit 4
  fi
}

verify() { # $1=xml $2=summary, 나머지=추가 인자
  local xml="$1" summary="$2"; shift 2
  godot_run "$VERIFY_TIMEOUT" --headless --path "$GAME" -s res://tools/verify_test_run.gd -- \
    --verify --xml "$xml" --summary "$summary" "$@" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -E "^\[verify\]|SCRIPT ERROR|Parse Error"
  return "${PIPESTATUS[0]}"
}

partial_args() { local a=(); for t in "${TARGETS[@]}"; do a+=(--target "$t"); done; echo "${a[@]}"; }

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT

if [ "$MODE" = "update" ]; then
  import_project "$WORK/import.log"
  godot_run "$VERIFY_TIMEOUT" --headless --path "$GAME" -s res://tools/verify_test_run.gd -- --write-manifest 2>&1 | grep "^\[verify\]"
  exit "${PIPESTATUS[0]}"
fi

if [ -n "$VERIFY_XML" ]; then
  import_project "$WORK/import.log"
  if [ "$MODE" = "partial" ]; then verify "$VERIFY_XML" "$WORK/summary.json" --mode partial $(partial_args)
  else verify "$VERIFY_XML" "$WORK/summary.json" --mode full; fi
  exit $?
fi

import_project "$WORK/import.log"

# ---- 2. 이번 실행 전용 보고서 폴더(이전 보고서 재사용 방지) ----
RUN_ID="$(date +%Y%m%d_%H%M%S)_$$"
REPORT_REL="reports/run_$RUN_ID"
REPORT_DIR="$GAME/$REPORT_REL"
if [ -e "$REPORT_DIR" ]; then say "보고서 폴더가 이미 있음: $REPORT_DIR"; exit 6; fi

if [ "$MODE" = "full" ]; then GD_TARGETS=(-a res://tests); else GD_TARGETS=(); for t in "${TARGETS[@]}"; do GD_TARGETS+=(-a "$t"); done; fi

# ---- 3. gdUnit4 실행 ----
FAILFAST_FLAG="-c"; [ "${RUN_TESTS_GDUNIT_FAILFAST:-0}" = "1" ] && FAILFAST_FLAG=""  # 진단용(F-6 재현). 평소 사용 금지
say "mode=$MODE 시험 실행(제한 ${TEST_TIMEOUT}s) → $REPORT_REL"
LOG="$WORK/gdunit.log"
godot_run "$TEST_TIMEOUT" --headless --path "$GAME" -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  "${GD_TARGETS[@]}" $FAILFAST_FLAG --ignoreHeadlessMode -rd "$REPORT_REL" > "$LOG" 2>&1
GD_CODE=$?
sed 's/\x1b\[[0-9;]*m//g' "$LOG" | grep -E " PASSED | FAILED | SKIPPED|ERRORS|Statistics|Overall Summary|Executed test|No test cases|SCRIPT ERROR|Parse Error|Exit code"

if [ $GD_CODE -eq 124 ] || [ $GD_CODE -eq 137 ]; then
  say "실패: 시간 초과로 시험 프로세스를 강제 종료했다(${TEST_TIMEOUT}s, exit=$GD_CODE)"; exit 5
fi
if [ $GD_CODE -ne 0 ] && [ $GD_CODE -ne 100 ] && [ $GD_CODE -ne 101 ] && ! grep -q "Exit code:" "$LOG"; then
  say "실패: 시험 프로세스가 결과 집계 전에 비정상 종료했다(exit=$GD_CODE)"; NOEND=1
else NOEND=0; fi

# ---- 4. 결과 보고서 찾기 ----
shopt -s nullglob; REPORTS=("$REPORT_DIR"/report_*/results.xml); shopt -u nullglob
XML="$REPORT_DIR/report_1/results.xml"
if [ ${#REPORTS[@]} -gt 1 ]; then say "실패: 한 실행에 결과 보고서가 ${#REPORTS[@]}개"; exit 6; fi
case "${RUN_TESTS_FAULT:-}" in
  delete_report) say "[결함 주입] 결과 보고서 삭제"; rm -f "$XML" ;;
  corrupt_report) say "[결함 주입] 결과 보고서 절반 절단"; head -c "$(( $(stat -c%s "$XML") / 2 ))" "$XML" > "$WORK/cut.xml" && cp "$WORK/cut.xml" "$XML" ;;
esac

# ---- 5. 기대 목록과 대조 ----
SUMMARY="$REPORT_DIR/verify_summary.json"
mkdir -p "$REPORT_DIR"
if [ "$MODE" = "full" ]; then verify "$XML" "$SUMMARY" --mode full; else verify "$XML" "$SUMMARY" --mode partial $(partial_args); fi
V_CODE=$?

# ---- 6. 판정 ----
if [ $NOEND -eq 1 ]; then FINAL=7
elif [ $GD_CODE -ne 0 ]; then FINAL=$GD_CODE
else FINAL=$V_CODE; fi
if [ $FINAL -eq 0 ] && [ $V_CODE -ne 0 ]; then FINAL=$V_CODE; fi

if [ $FINAL -eq 0 ] && [ "$MODE" = "full" ]; then
  say "판정 FULL_PASS (gdUnit4 exit=$GD_CODE, verify=$V_CODE, 보고서 $REPORT_REL)"
elif [ $FINAL -eq 0 ]; then
  say "판정 PARTIAL_PASS — 부분 실행이며 전체 검증 통과가 아니다 (대상: ${TARGETS[*]})"
else
  say "판정 FAIL exit=$FINAL (gdUnit4 exit=$GD_CODE, verify=$V_CODE, 보고서 $REPORT_REL)"
fi
exit $FINAL
