# PART 0 — 에셋 파이프라인

> 작성일 2026-12-15 · 상태: 문서 버전 0.7 · Codex 지적 반영 완료, 재검수·개발 착수 승인 대기 · 요청 항목 12, 13
> 태그: **[확인]** 공식/1차 출처 / **[확인-2차]** 2차 출처 / **[추정]** / **[설계안]**
> 상세 근거: `_drafts/D_asset_pipeline.md`, 교차검토 `_drafts/Z_cross_review.md`
> 원칙: 원작 에셋·로고·명칭·폰트·사운드는 일절 쓰지 않는다. 라이선스가 불명확하면 사용 보류. 법률 자문 아님.

---


## 변경 이력
| 버전 | 날짜 | 변경 |
|---|---|---|
| 0.1 | 2026-12-15 | PART 0 최초 작성 |
| **0.5** | 2026-12-15 | 사용자 수작업 최소화 파이프라인(B안) 확정 권고, 상용 에셋 실조회(URL·가격·라이선스·포맷), 라이선스 재검증, PCK 암호화 오류 정정, AI 생성 에셋 기준 통일, 애니메이션 목록 보강(아래 §P05). 상세: `_drafts/P05_B_asset_automation.md` |
| **0.6** | 2026-12-15 | 사용자 결정 U0~U5·T-01~T-07·M-01 반영(문서 상단 §U). 기준 문서 `USER_DECISIONS.md` |
| **0.7** | 2026-12-15 | Codex 검수 지적 반영(`CODEX_REVIEW_RESOLUTION.md`). 문서 반영만이며 구현·실기기 검증은 PoC 마일스톤에서 수행 |

## §U. 사용자 결정 반영 (v0.6, 2026-12-15) — `USER_DECISIONS.md` 우선
- **U5가 §P05 비용안보다 우선한다.** PoC 예산 **0달러**: 기본 도형, 임시 모델, CC0 무료 에셋, Blender 스크립트 생성 모델만 쓴다. 유료 축구 모션 팩·보조 생성 서비스 구독은 PoC에서 쓰지 않는다.
- PoC로 게임성·조작감이 검증된 뒤 **최대 200달러** 범위에서 구매를 검토하고, 건별 **사전 승인**을 받는다. §P05의 B안은 그때의 후보안이다.
- U2: 국기는 공식 규격(비율·색·도형)을 근거로 **스크립트로 SVG를 자체 생성**한다. 기존 파일을 쓰면 파일별 라이선스를 확인한다. 문장·국장이 들어간 국기와 국가별 국기 사용 규정은 [미확인] 과제.

## §P05. PART 0.5 보완 (이 절이 아래 본문보다 우선한다)

### P05-1. 권고안: B안 "절차 메시 + 자체 표준 스켈레톤 + CC0 범용 모션 + 유료 축구 모션 1팩 + 보조 생성"
사용자가 모델링·리깅·애니메이션을 하지 않는 구조다. 사람 몫은 아트 디렉션 확정, 구매·다운로드 몇 번, 자동 생성 갤러리 검수다.

| 단계 | 자동화 방식 [설계안] |
|---|---|
| 선수 메시 | Blender 헤드리스 + bpy로 저폴리 휴머노이드 절차 생성(베이스 후보: MPFB2 출력물 — 출력물 권리 주장 없음 [확인]) |
| 스켈레톤 | 자체 표준 스켈레톤 1종. 모든 모션 소스를 Blender 단계에서 이 스켈레톤으로 bake, Godot BoneMap은 안전망 |
| 팀 바리에이션 | 셰이더 파라미터(유니폼 색·패턴·번호·피부·헤어)를 `teams.json`에서 주입. 메시 공유 |
| 경기장·관중석 | 절차 생성(라인·잔디 패턴·스탠드 블록·관중 빌보드) |
| 필살기 이펙트 | 코드 기반(파티클·셰이더·잔상). Compatibility는 파티클 트레일 미지원 [확인] → 렌더러별 구현 |
| 임포트 | Godot 임포트 스크립트로 자동 설정, CI에서 폴리곤·본 수 자동 검증(900 경고 / 1,500 실패) |

