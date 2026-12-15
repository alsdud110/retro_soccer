#!/usr/bin/env bash
# 시험 실행기 자체 시험 (M0.1 R1·R2·R3 검증). 매번 저장소 밖 임시 폴더에 "새 체크아웃"을 만들어
# (.godot/ 캐시 없음) tools/run_tests.sh가 각 상황에서 기대한 종료 코드를 내는지 확인한다.
#
# 사용법: tools/selftest_runner.sh [로그 파일]
#   기준선(9건) 시나리오: 커밋 5349105의 시험 + 현재 실행기
#   현재 시나리오: 현재 작업 트리(커밋 전 변경 포함, 무시 파일 제외)
# 종료 코드: 0 모든 시나리오가 기대와 일치, 1 하나라도 불일치
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="${1:-/dev/stdout}"
BASE_COMMIT="5349105"
TMP_ROOT="$(mktemp -d)"
PASS=0; FAIL=0; ROWS=()

log() { echo "$*" >> "$LOG"; }
[ "$LOG" != "/dev/stdout" ] && : > "$LOG"

make_tree() { # $1=dest $2=worktree|<commit>
  mkdir -p "$1"
  if [ "$2" = "worktree" ]; then
    (cd "$ROOT" && git ls-files -co --exclude-standard -z | tar --null -T - -cf -) | tar -xf - -C "$1"
  else
    (cd "$ROOT" && git archive "$2") | tar -xf - -C "$1"
    cp "$ROOT/tools/run_tests.sh" "$1/tools/run_tests.sh"
    mkdir -p "$1/game/tools" && cp "$ROOT/game/tools/verify_test_run.gd" "$1/game/tools/"
  fi
  (cd "$1" && git init -q && git add -A && git -c user.name=selftest -c user.email=selftest@localhost commit -qm base)
}

reset_tree() { (cd "$1" && git reset -q --hard && git clean -fdq); }

# $1=트리 $2=ID $3=설명 $4=기대(코드 또는 "nonzero") $5=출력에 있어야 할 문자열(없으면 "") 나머지=명령
scenario() {
  local tree="$1" id="$2" desc="$3" expect="$4" must="$5"; shift 5
  log ""; log "=================== $id: $desc"; log "\$ $*"
  local out; out="$(cd "$tree" && START=$(date +%s); "$@" 2>&1; echo "__EXIT=$?"; echo "__SEC=$(( $(date +%s) - START ))")"
  local code; code="$(echo "$out" | grep -oE "__EXIT=[0-9]+" | tail -1 | cut -d= -f2)"
  local sec; sec="$(echo "$out" | grep -oE "__SEC=[0-9]+" | tail -1 | cut -d= -f2)"
  echo "$out" | grep -vE "^__(EXIT|SEC)=" >> "$LOG"
  local ok=1
  if [ "$expect" = "nonzero" ]; then [ "$code" != "0" ] || ok=0; else [ "$code" = "$expect" ] || ok=0; fi
  if [ -n "$must" ] && ! echo "$out" | grep -qF -- "$must"; then ok=0; fi
  if echo "$out" | grep -q "debug>"; then ok=0; log "!! debug> 프롬프트 발견"; fi
  local verdict; if [ $ok -eq 1 ]; then verdict="OK"; PASS=$((PASS+1)); else verdict="MISMATCH"; FAIL=$((FAIL+1)); fi
  log "--> exit=$code (기대 $expect${must:+, 출력 '$must'}) ${sec}s $verdict"
  ROWS+=("| $id | $desc | $expect | $code | ${sec}s | $verdict |")
}

R=tools/run_tests.sh

# 정상 실행 결과 XML에서 결함 XML을 만든다(도구 자체 시험용).
last_pass_xml() { grep -l "FULL_PASS" "$C"/game/reports/run_*/verify_summary.json | head -1 | sed "s#verify_summary.json#report_1/results.xml#"; }
prep_xml_f6() {  # tuning_test 묶음에서 testcase 2개 삭제(선언 tests=5는 유지)
  awk "/<testcase name=\"test_missing/{skip=1} skip&&/<\\/testcase>/{skip=0;next} !skip" "$(last_pass_xml)" > "$TMP_ROOT/f6.xml"
}
prep_xml_dup() {  # test_loads_default_file을 한 번 더 넣고 묶음·루트 tests 집계도 +1로 맞춘다
  awk "{print} /<testcase name=\"test_loads_default_file\"/{d=1} d&&/<\\/testcase>/{print \"<testcase name=\\\"test_loads_default_file\\\" classname=\\\"tuning_test\\\" time=\\\"0.0\\\"><\\/testcase>\"; d=0}" "$(last_pass_xml)" \
    | sed -E "s/(name=\"tuning_test\" package=\"tests\\/sim\"[^>]*) tests=\"5\"/\\1 tests=\"6\"/; s/(<testsuites [^>]*) tests=\"([0-9]+)\"/\\1 tests=\"__ROOT__\"/" > "$TMP_ROOT/dup.xml"
  local n; n=$(grep -c "<testcase " "$TMP_ROOT/dup.xml"); sed -i "s/__ROOT__/$n/" "$TMP_ROOT/dup.xml"
}

