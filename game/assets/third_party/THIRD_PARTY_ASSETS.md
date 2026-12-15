# 게임에 포함된 외부 에셋

| 에셋 | 출처 | 라이선스 | 사용 |
|---|---|---|---|
| Universal Base Characters [Standard] (Superhero_Male_FullBody) | Quaternius — https://quaternius.com/packs/universalbasecharacters.html (itch.io 무료 다운로드) | CC0 1.0 (`quaternius/LICENSE_CC0.txt`) | 선수 모델·리그 |
| Universal Animation Library [Standard] (UAL1_Standard.glb) | Quaternius — https://quaternius.com/packs/universalanimationlibrary.html | CC0 1.0 | Idle·Jog·Sprint·Death·Hit·Dance 등 |
| Universal Base Characters [Standard] — Hairstyles (Hair_Buzzed·SimpleParted·Long·Beard·BuzzedFemale(짧은 크롭으로 사용), T_Hair_1/2_BaseColor; Rigged to Head Bone glTF, 노멀맵 참조 제거) | Quaternius — https://quaternius.com/packs/universalbasecharacters.html | CC0 1.0 (`quaternius/LICENSE_CC0.txt`) | 선수 머리카락·수염 (`quaternius/hair/`) |
| Press Start 2P | Google Fonts (github.com/google/fonts, ofl/pressstart2p) | SIL OFL 1.1 (`fonts/OFL_PressStart2P.txt`) | 점수판·HUD |
| Russo One | Google Fonts (ofl/russoone) | SIL OFL 1.1 (`fonts/OFL_RussoOne.txt`) | 배너·버튼 글자 |

자체 제작(외부 에셋 아님): 킥·태클·다이빙 등 절차적 자세, 유니폼(등번호 블록 숫자·칼라·무늬 포함)·잔디·관중·골망·공 셰이더, 경기장 구조물, 가상 광고 상표, 효과음 전부(코드 합성).
원작(Tecmo World Cup '98)의 모델·텍스처·음원은 사용하지 않는다.

사용자 제공 UI 이미지(`assets/ui/part2/`, 출처 메모 `SOURCE_README.txt`): 점수판·배너 프레임, A/B/C 버튼(빈 버튼 + 동적 글자), 조이스틱, 일시정지·설정 아이콘, 미니맵 배경(아래 캡션 영역은 잘라서 사용), 선수 마커. 생성 시안에서 잘라 업스케일한 이미지(원본 메모 기준).

사용자 제공 이펙트 이미지(`assets/fx/part3/`, 출처 메모 `SOURCE_README.txt`): 공 속도 꼬리(일반·파워 4단계), 필살기 4종 합성 이미지(아트 카드·사이클론/방패 빌보드), 골 축하(불꽃·분수·리본·색종이), 잔디 흙먼지(달리기·슬라이딩). 임포트 시 최대 1024px·밉맵.

사용자 제공 이벤트 배너(`assets/ui/events/`): GOAL·SUPER SAVE·KICK OFF·FULL TIME·VICTORY 등 12종(512x256). HALF TIME은 전후반 규칙이 없어 미사용. PENALTY KICK은 토너먼트 승부차기 결과 화면에 사용.

사용자 제공 국가 선택 이미지(`assets/ui/country/`, 배치 좌표 `ui_layout.json`, 국가 목록 `config/teams.json`): 배경·카드·VS 화면·유니폼 미리보기는 자체 제작/AI 생성. 국기(`flags/`)는 Noto Color Emoji 글리프를 렌더링한 것 — Apache-2.0(`flags/NOTO_EMOJI_LICENSE.txt`). 조별리그·대진표·결과·트로피 화면에 사용.

사용자 제공 브랜드·타이틀(`assets/ui/brand/`, 설명 `README_part1.md`): RETRO STRIKERS 로고·타이틀 배경·앱 아이콘·스플래시, 메뉴 버튼(QUICK MATCH·TOURNAMENT·SETTINGS) 및 글자 없는 기본/보조 버튼. AI 생성 배경·아이콘·로고와 프로그램 제작 버튼.