### P05-2. 라이선스 재검증 결과
| 소스 | 결론 | 태그 |
|---|---|---|
| Quaternius UAL·KayKit·Kenney | CC0 표시 확인(라이선스 페이지 기준). 축구 전용 동작은 **조사한 무료 후보에서 미발견**(없다고 단정하지 않음). 개별 클립·리그 호환은 실제 묶음을 받아 대조해야 함 | [확인] |
| CMU Mocap | 제품 포함 가능, 데이터 재판매 금지. **축구는 킥 클립뿐** | [확인] mocap.cs.cmu.edu |
| Mixamo | 상용 가능 문구 확인. 단 공식 페이지 차단으로 **Wayback 보관본(2026-12-07)으로만 확인** → **[확인-보관본]**. 서비스 장애 반복, API 없음 → **PoC 전용** | [확인-보관본] |
| Unity Asset Store | 다른 엔진에서 사용 가능(공식 지원 문서). 단 **Restricted 에셋·오픈소스 라이선스 에셋은 별도 조건** → 구매 전 확인. AI 학습 금지 조항 | [확인] |
| AA Soccer Mega Animations | **판매 중단** | [확인] |
| TurboSquid·CGTrader | "최종 사용자 추출 방지" 조건 있음. **PCK 암호화는 export 옵션만으로 안 되고 커스텀 export 템플릿 컴파일이 필요**(PART 0.5 초안 오류 정정) → **기본 사용 보류**. 쓰려면 커스텀 템플릿 빌드를 스파이크 S4에 추가하고, 키가 바이너리에 남는 점이 조건 충족인지 법무 질의 | [확인-공식] Godot 문서 |
| Rokoko 무료 모션 | 라이선스가 **계정 보유 기간으로 한정**(약관 §5.1) → 보류 유지 | [확인] |
| HY-Motion 1.0 | 한국을 적용 지역에서 제외, 지역 밖 출력 사용 금지 → **금지**. 출처는 Hugging Face LICENSE로 정정(초안의 GitHub raw URL은 404) | [확인] |
| AMASS 기반 T2M(MoMask 등) | 학습 데이터 원천이 상업 사용 금지 → **보류** | [확인] |
| Hunyuan3D | 한국 제외 → 출력물 반입까지 **금지**(PART 0 유지) | [확인] |

### P05-3. AI 생성 에셋 기준 통일
초안은 "AI 생성 표시가 있는 Fab 축구 모션 팩은 보류, Meshy는 권장"으로 기준이 이중이었다. 통일 기준 [설계안]:
- **허용 조건**: (1) 서비스·판매자 약관이 출력물 상업 이용 권리를 명시, (2) 우리 지역(한국) 제외 조항 없음, (3) 학습 데이터 제한이 출력물에 미친다는 조항 없음, (4) 생성 도구가 확인됨.
- Meshy 유료 플랜: (1)~(4) 충족 [확인-공식 가격 문서] → 조건부 사용. 단 애니메이션 라이브러리의 축구 프리셋 유무는 **전수 확인하지 않았다 [미확인]**.
- Fab "Ultimate Soccer-Football Motion Set"(AI 생성 표시): 생성 도구 불명 → (4) 미충족 → **판매자 서면 확인 전 보류**.

### P05-4. 애니메이션 목록 보강 (원작 조작 대조)
PART 0 목록에 다음을 추가한다(동작 범주만, 원작 연출 복제 아님):
숄더 차지, 무릎·가슴 트래핑, 원투 후 침투 달리기, 다이렉트 발리·헤딩 분기, 대시 중 공 차 넘기기, GK 펀칭·다이빙 후 다운·기상, GK 스로·킥 배급, 경고·퇴장 연출, 심판(원작 표시 여부 확인 후), **필살기 전용 동작 N종**(신작 필살기 설계 확정 후 확보 경로 결정 — 유료 팩/보조 생성/키포즈 스크립트).
헤딩·GK 다이브·슬라이딩은 **조사한 무료·CC 후보에서 상용 가능한 형태를 찾지 못했다**(Codex C12: "없다" 단정을 "미발견"으로 정정). PoC 기본 경로는 **도형 + 절차 키포즈**(0달러)로 고정한다. 출시판은 유료 팩, 보조 생성 유료 플랜, 키포즈 스크립트 중 하나가 반드시 필요하다.

