# Claude Code Game Studios 도입 검토와 설정 계획

> 작성 2026-12-15 · 상태: **M0에서 선별 도입 적용 완료**(§5안 그대로, 증거 `evidence/M0.md` §3). 축약 스킬은 내장 `/code-review`와 충돌을 피하려고 `gs-` 접두어를 붙였다.
> 검토 방법: 별도 임시 경로(Claude 세션 스크래치 폴더)에 저장소를 clone만 하고 파일을 읽었다. 스크립트·훅·스킬은 **실행하지 않았다**. `~/.claude` 전역 설정과 `retro-soccer/`에는 쓰지 않았다.

---

## 1. 검토 대상
| 항목 | 내용 |
|---|---|
| 저장소 | https://github.com/Donchitos/Claude-Code-Game-Studios |
| 버전 | **v1.3.0**, 커밋 `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`(2026-11-09, "Release 1.3.0 — make me a game") |
| 라이선스 | **MIT**(Copyright (c) 2026 Donchitos). 저작권 고지 유지 조건 |
| 구성 | 에이전트 49개(Godot 전용 5), 스킬 75개(+별칭 3), 훅 스크립트 18개(설정 연결 15), `.claude/scripts` 54개, 규칙 14개, `.claude/settings.json` 1개 |

## 2. 공식 설치 절차
- 별도 설치 스크립트가 없다. **저장소 전체를 새 게임 프로젝트로 clone하거나 템플릿으로 쓰고**, 그 루트에서 `claude`를 실행한다(README 104~141행).
- 필수: Git, Claude Code, **Python 3**, **Bash**(Windows는 Git for Windows), Chrome/Edge(`/prototype`용). 권장: Node.js, jq.
- 시작 명령: `/start`, `/prototype`, `/setup-engine godot <버전>`, `/project-stage-detect`(기존 프로젝트 분석), `/adopt`.
- **기존 프로젝트에 `.claude`만 복사하는 공식 절차는 없다.**

## 3. 안전성 검토 결과
| 항목 | 결과 |
|---|---|
| 권한 기본 모드 | `default`(매번 확인). 우회(bypass) 설정 없음 |
| 허용 목록 | 좁음: 특정 `.claude/scripts/*.sh`, `python -m pytest` 등. `Bash(*)`·전역 WebFetch·전역 쓰기 허용 없음 |
| 거부 목록 | 넓음: `rm -rf` 변형, 강제 push, `reset --hard`, `sudo`, `.env` 접근 등 |
| 스킬별 권한 확장 | 스킬 실행 중에만 적용: Write(65개 스킬), `git add`/`git commit`(story-done, cut — 사용자 확인 후), `godot --headless *`(smoke-check), npm 설치(setup-engine, prototype), WebFetch/WebSearch(setup-engine) |
| 훅 | 세션 시작 출력, commit/push 명령 검사(조건부 차단), 쓰기 경고, `design/`·`docs/architecture/` 등의 40KB 초과 파일 offset 없는 Read 거부, 에셋 JSON 검증, `production/session-logs/`에 로그 추가, Windows 풍선 알림 |
| 네트워크 | 하루 1회 GitHub 릴리스 API GET(업데이트 확인). `updates.check: false`로 끌 수 있음. 텔레메트리 없음 |
| 프로젝트 밖 접근 | 쓰기: `$HOME/.cache/claude-code-game-studios/` 캐시 1개. 읽기: `/prototype`의 참조 이미지 추출이 `~/.claude/projects/*/<세션>.jsonl`을 읽음 |
| 자동 커밋·push | 훅에는 없음. push 스킬 없음 |
| 판정 | **악성 징후 없음.** 주된 위험은 규모와 침습성(모든 도구 호출에 개입하는 훅 15개, 루트 CLAUDE.md 운영 규칙, `production/` 레이아웃 강제) |

## 4. 호환성
| 항목 | 결과 | 영향 |
|---|---|---|
| Godot 버전 | 기준 **4.7**(최신 패치 4.7.2). **4.8 언급 없음**. README 스스로 "Godot 엔진 경로는 아직 시연되지 않음"이라고 밝힘 | 4.8 호환은 **미검증** → M0에서 확인 |
| 테스트 프레임워크 | **gdUnit4 전제**(4.7.2 + gdUnit4 6.2.2에서 검증했다고 기재). 헤드리스 명령 제공 | PoC 테스트 프레임워크를 gdUnit4로 정렬. 4.8 동작은 M0에서 확인, 실패 시 GUT |
| 엔진 레퍼런스 | Godot 문서 약 460줄(4.7 기준) | 4.8 변경분은 공식 문서로 보충 |
| Windows | 훅은 Git Bash의 `bash` 필요(없으면 조용히 꺼짐). **Python 3 필요**. 이 PC의 `python`은 MS Store 스텁으로 실제 Python이 없음(PART 0 작업 중 확인) | 스킬 대부분이 `yaml-helper.sh` → python을 호출하므로 **그대로는 동작하지 않을 가능성이 큼** |
| 기존 문서와의 충돌 | 현재 `retro-soccer/`에는 `docs/part0`, `docs/part1`만 있어 파일명 직접 충돌은 없음. 그러나 통째로 복사하면 `docs/CLAUDE.md`·`design/`·`production/` 규칙이 기존 PART 문서 체계와 섞임 | 통째 도입 비권장 |

