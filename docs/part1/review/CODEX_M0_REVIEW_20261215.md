# Codex M0 검수

## 판정: CONDITIONAL PASS

**M1 정식 착수 전에는 시험 누락 방지, 새 체크아웃 실행 절차, 시뮬레이션 시간 규칙을 수정해야 한다.** M0의 PC 골격과 임포트 후 정상·실패·빈 시험은 재현했다. 현재 전체 시험 명령은 9건 중 한 묶음이 빠진 4건만으로도 성공한다. 실패 시 4건이 2건으로 보이는 F-6도 독립적으로 재현했다.

**Android 상태는 별도다.** 기존 APK의 정적 검사와 4KB x86_64 에뮬레이터 번역 실행을 확인했다. USB 실기기 설치·실행은 미확인으로 M0 완료 보류다. 16KB 런타임은 미실시이며 계획 M9에 남긴다. M1 작업을 실기기 확인과 병행하기로 별도 결정하더라도 U-1은 열린 상태로 유지한다.

### 기준과 검수 범위

2026-12-15 디스크의 CODEX_M0_REVIEW_PROMPT.md, evidence/M0.md, PART_1_POC_PLAN.md v1.1의 99~100·113~118행, POC_CORE_SPEC.md v1.1, USER_DECISIONS.md 113~116행 G-01과 GAME_STUDIOS_SETUP.md §5를 사용했다. 기존 기획 전체는 재심하지 않았다.

작업 트리는 시작 시 깨끗했다. c39b250 최상위에는 docs, .gitignore, .gitattributes가 있다. 91c7bcb에 M0 구현이 들어갔고 5349105는 M0.md에 줄바꿈 정규화 설명 1행만 추가했다. c39b250..5349105의 전체 diff는 565파일, 34,164행 추가, 1행 삭제다. 코드 시험은 5349105의 git archive를 저장소 밖에 풀어 진행했다. 원래 작업 트리의 무시된 APK와 과거 XML은 읽기만 했다. 아래 경로는 저장소 기준이며 명세는 docs/part1/POC_CORE_SPEC.md다.

## 항목별

| # | 판정 | 근거(파일:줄 또는 실행 결과) | 필수 수정 |
|---|---|---|---|
| 01 Godot·gdUnit4 | 조건부 적합 | game/project.godot 12~34, game/addons/gdUnit4/plugin.cfg 6. 4.8.stable.official.6b1d9928d와 6.2.3에서 임포트 후 헤드리스 시험과 Windows 부팅 성공. 최초 직접 실행은 타입 탐색 실패 | R1 |
| 02 정상 9개 | 통과 | game/tests/sim/sim_clock_test.gd 5~28의 4개, tuning_test.gd 5~38의 5개 이름이 M0_run_log.txt 5~13행과 모두 일치. 독립 2회 9/9, exit 0 | 없음 |
| 03 의도적 실패 | 통과 | game/tests/m0_selfcheck/intentional_fail_test.gd.txt를 별도 사본에서 활성화. test_must_fail 실패, 10/10, exit 100 | 없음 |
| 04 빈 스위트 | 통과 | 비어 있는 res://tests_empty_probe에서 gdUnit4 자체 0, 래퍼 2. tools/run_tests.sh 19~22 | 없음 |
| 05 F-6 | 재현 | 과거 game/reports/dbg/report_1/results.xml 2~7행 및 독립 재현에서 tests=4, 실제 testcase 2개, 실패 단언 6개, 콘솔 2/2 | R2 |
| 06 종료 코드·누락 | HIGH | tools/run_tests.sh 13~24. PIPESTATUS[0]은 엔진 실패를 전달하나 grep은 분자 한 개만 추출한다. 4/4도 전체 실행 성공으로 처리 | R1·R2 |
| 07 60Hz | HIGH | game/src/sim/sim_clock.gd 6~28, game/src/view/main.gd 16~23. 틱 길이는 일치하나 기본 상한 4, 250ms 제한·폐기 로그 없음, ms 변환 반올림. 명세 14·387행과 다름 | R3 |
| 08 튜닝 | 부분 일치 | game/config/tuning.json 4~38. 기입된 기본값은 대조 범위에서 일치한다. 누락은 아래 목록 참조 | 시간 제한은 R3, 나머지는 사용 단계에서 추가 |
| 09 APK | 정적 통과 | game/export_presets.cfg 9~10·19~28, APK 해시, aapt2·apksigner·zipalign·llvm-readelf 및 아카이브 목록을 직접 대조 | 실기기와 16KB 런타임은 별도 |
| 10 에뮬레이터 | 번역 실행 통과 | x86_64 AVD에서 libndk_translation.so, 앱 primaryCpuAbi=arm64-v8a, PAGE_SIZE=4096, Android 부팅 표식 확인 | U-1·U-2 유지 |
| 11 Game Studios | 선별 범위·고지 확인 | .claude/THIRD_PARTY_NOTICES.md 및 원본 대조. 에이전트 3개, 축약 스킬 6개, Godot 참고 문서와 보충 노트 1개 | 도구 실사용은 U-3 |
| 12 전역 변경·훅 | 부분 확인 | 프로젝트 .claude에는 agents·skills·고지만 존재. Godot 사용자 설정의 SDK 경로는 실제 존재한다. 전역 Claude 설정의 과거 동일성은 확인 불가 | 아래 권한 의견 참조 |
| 13 구조·의존성 | 적합 | sim 두 클래스는 RefCounted다. Node·Input·엔진 물리·전역 난수·View 역참조가 없다. Tuning은 JSON·파일 접근만 사용한다. 뷰가 시계를 호출한다 | 전체 시뮬레이션·순환 검사 완료로 확대하지 않는다 |
| 14 M1 착수 | 조건부 | M1의 자동 시험 증거와 틱 경계에 R1~R3이 직접 영향을 준다. G-01과 계획의 사용자 기기 설치 근거도 미충족 | 아래 완료 조건 적용 |

