# Codex 독립 검수 결과 (2026-12-15)

## 0. 총평

- 판정 **CONDITIONAL PASS — 필수 수정 후 개발 착수 가능**
- CRITICAL 0 / HIGH 7 / MEDIUM 8 / LOW 2
- 착수 전 C01~C07을 문서에 반영하고 U0 승인을 받는다. 지금 필요한 것은 동작 규칙과 시험 기준의 확정이다. 구현 결과와 실기기 증거는 해당 마일스톤에서 확인한다. MEDIUM은 M0 완료 전 계획에 반영한다.
- 기존 docs의 Markdown 24개를 대상으로 했다. 아래 경로는 docs 기준이며 줄 번호는 검수 시점의 1부터 센 물리 행이다. USER_DECISIONS.md 23~84행을 기준으로 삼고 초안과 과거 검수는 출처 추적에 사용했다. CHANGELOG 3~13행의 변경 선언만으로 반영을 인정하지 않았다.
- Godot 4.8 출시는 확인했다. 원작의 전체 인원과 일부 입력 근거는 검증 불가다. U1의 동일 능력치·무제한 사용·성장 금지, U2의 게임 내 국기 사용, U3의 세르비아 대체와 영국 두 팀 유지, U5의 무구매 원칙은 현행 계획에서 뒤집히지 않았다. 과거 제안의 잔존과 실제 결정 위반은 구별했다.

## 1. 지적 사항