# ================= 기준선: 9건 =================
B="$TMP_ROOT/base9"; make_tree "$B" "$BASE_COMMIT"
(cd "$B" && $R --update-manifest > /dev/null 2>&1 && git add -A && git -c user.name=s -c user.email=s@l commit -qm manifest)
rm -rf "$B/game/.godot" "$B/game/reports"   # 다시 새 체크아웃 상태로
scenario "$B" B1 "기준선 새 체크아웃 전체 9건(임포트 자동)" 0 "기대=9 실행=9" $R
reset_tree "$B"
scenario "$B" B2 "기준선 9건 중 4건만 실행(tuning_test.gd를 탐색 경로 밖으로 이동)" 3 "실행되지 않은 기대 시험 5건" \
  bash -c "mkdir -p game/_moved && git mv game/tests/sim/tuning_test.gd game/_moved/ && $R"
reset_tree "$B"

# ================= 현재 트리 =================
C="$TMP_ROOT/cur"; make_tree "$C" worktree
scenario "$C" R1a "새 체크아웃(.godot 없음) 첫 실행 전체" 0 "판정 FULL_PASS" bash -c "test ! -d game/.godot && $R"
reset_tree "$C"
scenario "$C" R1b "구문 오류 시험 파일: 대기 없이 제한 시간 안 실패" nonzero "판정 FAIL" \
  bash -c "printf 'extends GdUnitTestSuite\nfunc test_broken() -> void:\n\tvar x = = 1\n' > game/tests/sim/broken_test.gd && TEST_TIMEOUT=120 $R"
reset_tree "$C"
scenario "$C" S1 "전체 정상 실행" 0 "판정 FULL_PASS" $R
scenario "$C" S2 "전체 중 한 묶음만 실행(tuning_test.gd 이동)" 3 "실행되지 않은 기대 시험 5건" \
  bash -c "mkdir -p game/_moved && git mv game/tests/sim/tuning_test.gd game/_moved/ && $R"
reset_tree "$C"
prep_xml_f6
scenario "$C" S2b "F-6 형태: 묶음 선언 5건·결과 3건인 XML" 3 "집계 불일치" $R --verify-xml "$TMP_ROOT/f6.xml"
scenario "$C" S3 "의도적 실패 시험(나머지 19건도 모두 실행)" 100 "기대=19 실행=20" \
  bash -c "cp game/tests/m0_selfcheck/intentional_fail_test.gd.txt game/tests/m0_selfcheck/intentional_fail_test.gd && $R"
reset_tree "$C"
scenario "$C" S4a "빈 시험 묶음(부분 실행 대상이 빈 폴더)" 2 "기대 시험 0건" \
  bash -c "mkdir -p game/tests_empty_probe && $R --partial res://tests_empty_probe"
reset_tree "$C"
scenario "$C" S4b "시험이 하나도 없는 전체 실행(매니페스트도 빈 상태)" 2 "기대 시험 0건" \
  bash -c "git rm -rq game/tests/sim && $R --update-manifest && $R"
reset_tree "$C"
scenario "$C" S5a "시험 중 프로세스 강제 종료(OS.kill 자기 자신)" nonzero "판정 FAIL" \
  bash -c "printf 'extends GdUnitTestSuite\nfunc test_kill_self() -> void:\n\tOS.kill(OS.get_process_id())\n' > game/tests/sim/kill_test.gd && $R --update-manifest && $R"
reset_tree "$C"
scenario "$C" S5b "시험 무한 루프 → 시간 초과 강제 종료" 5 "시간 초과" \
  bash -c "printf 'extends GdUnitTestSuite\nfunc test_hang() -> void:\n\twhile true:\n\t\tpass\n' > game/tests/sim/hang_test.gd && $R --update-manifest && TEST_TIMEOUT=30 $R"