## 직접 실행 결과

### 시험과 PC

Windows Git Bash에서 기본 GODOT_BIN 경로의 콘솔 실행 파일을 사용했다. 임포트 명령은 저장소 사본 루트에서 Godot 콘솔에 --headless --path game --import를 전달했다. 이후 각 실행의 종료 코드를 정리 명령 전에 따로 수집했다.

| 조건 | 관찰 | 종료 코드 |
|---|---|---:|
| 새 사본에서 즉시 tools/run_tests.sh | GdUnitCmdTool.gd:5에서 GdUnitTestCIRunner 타입 미발견. debug>와 Parser Error 반복. 검수자가 해당 자식 프로세스를 중지했다 | 강제 중지 후 127, 자체 실패 코드로 간주하지 않음 |
| 임포트 후 tools/run_tests.sh 기본 대상 | 2개 묶음, 9건 통과, 실패·오류·건너뜀 0 | 0 |
| res://tests/sim/sim_clock_test.gd 명시 | 선택한 시계 묶음만 4/4 | 0 |
| 빈 디렉터리 지정 | No test cases found, abort test run! 후 래퍼가 실패 처리 | 2 |
| 의도 실패 파일 활성화 | 3개 묶음 10건, test_must_fail 1건 실패 | 100 |
| 실패 파일 비활성화 후 tuning_test.gd만 탐색 대상 밖으로 이동, 기본 명령 실행 | 정상 전체 명령인데 시계 4/4만 실행하고 성공. 명시적 부분 실행과 구분하지 못함 | 0 |
| 과거 4건 구성에 맞춰 정수 단언 3곳에 JSON float를 직접 공급한 임시 시험 | test_loads_default_file 통과, test_spec_values 실패. 나머지 두 결과 없음. 2/2, 6 failures | 100 |
| 원래 5349105 시험 파일 복원 후 직접 ./tools/run_tests.sh | 다시 9/9 | 0 |
| PC --path game --quit-after 150 --print-fps | Intel UHD 730, Vulkan Forward Mobile, Windows boot ok. WASAPI 오류 후 더미 오디오 | 0 |

정상 시험 이름은 test_one_second_is_sixty_ticks, test_large_frame_is_capped, test_negative_delta_is_ignored, test_ms_to_ticks, test_loads_default_file, test_spec_values, test_missing_key_reports_error, test_missing_file_reports_error, test_non_integer_is_rejected_by_get_int다. 항상 참인 단언은 발견하지 않았다. 다만 시계 시험 9행이 59틱도 허용하며 13~16행은 4를 직접 넘겨 기본 상한을 검사하지 않는다. 26~28행의 50·600·250ms는 올림과 반올림 결과가 같다. 튜닝 시험 12~20행은 일부 키만 검증한다.

두 스크린샷에서도 같은 피치와 플랫폼 표식을 확인했다. PC 캡처는 tick 119·59fps, Android는 tick 396·57fps다. M0_run_log.txt 39~40행의 60fps는 당시 표본이다. 이번 PC 실행은 부팅까지 재현했으며 지속 성능은 판정하지 않았다.

### F-6의 원인과 한계

과거 무시 파일 game/reports/dbg/report_1/results.xml은 tuning_test 4건 선언에 실제 결과 2개다. test_spec_values의 12~14행에서 int 단언에 float가 들어가 각 줄마다 타입과 값 오류가 두 번씩 기록됐다. 6은 실패한 시험 함수 수가 아니다. 임시 사본에서 현재 5개 중 마지막 get_int 전용 시험을 제외하고 세 입력만 get_value로 되돌린 통제 실험에서도 같은 결과를 얻었다. 당시 미커밋 소스 전체가 동일했다는 주장은 하지 않는다.