## 5. 결정안 [설계안] — "선별 도입"
전체 스튜디오 조직은 도입하지 않는다(T-07). 실제 Game Studios의 구성요소를 **검토한 것만** 프로젝트 범위로 가져와 쓴다.

### 5.1 도입 방식
1. **샌드박스**: 원본은 프로젝트 밖 별도 경로(예: `V:/intellij/ccgs-sandbox`, 커밋 `abc0de7` 고정)에 둔다. 체험이 필요하면 그 폴더 안에서만 `claude`를 실행하고 `updates.check: false`로 둔다.
2. **프로젝트 적용**: `retro-soccer/.claude/agents/`, `retro-soccer/.claude/skills/`에 아래 목록만 복사하거나 축약본을 만든다. **전역 `~/.claude`에는 넣지 않는다.**
3. **복사하지 않는 것**: `.claude/settings.json`, 훅 전체, 루트·중첩 CLAUDE.md, `production/` 체계, 팀 오케스트레이션 스킬.
4. **출처 표기**: 복사·축약한 파일 머리에 원본 경로·커밋·MIT 고지를 남긴다(`.claude/THIRD_PARTY_NOTICES.md`).
5. 줄바꿈: `.sh`를 복사하면 LF 유지.

### 5.2 사용할 구성요소
| 원본 | 용도 | 적용 형태 |
|---|---|---|
| 에이전트 `godot-gdscript-specialist` | GDScript 구현 보조·리뷰 | 그대로 복사(4.8 차이는 프로젝트 문서로 보충) |
| 에이전트 `godot-specialist` | 엔진 기능·내보내기 문제 | 그대로 복사 |
| 에이전트 `qa-tester` | 시험 시나리오 작성 | 그대로 복사 |
| 스킬 `test-setup` | gdUnit4 테스트 폴더·러너 구성 | **축약본**(python·yaml-helper 의존 제거) |
| 스킬 `smoke-check` | 헤드리스 스모크 게이트 | 축약본 |
| 스킬 `regression-suite` | 고친 버그의 회귀 테스트 누락 탐지 | 축약본 |
| 스킬 `test-evidence-review` | 테스트 단언(assertion) 품질 검토 | 축약본 |
| 스킬 `code-review` | 코딩 표준·테스트 용이성 리뷰 | 축약본 |
| 스킬 `bug-report` | 구조화된 버그 기록 | 축약본 |
| `docs/engine-reference/godot/` | 엔진 참고 | 프로젝트 `docs/engine-reference/`로 복사 + 4.8 보충 |

과하다고 판단해 쓰지 않는 것: `team-*` 10종, 스프린트·마일스톤·출시·운영 스킬, 커뮤니티·분석·경제 에이전트, 웹 우선 `/prototype`.

### 5.3 워크플로 연결
| 단계 | 사용 |
|---|---|
| M0 | `test-setup` 축약본으로 gdUnit4 구성, `smoke-check`로 빈 스위트·의도적 실패 검출 확인 |
| M1~M10 구현 | `godot-gdscript-specialist`로 구현, `qa-tester`로 `POC_CORE_SPEC.md` 기반 시나리오 작성 |
| 마일스톤 종료 | `test-evidence-review` → `code-review` → Codex 독립 검수 |
| 버그 수정 | `bug-report` 기록 → 수정 → `regression-suite`로 회귀 테스트 추가 확인 |

**검수 독립성**: Game Studios의 에이전트·스킬은 Claude Code 쪽 도구다. 기대값은 `POC_CORE_SPEC.md`의 사전 정의 값과 수식 해에서 가져오고, 같은 도구가 구현과 기대값을 동시에 만들지 않게 한다. 독립 검수는 계속 Codex가 한다.

## 6. 적용 전 확인 사항 (M0 작업)
| # | 확인 | 실패 시 |
|---|---|---|
| 1 | Godot 4.8에서 gdUnit4 최신판 헤드리스 실행, 빈 스위트·의도적 실패가 각각 실패로 검출 | GUT로 대체 |
| 2 | gdUnit4 설치를 사용자 에디터 작업 없이(공식 릴리스 압축본을 `addons/`에 배치) 할 수 있는지, 라이선스 원문 확인 | 사용자 1회 설치 요청 |
| 3 | 축약 스킬이 python 없이 동작 | Python 3 설치 여부를 사용자에게 문의(설치는 사용자 승인 사항) |
| 4 | 복사한 파일의 MIT 고지 | — |

## 7. 사용자 결정 필요
- 위 "선별 도입"안 승인 여부(대안: 샌드박스 체험만 하고 프로젝트에는 미적용 / 템플릿 전체 도입 — 비권장).
- 프로젝트 `.claude/` 폴더 생성과 그 안의 설정은 개발 착수 승인 후에 한다.