reset_tree "$C"
scenario "$C" S6a "결과 보고서 누락(실행 뒤 삭제)" 6 "결과 보고서 없음" env RUN_TESTS_FAULT=delete_report $R
scenario "$C" S6b "결과 보고서 손상(절반 절단)" 6 "결과 보고서 손상" env RUN_TESTS_FAULT=corrupt_report $R
scenario "$C" S6c "존재하지 않는 보고서 검증" 6 "결과 보고서 없음" $R --verify-xml "$TMP_ROOT/nope.xml"
scenario "$C" S7 "명시적 부분 실행(sim_clock_test.gd)" 0 "판정 PARTIAL_PASS" $R --partial res://tests/sim/sim_clock_test.gd
scenario "$C" S7b "부분 실행 요약 파일이 전체 통과로 기록되지 않음" 0 "PARTIAL_PASS_NOT_FULL_VERIFICATION" \
  bash -c "cat \$(ls -td game/reports/run_*/ | head -1)verify_summary.json"
scenario "$C" S7c "대상 없이 경로만 준 실행은 거부(전체로 오인 방지)" 64 "사용법 오류" $R res://tests/sim/sim_clock_test.gd
scenario "$C" S8a "신규 시험 추가, 매니페스트 미갱신 → 실패" 3 "매니페스트에 없는 시험 소스 1건" \
  bash -c "printf 'extends GdUnitTestSuite\nfunc test_new_probe() -> void:\n\tassert_int(2 + 2).is_equal(4)\n' > game/tests/sim/zz_probe_test.gd && $R"
scenario "$C" S8b "매니페스트 갱신 후 신규 시험까지 전체 통과" 0 "zz_probe_test.gd > test_new_probe PASSED" \
  bash -c "$R --update-manifest && $R"
reset_tree "$C"
prep_xml_dup
scenario "$C" S9 "중복 실행된 testcase가 있는 XML(집계는 맞춤)" 3 "중복 실행" $R --verify-xml "$TMP_ROOT/dup.xml"
scenario "$C" S10 "의도하지 않은 건너뜀(do_skip) 시험" nonzero "판정 FAIL" \
  bash -c "printf 'extends GdUnitTestSuite\nfunc test_skipped_one(do_skip := true) -> void:\n\tassert_int(1).is_equal(1)\n' > game/tests/sim/skip_test.gd && $R --update-manifest && $R"
reset_tree "$C"
scenario "$C" R3 "R3 회귀 시험이 수정 전 동작(프레임당 4틱·250ms 상한 없음·반올림 변환)을 검출" 100 "기대=14 실행=14" \
  bash -c "sed -i -e 's/DEFAULT_MAX_TICKS_PER_FRAME: int = 8/DEFAULT_MAX_TICKS_PER_FRAME: int = 4/' -e 's/DEFAULT_MAX_FRAME_DELTA_MS: float = 250.0/DEFAULT_MAX_FRAME_DELTA_MS: float = 1.0e9/' -e 's/return int(ceil(ms \/ SPEC_TICK_MS))/return int(round(ms * TICK_HZ \/ 1000.0))/' game/src/sim/sim_clock.gd && grep -c 'int = 4\\|1.0e9\\|round(ms' game/src/sim/sim_clock.gd && $R --partial res://tests/sim/sim_clock_test.gd"
reset_tree "$C"
scenario "$C" F6 "F-6 재현: gdUnit4 기본 fail-fast에서는 실패 묶음 결과가 빠지지만 검증기가 검출" 100 "실행되지 않은 기대 시험 13건" \
  bash -c "sed -i -e 's/DEFAULT_MAX_TICKS_PER_FRAME: int = 8/DEFAULT_MAX_TICKS_PER_FRAME: int = 4/' game/src/sim/sim_clock.gd && RUN_TESTS_GDUNIT_FAILFAST=1 $R --partial res://tests/sim/sim_clock_test.gd"
reset_tree "$C"

log ""; log "=================== 요약"
log "| ID | 상황 | 기대 exit | 실제 exit | 시간 | 판정 |"; log "|---|---|---|---|---|---|"
for r in "${ROWS[@]}"; do log "$r"; done
log "일치 $PASS / 불일치 $FAIL"
rm -rf "$TMP_ROOT"
[ $FAIL -eq 0 ]