gdUnit4/src/reporters/GdUnitTestReporter.gd 23~44행은 받은 이벤트의 GUID별 통계 크기를 합산한다. reporters/console/GdUnitConsoleTestReporter.gd 196~199행은 건너뜀이 없으면 그 합계를 분자와 분모 양쪽에 넣는다. 따라서 2/2가 출력되는 이유는 확인됐다. 뒤 두 함수가 실행 전에 중단됐는지 결과 이벤트가 빠졌는지는 남은 증거만으로 구분할 수 없다. core/execution/stages/GdUnitTestSuiteExecutionStage.gd 39~41행의 중단 경로는 존재하지만 이 실행에서 해당 분기가 발생했다고 단정하지 않는다. 실패 코드는 보존됐다. 더 큰 위험은 별도 누락 실험처럼 누락된 채 성공할 수 있다는 점이다.

### Android 산출물과 실행 범위

- build/android/retro_soccer_m0_debug.apk SHA-256은 0730733061a4c95f9e15dbb9b1b3d9b67291481914ecae94875ceb5152e138bd다. 제출 로그 45행과 같다. 기존 디버그 APK로 검사했다. 커밋에서 재빌드한 바이트 동일성은 확인하지 않았다.
- SDK build-tools 36.1.0의 aapt2 dump badging에서 com.retrosoccer.poc, min 24, target 36, arm64-v8a 단일 ABI를 확인했다. 구형 aapt는 android:required 해석 오류가 있어 aapt2와 설치 후 dumpsys로 교차 확인했다. aapt2의 themed_icon 경로 누락 경고가 있었으나 부팅은 성공했다. APK 목록에 assets/config/tuning.json이 있고 tests·gdUnit4 경로는 없었다.
- apksigner verify --verbose는 서명자 1명, v2·v3 true다. zipalign -c -P 16 -v 4는 Verification successful이다. NDK llvm-readelf -lW로 libc++_shared.so와 libgodot_android.so 각 3개, 총 6개 LOAD의 정렬이 모두 0x4000임을 확인했다. 디버그 서명의 유효성만 확인했다.
- 처음 adb devices -l에는 연결 기기가 없었다. 기존 Pixel_7_Pro_API_36 AVD를 -read-only -no-snapshot으로 별도 기동해 emulator-5582에만 설치했다. Android 16, ABI 목록 x86_64,arm64-v8a, ro.dalvik.vm.native.bridge=libndk_translation.so, 설치 앱 primaryCpuAbi=arm64-v8a였다. 내부 GodotApp 직접 호출은 비공개 액티비티라 거부됐다. 보고서의 LAUNCHER 경로로 정상 부팅했고 PID 3689에서 15:33:42 Android boot ok, 확인 구간의 crash 버퍼는 비어 있었다. 재실행 렌더러는 llvmpipe였다. 확인 후 해당 에뮬레이터를 종료했다.
- **실기기 미확인, 16KB 런타임 미검증.** getconf PAGE_SIZE는 4096이다. 실제 기기 설치·부팅 로그는 U-1에 남기고, 16384 확인 후 한 경기 실행은 M9에서 별도 검증한다.

### 외부 구성·권한·저장소 위생