### P05-5. 비용 [추정]
B안 직접 비용 약 US$80~200 + 보조 생성 구독 기간분. 유료 축구 팩 후보와 가격은 `_drafts/P05_B_asset_automation.md` §2.2(조회일 2026-12-15).

---

## 0. 결론

1. **선수 모델은 Blender 헤드리스 스크립트로 절차 생성**한다(저폴리, 공용 스켈레톤, 시드 기반). AI 3D 생성은 소품에만 제한적으로 쓴다 [설계안].
2. **범용 모션은 CC0(Quaternius·KayKit)**, **축구 전용 모션(킥·헤딩·슬라이딩·GK 다이브)은 조사한 CC0 후보에서 미발견** → **PoC는 도형 + 절차 키포즈(U5, 0달러)**, 출시판은 유료 팩(Fab Standard) 또는 키프레임 제작.
3. **팀 바리에이션은 텍스처 1장 + 셰이더 파라미터 + teams.json** → 팀 추가가 데이터 작업이 된다.
4. **Hunyuan3D는 대한민국이 라이선스 적용 지역에서 제외**되고, 영역 밖 **출력물 사용도 금지**한다 [확인] → 사용 금지, 타인이 만든 출력물 반입도 금지.
5. 수작업이 남는 곳: 아트 디렉션 확정, Mixamo 다운로드, 축구 모션 보정, 웨이트 검수, 화면 가독성 검수, 라이선스 원문 확인.

---

## 1. 항목 12 — 상용 가능한 모델·애니메이션 소스

| 소스 | 라이선스 | 상용 | 표기 | 축구 전용 모션 | 주의 | 태그 |
|---|---|---|---|---|---|---|
| **Quaternius UAL 1/2** | CC0 | 가능 | 불필요 | **없음** | GLB, 3엔진 공용 리그 | [확인] |
| **KayKit 애니메이션** | CC0 | 가능 | 불필요 | 없음(cheer 정도) | 치비풍 | [확인] |
| **Kenney** | CC0 | 가능 | 불필요 | 없음(Sports Pack은 2D) | 오디오도 CC0 | [확인] |
| **Mixamo** | Adobe 약관 | 게임 사용 가능 | 불필요 | 축구 클립 존재 [추정] | 원본 파일 단독 재배포 금지, ML 학습 금지, "technology preview" 지속성 리스크, API 없음 | [확인-2차] 공식 FAQ 403 → Adobe 커뮤니티 FAQ(2022) |
| **Fab Standard License 팩** | Fab EULA | 가능 | 불필요 | 팩마다 다름 | **타 엔진 사용 명시 허용**. 일부 리스팅 라이선스 필드 공란 → 구매 전 확인 | [확인] |
| **Unity Asset Store 축구 팩**($68~$110) | Unity EULA | 가능 | — | 헤딩·태클 등 | 타 엔진 사용 여부 EULA에 불명 → Unity 확정 전 보류 | [확인]/[확인-2차] |
| **CMU Mocap** | 자체 문구 | 제품 포함 가능, 데이터 재판매 금지 | 감사 표기 요청 [추정] | 일부 [추정] | 원 사이트 미열람. 4TU 변환본은 CC BY-NC → 사용 금지 | [확인-2차] |
| Rokoko 무료 / Gumroad 무료 축구 mocap | 약관 불명 | 불명 | — | 있음 | **사용 보류** | [추정] |

**결론 [설계안]**: 표준 스켈레톤 하나(Quaternius 유니버설 또는 Mixamo 본 이름)로 고정하고 모든 모션을 그 스켈레톤으로 리타깃한다. Mixamo 원본 FBX는 저장소에 커밋하지 않는다.

---

## 2. 항목 13 — AI·스크립트 자동 생성

### 2.1 AI 3D 생성 도구

| 도구 | 상용 조건 | 판정 | 태그 |
|---|---|---|---|
| Meshy | Free = CC BY 4.0(표기 시 상용), Pro($20/월)+ = Private·완전 상용 | 유료 플랜이면 사용 가능 | [확인] |
| Tripo | 무료 플랜 조건이 공식 문서 간 불일치 | 유료만 고려 | [확인-2차] |
| Hyper3D Rodin | Business 티어에 상용 명시, 하위 티어 불명 | 법무 확인 전 보류 | [추정] |
| Stable Fast 3D | 연매출 100만 달러 이하 무료 상용 | 소품용 가능 | [확인] |
| TRELLIS.2 | MIT, 단 nvdiffrast 등 의존성 별도 라이선스 | 의존성 확인 후 | [확인]/[추정] |
| **Hunyuan3D 2.1** | 한국·EU·UK 제외, 영역 밖 Output 사용도 금지 | **사용 금지** | [확인] 교차검토 재확인 |