| ID | 심각도 | 항목 | 대상 파일 및 줄 번호 | 문제 내용 | 구체적인 근거 | 권장 수정 방안 | 수정 후 검증 방법 |
|---|---|---|---|---|---|---|---|
| C01 | HIGH|R1·R3|part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:27–28,87–90,101–102 / part0/PART_0_5_REPORT.md:18|게이지 부재와 횟수 무제한을 묶어 복수 확인으로 승격했다.|상세 102행은 G1 단독이다. 인용된 횟수 문구만으로 충전 조건까지 배제할 수 없다. 속도 일치도 전체 능력치 동일의 충분조건이 아니다.|기사 진술·출시판 관찰·U1 요구를 분리한다. 무제한과 동일 능력치는 설계 요구로 유지한다.|원문을 못 읽어도 요약과 상세의 항목별 근거 수가 같고 미확인 항목이 승격되지 않아야 한다. |
| C02 | HIGH|R4·R9|part1/PART_1_POC_PLAN.md:28–33,72,81,117,120 / part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:140–147 / part0/PART_0_TECHNICAL_FEASIBILITY.md:147|동시 입력을 단타·홀드·연타와 구분할 규칙이 없다.|A→AB→ABC는 세 명령의 접두열이다. B는 패스·원투·중립 리프팅과 겹친다. 8방향만 명시돼 중립과 별도 대시 버튼도 불명확하다.|중립, 틱 안의 입력 순서, 조합 대기창, 세 버튼 우선, 단타 확정 시점, 최초 누름부터 홀드 계산, 소유권 변경 시 취소를 공통 규칙으로 정한다. 대시는 양안 모두 더블 입력으로 우선 시험한다.|ABC 여섯 순열과 각 쌍, 창 경계 ±1틱, 같은 틱 누름·해제, B 두 번, 태클로 소유권 변경을 재생해 기대 행동만 1회 발생하는지 본다. |
| C03 | HIGH|R9·R11·R12|part1/PART_1_POC_PLAN.md:122–123,137,166–167,173,183|오입력률을 계산할 정답과 중단 기준이 없다.|자유 경기에서 AB가 기록돼도 ABC 실패인지 AB 성공인지 알 수 없다. 이동 유지와 ABC는 독립 접점 4개가 필요하다.|M0에서 설치, M2에서 터치 시험을 앞당긴다. 같은 상황에 목표 명령을 제시하고 손가락별 누름·이탈·취소와 결과를 자동 대조한다. 자유 경기 점수는 별도 유지한다.|예시 설계값으로 조합별 안당 10회 중 9회 이상 성공, 중복 0건을 시험한다. 누락도 실패로 세고 안별 지연과 오류를 비교한다. 양쪽 실패 시 재시험한다. |
| C04 | HIGH|R9·R12|part1/PART_1_POC_PLAN.md:27,40,118–119,178|종료할 수 없는 경기의 처리 기준이 없다.|승부차기는 제외됐고 연장 무득점 결과가 없다. 모든 골 뒤 킥오프 규칙과 V골 즉시 종료가 충돌한다. 필드 2명 퇴장 시 재개 주체도 없다.|PoC 한정 연장 만료 동점 종료, V골 즉시 종료, 재개 불가 시 시험 종료 사유를 명시한다. U1 출시 규칙은 보존한다.|정규 승리·연장 득점·연장 무득점·마지막 틱 골·연속 퇴장 각각 종료 이벤트 1회, 종료 뒤 재개 0회를 확인한다. |
| C05 | HIGH|R5·R12|part1/PART_1_POC_PLAN.md:115,117,119 / part0/PART_0_TECHNICAL_FEASIBILITY.md:111|볼 테스트가 일관되게 틀린 궤적이나 접촉 누락을 통과시킨다.|한 틱에 골면과 골대 접촉 구간을 모두 지나는 공은 끝점만 보면 충돌을 건너뛴다. 같은 초기값 재현은 정확성 검사가 아니다.|단위·반지름·높이축·접촉 시각과 골 인정 위치를 정하고 이동 구간에서 골대·GK·라인의 최초 사건을 판정한다. 사후 커브 시작·종료를 틱으로 기록한다.|무저항 포물선을 독립 계산과 비교한다. 고속 니어포스트·크로스바 위아래·골 직전 캐치·좌우 반전·커브 창 직후 입력에 기대 사건과 허용오차를 지정한다. |
| C06 | HIGH|R9·R12|part1/PART_1_POC_PLAN.md:31–32,119,135,180 / part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:174–177|100경기 결과가 GK와 동료의 올바른 행동을 입증하지 못한다.|매 경기 득점 요구는 정상 0대0도 탈락시킨다. 반대로 모든 슛을 놓치는 GK도 통과 가능하다. 좌표가 조금씩 변하는 교착도 있다.|추격자 1명과 지원 역할, GK 대기·접근·캐치/펀칭·다운·회복·배급 전이와 반응 지연·도달 범위를 정의한다. 경기별 득점 강제를 없앤다.|고정 상황별로 도달 가능/불가 슛, 다운 중 재슛, 배급, 원투 침투를 검증한다. 서로 다른 시드 100개에서 정상 종료·재개 교착 0건과 슛·유효슛·세이브 분포를 기록한다. |
| C07 | HIGH|R6·R12|part1/PART_1_POC_PLAN.md:123–124,136,172,181 / part0/PART_0_DEVELOPMENT_ROADMAP.md:58,62|엔진 교체 근거가 될 실기기 측정 조건과 16KB 검사가 축약됐다.|4KB 기기 실행과 APK 정렬만으로 ELF 및 16KB 런타임을 보장하지 못한다. 평균 FPS만으로 긴 끊김을 놓친다.|기종·OS·렌더러·해상도·릴리스 빌드·발열 조건을 고정한다. 최종 APK의 모든 네이티브 라이브러리 ELF, ZIP 정렬, manifest target 및 16KB 환경 실행을 분리한다.|예시로 예열 후 3경기 60Hz에서 16.67ms 예산 초과율과 p95·p99를 기록하고 허용률을 사전 고정한다. 페이지 크기 16384 확인 후 실행한다. 25인 결과는 참고만 한다. |
| C08 | MEDIUM|R1·R3|part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:68–70,200,232 / part1/PART_1_POC_PLAN.md:53–60|킥오프 한 장면으로 총인원을 확정할 수 있다는 전제가 약하다.|자체 추정 시야가 피치 길이의 1/3 미만이다. 화면 밖 GK와 중복 계수가 남는다.|U4 첫 세션에서 전원 가시성·팀 구분·중복 제거 여부를 기록한다. 실패 시 하한과 추정을 유지한다.|부분 화면을 넣었을 때 확인값이 생성되지 않고 11대11은 상한 시나리오로만 남아야 한다. |
| C09 | MEDIUM|R1·R3·R9|part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:140,159–165,203–205 / part1/PART_1_POC_PLAN.md:25–29,117,138|체감 비교에서 패스 높이와 이동·공간 기준이 빠졌다.|원작표는 A와 B 홀드 모두를 언급한다. 계획은 슛만 명시한다. 유일한 필드 동료만으로는 복수 후보 선택을 시험하기 어렵다. 90초 근거는 영상 설명란이다.|90초와 연장 30초를 시험값으로 표시한다. B 홀드, 드리블 속도차, 회전 중 킥, 자동 선택 방향각, 수비 전환·카메라 추적을 비교표에 넣는다.|경기 인원을 늘리지 않고 단위 시험에 복수 후보·동거리·후방만 배치한다. 짧고 긴 B의 정점, 공 분리 후 재접촉 틱, 화면 이탈 시간을 기록한다. |
| C10 | MEDIUM|R4·R5|part0/PART_0_TECHNICAL_FEASIBILITY.md:19,31 / part1/PART_1_POC_PLAN.md:40,83–84,134|고정 간격과 실제 경과 틱 수를 혼동했다.|누산기의 지연분 폐기나 처리 상한에 따라 같은 벽시계 시간에도 틱 수는 달라진다. 리플레이 제외와 테스트 재생도 용어가 겹친다.|게임 내 관전 기능만 제외한다. 초기 상태·시드·튜닝 버전·틱별 입력과 지연 처리 원칙을 고정한다.|같은 기기에서 30/60fps와 일시 정지 후 같은 틱 번호의 상태를 비교한다. 플랫폼 간 해시는 요구하지 않는다. |
| C11 | MEDIUM|R4·R10|part0/PART_0_5_REPORT.md:3,29–38,65–68 / part0/PART_0_DEVELOPMENT_ROADMAP.md:17–23,93,103,138,155 / part0/PART_0_ENGINE_COMPARISON.md:107|이전 지시가 실행 체크리스트에 남았다.|로드맵의 우선 조항은 일부 절만 열거한다. float 금지, 1천 경기, S3, 유료안이 T-05·U5 이후에도 검색된다.|과거 보고서는 결정 전 기록으로 표시하고 PoC 작업표에는 현행 M0~M10만 연결한다.|PoC 검수자가 float, 미구매, 5환경 미실행을 실패 사유로 쓰지 않는지 확인한다. |
| C12 | MEDIUM|R7·R11|part0/PART_0_ASSET_PIPELINE.md:40,59–60,70,81,154 / part1/PART_1_POC_PLAN.md:96–97 / part0/PART_0_5_REPORT.md:9|자동화 가능 범위와 무료 동작 확보를 과장했다.|에셋 표는 UAL에 축구 전용 동작이 없다고 적었지만 계획은 킥·태클까지 기대한다. CC0 표시는 특정 클립이나 자체 리그 호환을 보장하지 않는다.|무료 후보에서 미발견으로 한정한다. 도형과 절차 키포즈로 기본 경로를 고정하고 실제 무료 묶음의 클립 목록·라이선스를 대조한 뒤 선택한다.|유료 계정 없이 한 모델로 달리기·킥·태클·다이브를 가져와 발 미끄러짐, 접촉 틱, 루트 이동 중복, 본 수와 관절 변형을 확인한다. |
| C13 | MEDIUM|R2·R8|part0/_drafts/E_copyright.md:207 / part0/PART_0_COPYRIGHT_REVIEW.md:217,296 / part0/_drafts/P05_D_copyright_design.md:158|정책과 판례의 링크 대상이 다르다.|표본 E 및 P05_D에서 9888689는 Misrepresentation이고 Crowell의 당사자는 Ryan Hart다.|[사칭 정책](https://support.google.com/googleplay/android-developer/answer/9888374/)으로 교체하고 Keller는 별도 원문 확보 전 미확인으로 둔다.|제목·사건 당사자·법원·연도와 인용 주장을 한 행씩 대조한다. |
| C14 | MEDIUM|R4·R8|part0/PART_0_COPYRIGHT_REVIEW.md:42,49,73,107 / part1/PART_1_POC_PLAN.md:33,36,155–158|단일 규칙의 위험 평가를 전체 조합과 국가별 사용 허가로 확대할 여지가 있다.|문서 자체가 배열의 창작성과 국가별 규정 미확인을 인정한다. 자체 SVG 생성은 파일 출처만 해결한다.|슬롯 계승은 제품 결정으로 표현한다. 4개국별 규격과 사용 조건을 구분하고 국가별 배정·기술 효과·화면 구성의 결합을 별도로 검토한다.|각 후보의 근거·용도·미결 사항 및 독자 제작 기록을 확인한다. 불명확한 외부 배포 항목은 추가 확인 전 보류한다. |
| C15 | MEDIUM|R10·R11·R12|part1/PART_1_POC_PLAN.md:110,114,132,140,145|M0 성공과 이후 독립 검수의 증거가 부족하다.|헤드리스 실행만으로 시험 발견을 확인할 수 없다. 현재 루트에는 docs만 있고 Git 저장소가 없어 diff 기준점도 없다.|승인 후 최초 기준 스냅샷과 테스트 이름·건수·종료 코드·빌드 정보를 남긴다. 실패 입력과 기대값을 구현과 독립적으로 정한다.|빈 스위트와 의도적 실패가 각각 실패로 검출되고 기준점 대비 변경과 재실행 결과를 검수자가 확인한다. |
| C16 | LOW|R6·R11|part1/PART_1_POC_PLAN.md:43|무료 개인 기기 시험 경로가 미확인으로 남아 있다.|Apple은 개발자 프로그램 미가입 시 Xcode Personal Team과 주기적 재프로비저닝을 안내한다.|개인 기기 시험과 TestFlight·스토어 배포를 구분한다. Mac 확보 전 PoC 보류는 유지한다.|후속 iOS 계획에서 기기·Mac·서명·갱신·배포 비용을 각각 확인한다. |
| C17 | LOW|R10|part1/PART_1_POC_PLAN.md:86,121,179|파일 수와 선택 항목이 완료 판정에 섞인다.|20개 초과 사유 작성은 T-07 준수 여부를 검증하지 않는다. 탑뷰는 선택인데 전체 동작 통과의 경계가 흐리다.|파일 개수 기록 대신 sim의 View 참조 여부를 검토하고 필수·선택 시험을 분리한다.|스크립트 수와 무관하게 순환 의존을 검출하고 탑뷰 미구현만으로 PoC를 탈락시키지 않는다. |

## 2. 출처 표본 검증

2026-12-15 기준 URL이 있는 17개 문서에서 문서별 중복을 제거한 뒤 무작위로 5개씩 선택해 직접 열었다. 아래 85건은 문서 기준이며 동일 URL의 재인용은 독립 증거로 세지 않았다. 일치는 표에 명시한 좁은 주장에 한정한다. 검수 불가는 검증 불가를 뜻하며 출처가 존재하지 않는다는 판정은 아니다.

직접 HTTP URL이 없는 part0/CHANGELOG.md, part0/CODEX_REVIEW_CHECKLIST.md, part0/CODEX_REVIEW_PROMPT.md, part0/PART_0_5_REPORT.md, part0/PART_0_DEVELOPMENT_ROADMAP.md, part0/USER_DECISIONS.md, part1/PART_1_POC_PLAN.md에는 5건 추출을 적용할 수 없어 연결 문서와 공식 자료를 대조했다.

| 문서 | URL | 문서의 주장·참조 대상 | 실제 확인 내용 | 결과 |
|---|---|---|---|---|
| part0/PART_0_ASSET_PIPELINE.md:193 | [원문](https://quaternius.com/packs/universalanimationlibrary.html) | UAL 1 상업 사용 | 제작자 CC0 표시 | 일치 |
| part0/PART_0_ASSET_PIPELINE.md:193 | [원문](https://quaternius.com/packs/universalanimationlibrary2.html) | UAL 2 상업 사용 | 제작자 CC0 표시 | 일치 |
| part0/PART_0_ASSET_PIPELINE.md:202 | [원문](https://www.tripo3d.ai/blog/commercial-use-ai-3d-models) | Tripo 플랜별 권리 | 블로그만으로 계약 충돌 해소 불가 | 검수 불가 |
| part0/PART_0_ASSET_PIPELINE.md:204 | [원문](https://huggingface.co/stabilityai/stable-fast-3d) | SF3D 수익 조건 | 모델 카드에 매출 기준 존재 | 일치 |
| part0/PART_0_ASSET_PIPELINE.md:206 | [원문](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE) | 한국 제외 | 2.1 Territory 정의 | 일치 |
| part0/PART_0_COPYRIGHT_REVIEW.md:279 | [원문](https://www.gamedeveloper.com/pc/koei-tecmo-merger-finalized-under-207-million-deal) | 합병 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/PART_0_COPYRIGHT_REVIEW.md:280 | [원문](https://trademark.justia.com/owners/koei-tecmo-games-co-ltd-2884960/index.html) | 상표 보유 | Justia에 회사별 목록 존재. 개별 권리 귀속 별도 | 일치 |
| part0/PART_0_COPYRIGHT_REVIEW.md:290 | [원문](https://www.nepla.ai/wiki/지식재산/저작권/컴퓨터프로그램저작물에-대한-저작권제한-0xr84ded48q1) | 프로그램 제한 | 101조의3~5 해설 존재 | 일치 |
| part0/PART_0_COPYRIGHT_REVIEW.md:285 | [원문](https://www.nepla.ai/case/대법원/2017다212095) | 게임 조합 보호 | 판결 요지 수록. 2차 자료 | 일치 |
| part0/PART_0_COPYRIGHT_REVIEW.md:283 | [원문](https://en.wikipedia.org/wiki/Spry_Fox,_LLC_v._Lolapps,_Inc) | Spry Fox 사건 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/PART_0_ENGINE_COMPARISON.md:18 | [원문](https://godotengine.org/download/windows/) | Windows 안정판 | 4.8 다운로드 페이지 | 일치 |
| part0/PART_0_ENGINE_COMPARISON.md:137 | [원문](https://developer.android.com/guide/practices/page-sizes) | 16KB 대응 | 네이티브 정렬 및 실행 확인 | 일치 |
| part0/PART_0_ENGINE_COMPARISON.md:119 | [원문](https://godotengine.org/releases/4.8/) | 4.8 출시 | 공식 릴리스 페이지 | 일치 |
| part0/PART_0_ENGINE_COMPARISON.md:127 | [원문](https://unity.com/blog/unity-6.7-lts-is-now-available) | Unity 6.7 LTS | 공식 발표 | 일치 |
| part0/PART_0_ENGINE_COMPARISON.md:127 | [원문](https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67) | 6.7 변경점 | 공식 매뉴얼 존재 | 일치 |
| part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:282 | [원문](https://gamesdb.launchbox-app.com/games/images/39497) | 일본판 카드 | 목록 21번 확인. 원화 열기 실패 | 검수 불가 |
| part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:283 | [원문](https://gamesdb.launchbox-app.com/games/images/102557) | 해외판 플라이어 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:281 | [원문](https://www.gamemeca.com/magazine/view.php?mgz=gamechamp&ym=1998_6&p=268) | 잡지 공략 | 뷰어 268 제목만 확인. p | 일치 |
| part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:291 | [원문](https://www.youtube.com/static?template=terms) | 자동 접근 제한 | 예외를 둔 자동 접근 제한 | 일치 |
| part0/PART_0_ORIGINAL_GAME_ANALYSIS.md:284 | [원문](https://images.launchbox-app.com/9ef71a9e-c9fd-465c-9515-8e883441bccf.png) | 게임 화면 | 이미지 판독 불가 | 검수 불가 |
| part0/PART_0_TECHNICAL_FEASIBILITY.md:206 | [원문](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) | 내보내기 환경 | JDK 17 권장 | 일치 |
| part0/PART_0_TECHNICAL_FEASIBILITY.md:207 | [원문](https://docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html) | 렌더링 구조 | 저수준 그래픽 API 설명. 스키닝은 아래 소스 참조 | 일치 |
| part0/PART_0_TECHNICAL_FEASIBILITY.md:211 | [원문](https://developer.android.com/guide/practices/page-sizes) | 16KB 검사 | APK zipalign 절차 | 일치 |
| part0/PART_0_TECHNICAL_FEASIBILITY.md:206 | [원문](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) | CLI | 명령행 매뉴얼 존재. 테스트 실행은 별도 | 일치 |
| part0/PART_0_TECHNICAL_FEASIBILITY.md:208 | [원문](https://github.com/godot-jolt/godot-jolt) | 결정론 면책 | 통합 프로젝트가 보장하지 않음 | 일치 |
| part0/_drafts/A_mechanics.md:221 | [원문](https://raw.githubusercontent.com/mamedev/mame/master/src/mame/sega/stv.cpp) | 세트와 상태 | 4053~4054행에서 버전·클론·GK 정지 확인 | 일치 |
| part0/_drafts/A_mechanics.md:225 | [원문](https://arcade-museum.com/Videogame/tecmo-world-cup-98) | 기판 정보 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/A_mechanics.md:223 | [원문](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=twcup98&lang=en) | 세트 정보 | JUET 980410 V1.000 | 일치 |
| part0/_drafts/A_mechanics.md:221 | [원문](https://github.com/mamedev/mame/blob/master/src/mame/sega/stv.cpp) | MAME 파일 | 동일 stv.cpp 경로. 독립 근거 아님 | 일치 |
| part0/_drafts/A_mechanics.md:227 | [원문](https://www.giantbomb.com/wd/3030-34849/) | 게임 정보 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/B_presentation_ai.md:63 | [원문](https://www.youtube.com/watch?v=JRhZOfsUGUM) | 영상 설명 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/B_presentation_ai.md:215 | [원문](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=twcup98) | 표제 | 아케이드 DB 세트명 | 일치 |
| part0/_drafts/B_presentation_ai.md:64 | [원문](https://www.youtube.com/watch?v=m35AfOOtcRo) | 영상 설명 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/B_presentation_ai.md:65 | [원문](https://www.youtube.com/watch?v=fma9MKc6tRU) | 영상 설명 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/B_presentation_ai.md:225 | [원문](https://arcade-museum.com/Videogame/tecmo-world-cup-98) | 기판 정보 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/C_engine_feasibility.md:251 | [원문](https://discussions.unity.com/t/android-the-package-size-increased-by-10-when-using-unity-6/1539185) | 용량 증가 | 10% 증가 포럼 사례. 일반화 불가 | 일치 |
| part0/_drafts/C_engine_feasibility.md:31 | [원문](https://www.unrealengine.com/news/unreal-engine-5-8-is-now-available) | UE 5.8 | 공식 발표 | 일치 |
| part0/_drafts/C_engine_feasibility.md:263 | [원문](https://docs.unity.com/en-us/engine/current/manual/unity-editor/editor-settings-reference/comp-manager-group/class-editor-manager) | Force Text 기본값 | 설정 문서만 확인 | 검수 불가 |
| part0/_drafts/C_engine_feasibility.md:267 | [원문](https://forums.unrealengine.com/t/run-automated-testing-from-command-line/294995) | 자동화 CLI | 포럼 논의 존재 | 일치 |
| part0/_drafts/C_engine_feasibility.md:270 | [원문](https://www.unrealengine.com/license) | 로열티 | 제품 매출 100만 달러 기준 언급 | 일치 |
| part0/_drafts/D_asset_pipeline.md:269 | [원문](https://www.cgchannel.com/2025/07/rig-and-animate-3d-characters-for-free-with-accurig-2-0/) | AccuRig | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/D_asset_pipeline.md:248 | [원문](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) | Mixamo 재배포 | FAQ에서 원본 배포 제한 | 일치 |
| part0/_drafts/D_asset_pipeline.md:251 | [원문](https://quaternius.itch.io/universal-animation-library-2) | UAL 2 | CC0 상업 사용 표시 | 일치 |
| part0/_drafts/D_asset_pipeline.md:261 | [원문](https://www.rokoko.com/mocap/free-mocap-assets) | 무료 모션 | 무료 제공 페이지. 권리 기간은 별도 | 일치 |
| part0/_drafts/D_asset_pipeline.md:256 | [원문](https://unity.com/legal/as-terms) | 스토어 약관 | 약관 존재. 개별 팩 권한 별도 | 일치 |
| part0/_drafts/E_copyright.md:207 | [원문](https://support.google.com/googleplay/android-developer/answer/9888689) | Impersonation | Misrepresentation 페이지 | 불일치 |
| part0/_drafts/E_copyright.md:48 | [원문](https://en.wikipedia.org/wiki/Spry_Fox,_LLC_v._Lolapps,_Inc) | Spry Fox 판결 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/E_copyright.md:48 | [원문](https://www.pocketgamer.com/news/6waves-settles-with-spry-fox-in-yeti-town-triple-town-clone-debate/) | 당사자 합의 | 법정 외 합의 보도 | 일치 |
| part0/_drafts/E_copyright.md:189 | [원문](https://helpx.adobe.com/ca/creative-cloud/faq/mixamo-faq.html) | Mixamo 상업 이용 | Adobe FAQ 허용 | 일치 |
| part0/_drafts/E_copyright.md:99 | [원문](https://www.finnegan.com/en/insights/articles/smart-soccer-brands-can-win-big-at-the-world-cup.html) | FIFA 표장 | 개별 등록 범위 미확인 | 검수 불가 |
| part0/_drafts/P05_A2_video_measurement.md:48 | [원문](https://www.law.go.kr/법령/저작권법) | 저작권법 | 법령 페이지 확인. 세부 적용 미검증 | 검수 불가 |
| part0/_drafts/P05_A2_video_measurement.md:13 | [원문](https://www.youtube.com/static?template=terms) | 자동화 제한 | 허용 예외 명시 | 일치 |
| part0/_drafts/P05_A2_video_measurement.md:126 | [원문](https://www.youtube.com/watch?v=SikVtFykAwg) | 경기 영상 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_A2_video_measurement.md:124 | [원문](https://www.youtube.com/watch?v=xVH6C23-2xc) | 경기 영상 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_A2_video_measurement.md:130 | [원문](https://www.youtube.com/watch?v=KGcyce-kaY8) | 경기 영상 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_A_original_deep.md:332 | [원문](https://segaretro.org/Tecmo_World_Cup_%2798) | 발매 정보 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_A_original_deep.md:329 | [원문](https://kotaku.com/1998-arcade-game-is-very-world-cup-1827194019) | 원작 보도 | 1998년 게임 기사 존재 | 일치 |
| part0/_drafts/P05_A_original_deep.md:326 | [원문](https://namu.moe/w/%EC%8B%B1%EA%B0%80) | 필살기 | 미러 목차에 기술명 존재. 실제 입력 미검증 | 일치 |
| part0/_drafts/P05_A_original_deep.md:333 | [원문](https://arcade-museum.com/Videogame/tecmo-world-cup-98) | 발매 정보 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_A_original_deep.md:325 | [원문](https://i.ytimg.com/vi/tyPsIpFDPC0/hq1.jpg) | 썸네일 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_B_asset_automation.md:38 | [원문](https://cgtrader.com/3d-models/character/man/customizable-soccer-player-rigged) | 선수 모델 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_B_asset_automation.md:44 | [원문](https://kenney.nl/assets/animated-characters-3) | Kenney 모델 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/P05_B_asset_automation.md:440 | [원문](https://github.com/anasrar/ReNim) | 리타깃 도구 | ReNim 저장소 존재. 4.8 연동 미검증 | 일치 |
| part0/_drafts/P05_B_asset_automation.md:5 | [원문](https://godotengine.org/download/archive/) | 안정판 | 12월 10일 4.8 | 일치 |
| part0/_drafts/P05_B_asset_automation.md:457 | [원문](https://docs.godotengine.org/en/stable/tutorials/3d/3d_text.html) | 3D 텍스트 | 공식 문서 존재 | 일치 |
| part0/_drafts/P05_C_engine_reverify.md:218 | [원문](https://docs.godotengine.org/en/stable/classes/class_engine.html) | 고정 틱 | 틱 상한과 지연 설명 | 일치 |
| part0/_drafts/P05_C_engine_reverify.md:110 | [원문](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) | iOS 환경 | macOS 및 Xcode 필수 | 일치 |
| part0/_drafts/P05_C_engine_reverify.md:264 | [원문](https://www.cgchannel.com/?p=171673) | Unity 인상률 | 기사만으로 실제 계약가 미확정 | 검수 불가 |
| part0/_drafts/P05_C_engine_reverify.md:96 | [원문](https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html) | SDK 설정 | 클래스 문서만 확인 | 검수 불가 |
| part0/_drafts/P05_C_engine_reverify.md:63 | [원문](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/) | 템플릿 값 | 태그 루트만 인용. 전체 파일은 별도 확인 | 검수 불가 |
| part0/_drafts/P05_D_copyright_design.md:64 | [원문](https://www.courtlistener.com/opinion/2577255/federation-internationale-de-football-assn-v-nike-inc/) | FIFA 대 Nike | 판결 본문 미확인 | 검수 불가 |
| part0/_drafts/P05_D_copyright_design.md:60 | [원문](https://9to5mac.com/2025/11/13/apple-tightens-app-review-guidelines-to-crack-down-on-copycat-apps/) | 복제 정책 | Apple 심사 변경 보도 | 일치 |
| part0/_drafts/P05_D_copyright_design.md:137 | [원문](https://en.wikipedia.org/wiki/International_Superstar_Soccer_%28video_game%29) | 국가 사용 | 개별 허가 관계 미확인 | 검수 불가 |
| part0/_drafts/P05_D_copyright_design.md:158 | [원문](https://www.crowell.com/en/insights/client-alerts/third-circuit-finds-that-use-of-a-college-football-player-s-likeness-in-a-video-game-violates-his-right-of-publicity) | Keller 판례 | 본문은 Hart 사건 | 불일치 |
| part0/_drafts/P05_D_copyright_design.md:65 | [원문](https://www.mishcon.com/news/brands-in-sports-video-games-whyfootball-managermight-be-the-exception) | 협회 표장 | 등록원부 미확인 | 검수 불가 |
| part0/_drafts/P05_Z_cross_review.md:100 | [원문](https://www.rokoko.com/studio-term-of-use) | 계정 기간 | 5.1에 계정 유지 기간 명시 | 일치 |
| part0/_drafts/P05_Z_cross_review.md:103 | [원문](https://www.youtube.com/t/terms) | 자동화 제한 | 해당 경로 조항 판독 불충분. 원작 문서 링크에서 별도 확인 | 검수 불가 |
| part0/_drafts/P05_Z_cross_review.md:97 | [원문](https://github.com/godotengine/godot/issues/88954) | 88954 상태 | Open | 일치 |
| part0/_drafts/P05_Z_cross_review.md:98 | [원문](https://discussions.unity.com/t/info-unity-engine-support-for-16-kb-memory-page-sizes-android-15/1589588) | Unity 최소 버전 | 포럼만으로 최소 버전 미확정 | 검수 불가 |
| part0/_drafts/P05_Z_cross_review.md:93 | [원문](https://www.gamemeca.com/magazine/index.php?mgz=gamechamp&ym=1998_6) | 잡지 스캔 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/Z_cross_review.md:78 | [원문](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE) | 지역 제한 | 한국·영국·EU 제외 | 일치 |
| part0/_drafts/Z_cross_review.md:75 | [원문](https://developer.android.com/google/play/requirements/target-sdk) | 신규·업데이트 | 일반 모바일 API 36 이상 | 일치 |
| part0/_drafts/Z_cross_review.md:81 | [원문](https://www.ceoscoredaily.com/page/view/2025032715043646727) | R2M 소송 | 접근 실패 또는 판독 가능한 본문 없음 | 검수 불가 |
| part0/_drafts/Z_cross_review.md:74 | [원문](https://docs.unity.com/en-us/engine/6000.7/manual/whats-new/unity67) | Unity 6.7 | 버전 매뉴얼 존재 | 일치 |
| part0/_drafts/Z_cross_review.md:74 | [원문](https://unity.com/blog/unity-6.7-lts-is-now-available) | LTS 출시 | 공식 발표 | 일치 |

### 핵심 항목 추가 대조

- **원작** — [MAME 등록부](https://raw.githubusercontent.com/mamedev/mame/master/src/mame/sega/stv.cpp) 4053~4054행의 연도·제작사·세트·클론·GK 상황 정지 주석이 분석과 일치한다. 이 자료로 출시 기판의 GK 결함이나 경기 규칙을 추론하지 않았다. [게임챔프 269 뷰어](https://www.gamemeca.com/magazine/view.php?mgz=gamechamp&ym=1998_6&p=269)와 [일본판 카드 원화](https://images.launchbox-app.com/9ab8cbf2-ebb4-4985-a1dc-5966f8b9eed7.jpg)는 검증 불가다. 39497의 목록명과 해상도만 확인했다. G1은 동시대 잡지 취재 자료이고 G2는 보관 사이트에 등록된 인쇄물이다. 양쪽의 독립성도 확인되지 않았다. A 슛·B 패스·C 롱킥, 비소유 전환, 브라질 4번째 슬롯, 시점 4종, 카드·오프사이드·90/120초는 이번에 원화나 플레이로 확정하지 못했다. S2 미러와 영상 설명은 보조 자료로 제한한다.
- **엔진** — [아카이브](https://godotengine.org/download/archive/)에 4.8-stable 2026-12-10이 있고 당시 4.8.x 후속 패치는 보이지 않았다. [지원표](https://docs.godotengine.org/en/stable/about/release_policy.html)의 4.8·4.7 지원과 4.6 제한 지원은 T-01과 맞는다. [RD 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp) 161행과 [GLES3 소스](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/drivers/gles3/storage/mesh_storage.cpp) 1238행 등에서 각각 스켈레톤 컴퓨트 파이프라인과 트랜스폼 피드백 호출을 확인했다. #88954의 Open 상태만으로 특정 Android 기기 성능을 예측할 수 없다.
- **모바일** — [4.8 템플릿](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/android/java/app/config.gradle)의 targetSdk 36과 [Play 일반 모바일 제출 요건](https://developer.android.com/google/play/requirements/target-sdk)이 일치한다. 내보내기 설정으로 바뀔 수 있다. [Android 검사 안내](https://developer.android.com/guide/practices/page-sizes), [터치 index와 canceled](https://docs.godotengine.org/en/stable/classes/class_inputeventscreentouch.html), [Apple 개인 기기 서명](https://developer.apple.com/support/compare-memberships/)을 대조했다. 기기 접점 수와 OS 제스처 간섭은 실측 대상이다.
- **권리** — [대법원 판례속보](https://scourt.go.kr/portal/news/NewsViewAction.work?gubun=4&searchOption=&searchWord=&seqnum=6714) 검색 요지에서 2017다212095 파기환송을 확인했다. [판결 PDF](https://www.scourt.go.kr/sjudge/1561944813226_103333.pdf)는 차단돼 문구 단위 대조는 검증 불가다. 선택·배열 위험을 남긴 방향은 타당하다. 국가명·국기·유니폼의 국가별 적법성이나 권리 승계는 판단하지 않았다. Hunyuan3D 2.1의 한국 제외와 Rokoko §5.1의 계정 기간 제한은 금지·보류 근거가 된다. Adobe의 현재 FAQ는 상업 이용 문구를 확인할 수 있었다. 원본 재배포나 자동 수집까지 허용한다는 의미는 아니다. 법률 자문이 아니다.

## 3. Claude 결론에 대한 독립 의견

| 쟁점 | 의견 | 이유 |
|---|---|---|
| 엔진 선택 | 동의 | 4.8 정식판과 모바일 경로가 확인된다. 60Hz 순수 상태 갱신과 표시 분리는 같은 기기 재생에 적절하다. 별도 물리 엔진, 네트워크 결정론, 커스텀 빌드를 먼저 도입할 근거는 없다. |
| PoC 범위 | 부분 동의 | 6명으로 기본 공방과 GK 리바운드를 시험할 수 있다. 정규 비율 피치의 낮은 밀도는 압박·패스 경쟁을 약화시킨다. 25인 렌더 부하로 풀 매치 전술 AI 확장까지 증명할 수 없다. |
| 조작 A/B 비교 | 부분 동의 | 동일한 판정기와 경기 규칙을 공유하되 B안 보조 입력에도 같은 행동 가능 시점과 취소 규칙을 적용한다. A안의 조합 대기 지연과 B안의 단축 효과는 따로 측정한다. 최종 선택은 사용자가 한다. |
| 에셋 0달러 | 동의 | 보유 기기와 도형·자체 동작으로 가능하다. 완성형 모션의 무수작업 확보까지 확인되지 않았다. 아트 300~800 tris, 900 초과 경고·1500 초과 실패, 본 30개 이하는 기술 문서 46·122행과 에셋 35·166행을 함께 적용한다. |

### 권장 진행 순서와 완료 증거

1. M0에서 PC 실행·시험 실패 검출·Android 빈 장면 설치를 확인한다. M1~M2에 볼·이동과 터치 판정 시험을 함께 둔다. USB 디버깅 승인과 기기 연결은 이때 한 번으로 모은다.
2. M3~M5에 패스·슛·소유권·재개·GK를 연결한다. 한 틱에 태클과 킥이 겹칠 때 우선순위, 패스 직후 조작 선수 인계, 자동 침투와 수비 전환 대상을 로그로 남긴다. 100경기 전에 단일 상황을 통과시킨다.
3. M6~M8에서 네 기술의 발동·차단·회복과 연속 재사용을 양안에서 확인한다. 팀별 조합표로 모든 슬롯을 시험하되 원작 배정표 복제와 임의 게이지 추가를 피한다. M7은 동일 장면의 노멀·와이드와 두 해상도에서 공·목표 표시·엄지 가림을 비교한다.
4. M9~M10은 실제 최종 빌드로 배포 검사를 반복하고 6명 기준과 25인 참고값을 분리한다. M10에서 캡슐만 그렸다면 스키닝 성능은 미측정으로 표시한다. 사용자 각 3경기 평가에서는 순서를 번갈아 배치하고 조작 재시험 결정을 완료 승인과 구분한다.

### Claude Code Game Studios와 바이브코딩

검수 대상에 해당 도구 설치 절차나 버전 고정 기록은 없다. [제작자 저장소](https://github.com/Donchitos/Claude-Code-Game-Studios)와 [README](https://raw.githubusercontent.com/Donchitos/Claude-Code-Game-Studios/main/README.md) 104~131행은 별도 프로젝트 복제와 /project-stage-detect, /setup-engine을 안내한다. Godot 4 계열 지원 표기와 예시 4.7만으로 4.8 검증이 끝나지 않는다.

승인 후 필요하면 별도 임시 경로에 복제해 커밋과 라이선스, 설정·훅·파일 쓰기 범위를 확인한다. 기존 문서의 사본에서 단계 감지 결과를 확인하고 4.8 설정이 쓰는 참조 문서의 변경분을 검토한다. 채택 범위는 시험 시나리오 작성과 회귀 검토부터 시작한다. T-07상 전체 조직 구조 도입을 M0 조건으로 둘 이유가 없다. 이번에는 설치하지 않았다.

생성 도구가 구현과 기대값을 함께 만들면 같은 오류가 양쪽에 남는다. 검수 근거로 수식에서 얻은 기준값, 사전에 정한 입력 결과, 실패 시드와 기기 로그를 사용한다. 발과 공의 접촉·카메라 추적·엄지 피로는 사람이 판단해야 한다. 반복 실행과 결과 정리는 자동화하고 사용자의 기기 승인 및 체감 판정은 계획된 세션에 모은다.

## 4. 검수하지 못한 것

- 전체 URL 전수 확인, 차단된 스캔·카드·동영상의 실제 장면, 로컬 MAME 과거 출력, 원작 화면 주사율·정확한 발매일·모든 기술별 효과·팀당 인원은 검증 불가다. 미확인 자료를 허위로 판정하지 않았다.
- 국가별 상표 원부·국기 사용 규정, 모든 조문과 판결 전문, 개별 다운로드 파일의 동봉 약관·모션 품질, 유료 상품 실결제가는 검증 불가다.
- 검수 시작 시 프로젝트 루트에는 docs만 있었다. 프로젝트 생성·코딩·ROM 취득·영상 다운로드·도구 설치·기기 빌드를 하지 않았다. 실측 성능, AI 품질, 조작 성공률, iOS 서명과 자동 생성 파이프라인의 성공 여부는 아직 입증되지 않았다.