- [Game Studios 고정 커밋](https://github.com/Donchitos/Claude-Code-Game-Studios/tree/abc0de79d6ceb0b5d7aa693945849b3937afbe6a) 원본과 줄끝 CR 차이를 제외해 비교했다. 에이전트 3개는 일치하며 Godot 참고 폴더의 유일한 추가 파일은 PROJECT_4_8_NOTE.md다. 원본 MIT 전문이 고지에 포함돼 있다. [gdUnit4 v6.2.3](https://github.com/godot-gdunit-labs/gdUnit4/tree/v6.2.3) 소스 ZIP의 SHA-256은 8fb1a298af110be6d73067af66132bf036049deb6d5929d4a16756e18d2228bb로 고지와 일치한다. addons 비교에서 추가된 244개는 .uid 236개와 .import 8개다. 라이선스 파일이 있고 실행 소스 차이는 발견하지 않았다.
- .claude/settings.json·훅·스크립트·CLAUDE.md·production 체계와 활성 Git 훅을 발견하지 않았다. gdUnit4 내부 시험 보고용 훅은 별개다. 전역 ~/.claude/settings.json의 수정일은 12월 12일이다. 이전 해시가 없어 전역 미변경을 확증할 수 없다. Godot 사용자 editor_settings-4.8.tres 318행에 SDK 경로가 있으며 M0.md §3이 이 변경을 명시한다. 변경 전 백업과 설치 당시 SHA512 대조는 제출 로그만으로 입증되지 않는다.
- .claude/skills/gs-smoke-check/SKILL.md 5행의 Bash(timeout *)는 명시된 PC 부팅 외 다른 명령까지 포괄한다. 3개 에이전트의 Bash·Write·Edit 및 godot-specialist의 Agent도 읽기 전용 권한이 아니다. 전역 허용이나 실제 무단 실행 증거는 없다. 선택 도입 범위와 최소 권한을 구분해야 한다.
- .gitignore가 빌드·내보내기 자격증명·키스토어·시험 산출물을 제외한다. 추적 파일 목록과 변경 설정에서 원작 ROM·영상·배포 키·비밀번호를 발견하지 않았다. 모든 외부 파일의 비밀 부재를 보증하는 검사는 아니다.

## M1 착수 전 필수 수정 / 비차단 의견

### R1 · HIGH — 깨끗한 체크아웃에서 무한 대기 방지

tools/run_tests.sh 11~16행과 evidence/M0.md §2에 첫 임포트 과정이 없다. 캐시 없는 환경에서 최초 실행 전 임포트를 수행하고 실패를 전파한다. 비대화형 실행에서 디버거 입력 대기를 피하고 시간 제한을 둔다. 새 사본에서 한 번의 문서화된 절차로 9건 정상 종료, 구문 오류 시 제한 시간 내 비정상 종료를 확인한다. 실패·빈 묶음 예시의 후속 정리 명령은 셸의 마지막 종료 상태를 바꾸므로 래퍼 직후 코드를 저장한 뒤 반환한다.

### R2 · HIGH — 전체 시험 누락을 성공 처리하지 않기

tools/run_tests.sh 17~24행의 요약 문자열이 바뀌면 현재는 0건으로 간주해 실패한다. 반면 양수 일부만 보고되면 누락을 놓친다. 전체 실행은 독립된 필수 시험 목록과 이번 실행에서 생성된 XML의 실제 suite·testcase 이름을 대조한다. 이전 보고서 재사용, 결과 부재, 필수 건너뜀·누락·중복은 실패 처리한다. XML의 tests 속성만 비교하면 F-6을 놓친다. 부분 실행은 명시한 대상에 한정하고 전체 통과 증거와 구분한다. 정상 9건, 의도 실패, 빈 묶음, 한 묶음 누락, 4개 중 결과 2개를 각각 회귀 검증한다.

### R3 · HIGH — 시계의 기본 동작을 명세에 맞추기

명세 14·387행 기준으로 250ms 입력 상한, 프레임당 최대 8틱, 초과분 폐기 기록, 올림 변환을 적용한다. 현재 기본 호출에서 100ms는 6틱 대신 4틱만 처리하고 1ms는 1틱 대신 0틱으로 바뀐다. 기본 인자 경로로 100ms·1초 지연·음수·짧은 양수·연속 60회 및 폐기 로그를 시험한다. 사용자 입력 창의 현재 30·50·80ms 값은 두 변환 결과가 우연히 일치한다.

### 튜닝 누락과 비차단 사항

- 현재 JSON에 있는 입력 창, 잠금·홀드, 커브, 반지름, 중력 배율, 저항, 반발, 구름, 킥 속력·각도와 UI 기본값에서 명세와 다른 수치를 발견하지 않았다. max_frame_delta_ms와 8틱 상한은 R3와 함께 맞춘다.
- M1에서 사용하는 명세 15~18·40·198·227~236행의 피치 105×68, 골문 7.32×2.44, 기둥 반지름 0.06, 중력 기준값 9.81, stick_deadzone 0.25, ball_speed_max 40, 서브스텝 거리 계수 0.5, 골대 반발 0.6, 동시 사건 허용차 1e-9초는 현재 JSON에 없다. M1 구현 시 외부화 범위를 확인한다.
- 후속 범위인 패스 각·거리·동률 허용차, 획득 반경·트래핑 높이·시간, 드리블 오프셋·속도비·대시 분리 배율·재접촉 지연, 경기·연장·재개 시간, 카드 확률, 역할 교체·AI 반응·결정·필살기 확률, GK 반응·캐치·다운·회복·배급·도달 범위도 미등록이다(명세 251~268, 293~322, 329~356행). 이 값을 지금 전부 채우는 것은 M0 통과 조건에 추가하지 않는다.
- gs-smoke-check는 포괄적인 timeout 허용을 실제 부팅 명령으로 좁히고, 원본 에이전트의 넓은 도구 범위는 사용 전에 확인하는 편이 좋다. Game Studios 실사용·전체 순환 검사·지속 FPS는 이번에 입증하지 않았다.