**판정 [설계안]**: 1998풍 저폴리 선수는 "AI 고폴리 생성 → 감량 → 리토폴로지 → 리깅"이 오히려 비효율이다. AI 3D는 트로피·벤치·광고판 같은 정적 소품에만, 유료/허용 라이선스로만 쓴다. 라이선스 매니페스트 검증에 **Territory(지역 제한) 조항** 확인 항목을 둔다(교차검토 R7).

### 2.2 자동 리깅
- bpy 자체 스켈레톤 + 생성 시 정점 그룹 직접 지정 → 헤드리스, 웨이트 문제 원천 차단 [설계안]
- Rigify: 헤드리스 가능 [추정]
- Mixamo 오토리거, AccuRig: 헤드리스 불가 → 비추천

### 2.3 오디오
| 소스 | 판정 | 태그 |
|---|---|---|
| Kenney 오디오 | CC0, 사용 | [확인] |
| Freesound | **CC0만** 사용(BY-NC 금지), 메타데이터 자동 검증 | [확인] |
| ElevenLabs SFX | 상용 허용 플랜 + 게임 내 결합 형태만. 단독 파일 배포 금지(약관 2026-10-09 갱신). 무료 플랜 상용 불가 | [확인] |
| 절차적 SFX(sfxr 계열) | 자체 생성, 레트로 톤에 적합 | [설계안] |

---

## 3. 자동화 파이프라인 [설계안]

```
[A] 베이스 메시: bpy 절차 생성(seed, 체형)            ── 헤드리스 ✓
[B] 리그: 표준 스켈레톤, 정점 그룹 직접 할당          ── 헤드리스 ✓ / 웨이트 검수 👁
[C] 애니메이션: CC0 범용 + 축구 전용(Mixamo→PoC, 유료팩/키프레임→출시)
                                                     ── Mixamo 다운로드 수동 ✋
[D] 리타깃·리샘플(15~20fps 스테핑, 루트모션 처리)     ── 헤드리스 ✓ / 품질 검수 👁
[E] 자동 검증: tris 예산, 본 ≤30, 텍스처 ≤128px, 클립명,
    라이선스 매니페스트(출처·라이선스·URL·접근일·Territory) 누락 시 실패
    + 턴테이블 썸네일 자동 렌더                        ── 헤드리스 ✓ → 갤러리 검수 👁
[F] GLB export(샘플러 NEAREST)                       ── 헤드리스 ✓
[G] 엔진 임포트(Godot import 스크립트)                ── CLI ✓ [추정]
[H] 팀 바리에이션: teams.json → 셰이더 파라미터        ── 데이터 ✓
[I] 실제 기기 해상도에서 실루엣·색 식별성 확인         ── 사람 👁
```

### 3.1 팀 바리에이션
- 마스크 텍스처 1장(64~128px): R 주색 / G 보조색 / B 3차색 / A 피부·고정색
- 셰이더 파라미터: 색 3개, 패턴 ID(단색·세로줄·가로줄·하프), 등번호(숫자 아틀라스), GK 변형
- 실존 대표팀 유니폼 디자인·엠블럼 재현 금지(`PART_0_COPYRIGHT_REVIEW.md`)

### 3.2 경기장
- 피치 라인·잔디 줄무늬는 셰이더로 계산(텍스처 0장), 골대·벤치는 스크립트 프리미티브
- 관중은 빌보드 스프라이트 루프, 광고판은 가상 브랜드만

---

## 4. 애니메이션 목록 [설계안]

**[PoC 기본 경로는 도형 + 절차 키포즈 — `../part1/PART_1_POC_PLAN.md` §4. 아래는 리그 모델 도입 시 목록]** PoC(2v2+GK) 약 14클립: idle, jog, sprint, dribble_jog, pass_short, shoot, header, slide_tackle, standing_tackle, fall/get_up, gk_idle, gk_dive(미러), gk_catch, celebrate

**11v11 출시판 누적 약 40~50클립(좌우 미러 시 제작 30~35)**: walk, jog_back, strafe, turn, stop / trap, lob_pass, long_kick, volley, bicycle_kick, throw_in, penalty_runup / shoulder_charge, block, jockey / GK 다이브 고·저, 펀칭, 스로, 킥 / 넘어짐, 부상, 항의 / 세리머니 3~4종, 낙담, 입장 / 심판

필살기 전용 모션은 오리지널 필살기 설계 후 추가한다.

---

## 5. 레트로 룩 기법 [설계안]

| 기법 | 내용 |
|---|---|
| 저폴리 | 선수 **아트 목표 300~800 tris**(성능 상한 1,500) |
| 저해상 텍스처 | 32~128px, 팔레트 축소 |
| Nearest 필터 | 밉맵 최소 |
| 저해상 내부 렌더 + 정수배 업스케일 | 해상도 후보는 `PART_0_TECHNICAL_FEASIBILITY.md` §3.1. HUD는 네이티브 해상도 |
| 애니메이션 스테핑 | 15~20fps 샘플, 보간 없음 |
| 블롭 섀도 | 실시간 그림자 끔 |
| 정점 지터·어파인 왜곡 | 선택, 절제해서(원작 하드웨어는 PS1과 다름) |
| 디더·색 깊이 축소 | 선택 |

> 원작 스크린샷은 무드보드에 넣지 않는다. 레퍼런스는 실제 축구 영상, 90년대 레트로 3D 일반 자료, 자체 스케치로 한다.

---

## 6. 남은 수작업
1. 아트 디렉션(체형 비율, 팔레트, 무드보드)
2. 라이선스 원문 확인: Mixamo 공식 FAQ, CMU 원문, Rokoko, Tripo/Rodin 플랜, Unity EULA 타 엔진 조항, ElevenLabs 파일 번들 해석
3. Mixamo 클립 수동 다운로드(PoC 약 10개)
4. 슬라이딩·GK 다이브 접지 보정
5. 웨이트 검수
6. 등번호·이름 비트맵 폰트 제작(또는 OFL 폰트 래스터화)
7. 모바일 화면 실루엣·색약 식별성 검수
8. 관중·가상 광고판 디자인
9. 사운드 큐레이션

---

## 7. 출처 (접근일 2026-12-15)
- Quaternius UAL: https://quaternius.com/packs/universalanimationlibrary.html , https://quaternius.com/packs/universalanimationlibrary2.html
- KayKit: https://kaylousberg.itch.io/kaykit-character-animations
- Kenney: https://kenney.nl/support , https://kenney.nl/assets/sports-pack
- Mixamo FAQ(커뮤니티 사본): https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400 / 공식(403): https://helpx.adobe.com/en/creative-cloud/faq/mixamo-faq.html
- Fab EULA: https://www.fab.com/eula
- Unity Asset Store EULA: https://unity.com/legal/as-terms
- AA Soccer 팩: https://assetstore.unity.com/packages/3d/animations/aa-soccer-mega-animations-pack-241419
- CMU Mocap: https://mocap.cs.cmu.edu/faqs.php (미열람), https://paperswithcode.com/dataset/cmu-motion-capture , 변환본 https://data.4tu.nl/datasets/0448aab2-3332-449f-a8e2-d208cb58c7df
- Meshy: https://docs.meshy.ai/en/webapp/pricing
- Tripo: https://www.tripo3d.ai/blog/commercial-use-ai-3d-models
- Hyper3D Rodin: https://hyper3d.ai/pricing
- Stable Fast 3D: https://huggingface.co/stabilityai/stable-fast-3d
- TRELLIS.2: https://github.com/microsoft/TRELLIS.2
- Hunyuan3D 2.1 License: https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE
- AccuRig: https://www.cgchannel.com/2025/07/rig-and-animate-3d-characters-for-free-with-accurig-2-0/
- ElevenLabs SFX 약관: https://elevenlabs.io/sound-effects-terms , https://help.elevenlabs.io/hc/en-us/articles/13313564601361
- Freesound FAQ: https://freesound.org/help/faq/
- 전체 목록: `_drafts/D_asset_pipeline.md` §8
