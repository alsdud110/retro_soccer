# E. 저작권·상표·라이선스 리스크 검토 (PART 0, 항목 14)

> 작성: IP & Licensing Analyst (리서치 팀) / 기준일 2026-12-15
> 대상: "Tecmo World Cup '98"(1998, 아케이드, 국내 통칭 "싱가축구")의 게임 감각·조작·경기 흐름·로우폴리 레트로 3D 스타일을 계승한 **오리지널** 상용 모바일 축구 게임(iOS/Android)
> 전제: 원작 ROM·코드·모델·텍스처·음악·효과음은 사용하지 않음. 개발자는 로컬 MAME로 원작을 "관찰"만 함.
>
> 태그: **[확인]** 출처 URL로 확인 / **[추정]** 정황·일반론에 의한 추정 / **[권고]** 실무 권고 / **[미확인]** 검증하지 못함

---

## ⚠ 면책 (Disclaimer)

이 문서는 변호사가 아닌 리서치 담당자가 공개 자료를 바탕으로 만든 **리스크 검토 초안**이며 법률 자문이 아닙니다. 판례 요지는 대부분 언론 보도와 법률사무소 해설 같은 2차 자료로 확인했고, 판결문 원문을 모두 읽지는 않았습니다. 출시 전, 특히 **제목·스토어 메타데이터·마케팅 문구를 확정하기 전**에 한국 지식재산 전문 변호사(필요하면 미국·일본 변호사도)의 검토를 받아야 합니다.

---

## 1. 요약 (TL;DR)

1. **게임 규칙·메커닉 자체는 아이디어**라서 원칙적으로 보호되지 않는다. 다만 미국(Tetris v. Xio)과 한국(팜히어로사가 대법원 판결)은 모두 **구체적 표현과 그 선택·배열·조합**을 보호한다. "캐릭터만 바꾼 느낌"을 줄 만큼 화면·연출·구성을 통째로 닮으면 저작권 침해가 될 수 있다. [확인]
2. 한국에서 더 큰 위험은 저작권보다 **부정경쟁방지법 보충적 일반조항(현행 제2조 제1호 (파)목, 성과도용)**이다. 리니지M v. R2M 사건에서는 저작권 침해가 부정됐지만 성과도용이 인정되어 서비스 중지와 거액 배상이 선고됐다. 다만 26년 지난 아케이드 게임의 "현재 보호가치 있는 성과"가 인정될지는 불확실하다. [확인]/[추정]
3. **"World Cup"(FIFA 상표), "Tecmo"(Koei Tecmo 상표), "싱가축구"(원작을 가리키는 통칭)**는 제목·스토어 키워드·광고에 쓰면 안 된다. Apple 4.1(c)와 5.2.1, Google Play 사칭·IP 정책으로 **스토어에서 바로 내려갈** 수 있다. [확인]
4. **실존 선수 이름·초상, 국가대표팀 엠블럼·유니폼**은 퍼블리시티(부정경쟁방지법 (타)목)와 상표 리스크가 크다. 가상 선수와 가상 국가(또는 엠블럼 없이 일반 국가명만)로 간다. [확인]/[권고]
5. ROM은 **입수 경로가 정당한지** 증명할 수 없으면 소지 자체가 리스크다. 관찰 노트 → 독립 명세 → 독립 구현의 **클린룸 절차**를 따르고, 증빙(provenance)을 남긴다. [권고]

---

## 2. 원작 권리자 확인

| 항목 | 내용 | 태그 |
|---|---|---|
| 원작 | Tecmo World Cup '98, 1998년 Tecmo, Sega Titan Video(ST-V) 아케이드 기판 | [확인] https://segaretro.org/Tecmo_World_Cup_%2798 , https://arcade-museum.com/Videogame/tecmo-world-cup-98 |
| 권리 승계 | 2009년 Tecmo와 Koei가 지주회사(Tecmo Koei Holdings) 아래로 통합됐다. 2010-04-01 Koei가 Tecmo를 흡수해 Tecmo Koei Games가 되었고, 2014년 Koei Tecmo로 이름을 바꿨다. 개별 IP가 어떻게 이전됐는지는 확인하지 못했다. | [확인] https://en.wikipedia.org/wiki/Tecmo , https://www.gamedeveloper.com/pc/koei-tecmo-merger-finalized-under-207-million-deal / IP 개별 이전은 [미확인] |
| 현재 권리자 | Koei Tecmo Games Co., Ltd. 또는 Koei Tecmo Holdings일 가능성이 높다. | [추정] |
| 상표 | Koei Tecmo Games 명의의 "TECMO" 상표들과, Tecmo Ltd. 명의의 "TECMO WORLD SOCCER '96" 등록이 확인된다. "Tecmo World Cup '98" 자체의 상표 등록은 찾지 못했다. | [확인] https://trademark.justia.com/owners/koei-tecmo-games-co-ltd-2884960/index.html , https://trademarks.justia.com/owners/tecmo-ltd-776714 / 원작 제목의 상표 등록은 [미확인] |
| "싱가축구" | 나무위키 '싱가' 문서가 테크모 월드컵 98 문서로 연결된다. 한국 오락실 통칭으로 보인다(ST-V의 "세가" 발음에서 유래했다는 설이 있으나 확인하지 못함). | [확인] https://namu.moe/w/%EC%8B%B1%EA%B0%80 / 유래는 [미확인] |
| "싱가축구" 상표 출원 여부 | KIPRIS에서 조회하지 않음 | [미확인] → **[권고] 출시 전 KIPRIS 검색** |

---

## 3. 아이디어/표현 이분법: 게임 메커닉 판례

### 3.1 미국

| 사건 | 요지 | 이 프로젝트에 주는 시사점 | 태그 |
|---|---|---|---|
| **Data East USA v. Epyx**, 862 F.2d 204 (9th Cir. 1988) | Karate Champ와 World Karate Championship 사건. 1심은 침해를 인정했으나 항소심이 파기했다. 유사점이 가라테 경기라는 아이디어에서 필연적으로 나오는 요소(scènes à faire)이거나 보호되지 않는 요소라서 침해가 아니라고 봤다. | 축구 게임의 필연적 요소(경기장, 골대, 패스·슛·태클, 하프타임, 승부차기 등)는 보호되지 않는다. | [확인] https://en.wikipedia.org/wiki/Data_East_USA,_Inc._v._Epyx,_Inc. (2차 자료. 판결문 원문은 [미확인]) |
| **Tetris Holding v. Xio Interactive**, 863 F.Supp.2d 394 (D.N.J. 2012) | 규칙과 메커닉은 보호되지 않지만, 그 아이디어를 **표현한 방식**(블록 모양·색, 착지 시 색 변화, 게임오버 시 보드가 차오르는 연출 등)은 보호된다고 봤다. 전체적인 look and feel이 "거의 동일"하다며 침해를 인정했고, **trade dress 침해**도 인정했다. 지방법원 판결이라 다른 관할을 구속하지 않는다. | 화면 구성·색·연출을 그대로 옮기면 "메커닉만 가져왔다"는 항변이 통하지 않는다. | [확인] https://en.wikipedia.org/wiki/Tetris_Holding,_LLC_v._Xio_Interactive,_Inc. , https://www.loeb.com/en/insights/publications/2012/06/tetris-holding-llc-v-xio-interactive-inc , 판결문 https://cases.justia.com/federal/district-courts/new-jersey/njdce/3:2009cv06115/235418/61/0.pdf (판례집 인용번호는 [추정]) |
| **Spry Fox v. LOLApps** (W.D. Wash. 2012, No. 2:12-cv-00147) | Triple Town과 Yeti Town 사건. 법원은 피고의 각하 신청(motion to dismiss)을 기각하고 실질적 유사성 주장이 "그럴듯하다"고 봤다. 본안 판단은 없었고, 2012년 10월 Yeti Town의 저작권을 Spry Fox에 넘기는 조건으로 화해했다. | 클론 분쟁은 본안까지 가기 전에 **소송 비용과 화해로** 끝나는 일이 많다. 표현을 바꿨는지가 실질적인 방어선이다. | [확인] https://en.wikipedia.org/wiki/Spry_Fox,_LLC_v._Lolapps,_Inc. , https://www.pocketgamer.com/news/6waves-settles-with-spry-fox-in-yeti-town-triple-town-clone-debate/ |
| (참고) **Nintendo v. RomUniverse** (C.D. Cal. 2021) | ROM 배포 사이트 운영자에게 약 210만 달러 배상과 영구금지명령을 내리고, 보유 ROM 파기를 명령했다. | ROM 배포는 명백한 침해다(4장 참고). | [확인] https://www.videogameschronicle.com/news/a-rom-site-owner-decided-to-fight-nintendo-in-court-and-lost-2-1-million |

### 3.2 한국

| 사건 | 요지 | 시사점 | 태그 |
|---|---|---|---|
| **대법원 2019. 6. 27. 선고 2017다212095** (킹닷컴 '팜히어로사가' v. 아보카도엔터테인먼트 '포레스트매니아') | 원심(서울고법 2015나2063761, 원고 패소)을 파기환송했다. 게임은 "특정한 제작 의도와 시나리오에 따라 기술적으로 구현된 주요한 구성요소들이 선택·배열되고 유기적인 조합을 이뤄 창작적 개성"을 가질 수 있다고 봤다. 피고 게임은 원고 게임에서 "캐릭터만 달라진 느낌"을 준다며 실질적 유사성을 인정했다. 1심은 저작권은 부정하고 부정경쟁만 인정했다. **※ 의뢰서에 적힌 "2019다…"는 잘못된 번호다. 정확한 사건번호는 2017다212095이다.** | 개별 규칙이 아이디어여도 **규칙·연출·화면 구성의 선택·배열 전체**를 그대로 따라 하면 침해가 될 수 있다. 원작의 "조합"을 그대로 재현하지 않아야 한다. | [확인] https://www.nepla.ai/case/대법원/2017다212095 , https://www.etoday.co.kr/news/view/1771479 , https://www.lawtimes.co.kr/news/articleView.html?idxno=108887 / 환송 후 결과(서울고법 2019나2029356)는 [미확인] |
| **엔씨소프트 '리니지M' v. 웹젠 'R2M'** | 1심(서울중앙지법, 2023. 8.)은 저작권을 부정하고 부정경쟁을 인정해 10억원 배상과 서비스 중지를 명했다. 2심(서울고법, 2025. 3. 27.)도 "게임 규칙에 불과한 아이디어"라며 저작권은 부정했지만, 부정경쟁(성과도용)은 인정했다. 배상액은 보도마다 다르다(약 169억원 / 100억원대). 웹젠은 상고 의사를 밝혔다. | 저작권이 아니어도 **성과도용**으로 질 수 있다. 다만 이 사건은 1천억원대 개발비가 든 **현행 경쟁 상품**이었다. | [확인] https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=190419 , https://www.newstomato.com/readnews.aspx?no=1257726 , https://www.ceoscoredaily.com/page/view/2025032715043646727 / 상고심 결과와 정확한 배상액은 [미확인] |
| **넥슨 v. 아이언메이스 '다크앤다커'** | 2심(서울고법, 2025. 12. 4.)은 저작권 침해를 부정하고(표현이 실질적으로 유사하지 않음), 영업비밀 침해를 인정해 약 57.6억원 배상을 명했다. 대법원이 상고를 기각해 확정됐다고 2026. 4. 보도됐다. | 개발 자료나 코드를 **유출해 쓰는 것**이 가장 큰 리스크다. 이 프로젝트에서는 ROM이나 원작 데이터를 리포지토리에 넣지 않는 것이 같은 맥락이다. | [확인] https://www.dailian.co.kr/news/view/1582327 , https://www.gamemeca.com/en/mv.php?gid=1774678 |

### 3.3 일본 (참고)

| 사건 | 요지 | 태그 |
|---|---|---|
| **GREE '釣り★スタ' v. DeNA '釣りゲータウン2'** (知財高裁 2012. 8. 8.) | 1심(東京地裁 2012. 2. 23.)은 번안권 침해를 인정해 약 2.3억엔 배상과 배포 금지를 명했다. 항소심은 "흔한 표현" 또는 "아이디어의 범주"라며 역전 판결했다. GREE는 상고했다. | [확인] https://www.itmedia.co.jp/news/article/1208/13/1120813061/ , https://k-tai.watch.impress.co.jp/docs/news/20120808_552186.html / 최고재판소 결과는 [미확인] |

[추정] 원작 권리자가 일본 기업이라 일본 내 출시나 일본에서의 분쟁 가능성도 고려해야 한다. 일본 법원은 아이디어나 흔한 표현에 대한 보호를 좁게 보는 경향이 있으나, 한 사건만으로 일반화하기는 어렵다.

### 3.4 종합 판단: 무엇은 자유롭고 무엇은 위험한가

| 구분 | 예시 | 평가 |
|---|---|---|
| 자유(아이디어, 장르 관행) | 축구 규칙, 2버튼(패스/슛) 조작, 대시, 슬라이딩 태클, 파워게이지, 커브 슛, 쿼터뷰/측면 카메라, 짧은 경기 시간, 토너먼트 진행, 승부차기, 로우폴리 3D라는 **스타일 범주** | Low [추정] |
| 주의(표현의 선택·배열) | 원작과 같은 HUD 배치·폰트 느낌·색 체계, 같은 팀 선택 화면 레이아웃, 같은 연출 순서(킥오프·골 세리머니·리플레이 컷), 같은 필살슛 이름과 이펙트, 같은 스코어보드 디자인 | Med~High [추정] |
| 침해(직접 복제) | 스프라이트·텍스처·모델·사운드 추출 또는 트레이싱, 화면 캡처를 레퍼런스로 놓고 그대로 따라 그리기, 원작 데이터 테이블(능력치 등)을 그대로 옮기기 | High [확인: 5.2.1 / 저작권 일반] |

[권고] 판단 기준은 "**원작을 모르는 사람이 봐도 같은 게임 같은가, 원작을 아는 사람이 봤을 때 '그 게임을 다시 칠했다'고 느끼는가**"이다. 계승할 것은 **감각(feel)**, 즉 템포·반응성·조작 맛이다. **표현(look)**은 새로 디자인한다.

---

## 4. 부정경쟁방지법(한국): 성과도용·퍼블리시티

| 조항(현행 제2조 제1호) | 내용 | 이 프로젝트 관련성 | 태그 |
|---|---|---|---|
| **(파)목**: 보충적 일반조항(성과도용) | 타인의 상당한 투자나 노력으로 만들어진 성과를 공정한 상거래 관행에 반하는 방법으로 무단 사용하는 행위. 2013년 신설되었다(신설 당시 (차)목이었고, 이후 개정으로 목 번호가 바뀌었다). | 원작의 화면·구성을 통째로 모방하면 주장될 수 있다. 1998년작이 지금도 "보호가치 있는 성과"인지, 권리자의 현재 사업과 경쟁하는지가 쟁점이다. 원작이 단종되어 현재 판매되지 않는다면 리스크는 낮아진다(Koei Tecmo의 복각판 출시 여부는 확인하지 못함). | [확인] https://www.lawtimes.co.kr/news/articleView.html?idxno=195847 / 사건 적용은 [추정] / 복각판 유무는 [미확인] |
| **(타)목**: 유명인 인적 식별표지 무단사용(퍼블리시티) | 국내에 널리 인식된 타인의 성명·초상·음성 등 식별표지를 영업상 무단 사용하는 행위. 2021년 개정으로 2022년 시행되었다(시행일은 2022. 4. 20.과 2022. 6.로 자료마다 다름). | 실존 선수 이름이나 닮은 외형을 쓰면 직접 해당한다. 2026. 3. 지식재산처가 아이돌 명칭·초상 무단사용에 대해 첫 시정명령을 내렸다. | [확인] https://www.lawtimes.co.kr/news/articleView.html?idxno=229874 , https://mobile.newsis.com/view/NISX20260305_0003535695 / 정확한 시행일은 [미확인] |
| **(카)목**: 데이터 부정사용 | 2021년 개정으로 신설. | 원작 능력치 테이블 등을 추출해 쓰는 경우에 문제될 수 있으나 해당 가능성은 낮다. | [확인] (위 기사) / 적용은 [추정] |
| 의뢰서의 "(카)목 성과도용" 표기 | **현행 조문에서는 성과도용이 (파)목이다.** 2018년 개정 이후 잠시 (카)목이었던 시기의 표기로 보인다. | — | [추정] (번호 변경 이력의 세부 내용은 국가법령정보센터 신구조문대비표로 재확인 필요, [미확인]) |
| (가)목·(나)목: 상품·영업주체 혼동 | 널리 알려진 상품표지(이름, 포장, 외관 등)와 같거나 비슷한 것을 써서 혼동을 일으키는 행위 | 제목이나 아이콘이 원작을 연상시키면 해당될 수 있다. | [추정] |
| 2026. 11. 전부개정안 발의 | AI 디지털 표현물(디지털 레플리카) 보호, 사후 30년 보호 등. 국회 심사 중이다. | AI로 실존 선수를 닮은 얼굴을 만들면 향후 리스크가 커진다. | [확인] https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=229874 |

---

## 5. 상표·명칭·실존 인물

### 5.1 명칭별 판정

| 명칭 | 권리자 / 근거 | 제목 | 스토어 키워드·설명 | 광고·SNS | 태그 |
|---|---|---|---|---|---|
| **Tecmo / テクモ / 테크모** | Koei Tecmo 등록상표 | ❌ | ❌ (Apple 4.1(c)는 "다른 개발자의 브랜드·제품명을 앱 이름·아이콘에 승인 없이 사용 금지") | ❌. "Tecmo 정신 계승" 같은 문구도 연상 효과가 있어 피한다. | [확인] Apple 가이드라인 https://developer.apple.com/app-store/review/guidelines/ |
| **World Cup / 월드컵 / Mundial** | FIFA. FIFA는 "FIFA", "World Cup", "FIFA World Cup 26" 등을 보호 워드마크로 관리하고, "MUNDIAL" 등록도 보고되어 있다. 연상시키는 앰부시 마케팅도 단속한다. | ❌ | ❌ | ❌. 월드컵 시즌에 맞춘 프로모션 문구에서도 "World Cup"은 금지. 일반 표현("국가대항 토너먼트", "Global Cup" 등)도 상표 검색 후 사용한다. | [확인] https://inside.fifa.com/tournament-organisation/brand-protection , https://www.toronto.ca/wp-content/uploads/2026/01/95d5-FWC-Toronto26-IP-Restrictions.pdf , https://www.finnegan.com/en/insights/articles/smart-soccer-brands-can-win-big-at-the-world-cup.html / 한국 내 등록 범위는 [미확인] |
| **'98 / 98** | 단독으로는 약하다. 다만 "World Cup '98"과 함께 쓰면 원작 제목을 연상시킨다. | △ "축구+98" 조합은 피한다 | △ | △ | [추정] |
| **싱가축구 / 싱가** | 등록 여부는 확인하지 못함. 원작을 가리키는 통칭이라 (가)목 혼동, 스토어 사칭 정책과 관련된다. | ❌ | ❌ (검색 유입 목적의 키워드 스터핑은 Google Play 메타데이터 정책 위반 소지) | △ 커뮤니티에서 유저가 자발적으로 부르는 것은 통제할 수 없다. **공식 채널에서는 쓰지 않는다.** | [추정] / KIPRIS 조회 [미확인] |
| **FIFA, 실존 리그·클럽명** | 각 권리자 | ❌ | ❌ | ❌ | [확인] FIFA 페이지 |
| **국가명**(Korea, Brazil 등) | 국가명 자체는 일반 명칭이다. 다만 협회 엠블럼, 공식 유니폼 디자인, 별칭("Selecao", "Les Bleus" 등 일부는 상표로 등록됨)은 권리 대상이다. | △ 국가명 텍스트만 쓰는 것은 상대적으로 낮은 리스크. 엠블럼·공식 킷·닉네임은 ❌ | △ | △ | [추정] (협회별 상표는 [미확인]) |
| **국기** | 국기 자체는 저작권 리스크가 낮다. 다만 일부 국가는 국기의 상업적 사용을 제한하는 법이 있고, 파리협약 6ter도 국가 표장의 상표 사용을 제한한다. | △ 가상 국가 깃발을 권장 | | | [추정] (국가별 법령은 [미확인]) |
| **실존 선수 이름·외모·등번호 조합** | 선수 본인. FIFPRO가 약 60개국 선수노조를 통해 집단 라이선스를 제공하지만, 개인·리그·클럽 권리와 경합하고 비회원국(예: 브라질)은 개별 계약이 필요하다(Ibrahimović 분쟁 참고). | ❌ | ❌ | ❌ | [확인] https://www.fifpro.org/who-we-are/commercial , https://technologyquotient.freshfields.com/post/102gpgj/foul-play-ibrahimovic-and-the-role-of-digital-likeness-in-sports-video-games |
| **"패러디 이름"**(예: 실존 선수 이름을 한 글자만 바꾸기) | 1990년대 비라이선스 게임의 관행이었지만, 지금은 (타)목과 사칭 정책 리스크가 있다. 외형·포지션·국적·등번호가 합쳐지면 "식별 가능"해진다. | ❌ 권장하지 않음 | | | [추정] |

### 5.2 필살슛·UI 명칭

- [권고] 원작의 필살슛·특수기 명칭, 화면 문구, 아나운서 대사는 **그대로 쓰지 않는다**. 짧은 단어(제호, 짧은 문구)는 일반적으로 저작권 보호가 약하다. 그러나 **여러 명칭을 한꺼번에 따라 쓰면** "선택·배열" 차원의 유사성과 혼동을 낳는 근거가 되고, 원작 팬덤에서 "그 게임 베낀 것"으로 인식된다. [추정]
- [권고] 필살슛은 **독자 명명 체계**(예: 원소·동물·기상 테마)와 **독자 이펙트 디자인**으로 만든다.

---

## 6. 트레이드 드레스·Look & Feel

| 요소 | 리스크 | 근거 | 완화책 |
|---|---|---|---|
| 전체 화면 구성(카메라 각도, 경기장 배치, 스코어/타이머 위치) | Med | Tetris v. Xio의 trade dress 인정 [확인], 팜히어로사가 판결의 "선택·배열" 기준 [확인] | 카메라 각도는 장르 관행이라 자유롭다. 다만 **HUD 위치·모양·색·폰트**는 새로 디자인한다. |
| 팀 선택 화면(국기 그리드 배열, 커서 모양, 전환 연출) | Med | 같은 근거 | 다른 레이아웃(예: 카드·지도·리스트)과 다른 전환 연출을 쓴다. |
| 로우폴리 레트로 3D "스타일" | Low | 스타일 자체는 아이디어다 [추정] | 팔레트, 선수 비례(머리·몸 비율), 유니폼 패턴, 경기장 광고판은 독자 디자인으로 한다. |
| 타이틀 로고 글꼴·배색·레이아웃 | High | 상품표지 혼동((가)목) [추정], Apple 4.1(a) "minor changes to another app's name or UI" [확인] | 원작 로고를 연상시키는 레이아웃은 금지한다. |
| 앱 아이콘 | High | Apple 4.1(c), Google Play 사칭 정책 [확인] | 원작 캐릭터, 로고, 박스아트 구도를 쓰지 않는다. |
| 효과음·BGM의 "느낌" | Low~Med | 멜로디가 유사하면 음악저작권 침해 [추정] | 레퍼런스 곡을 작곡가에게 들려주지 않는 방식을 권한다. 장르 키워드로만 발주한다. |

---

## 7. ROM·에뮬레이터 참조의 법적 상태

| 쟁점 | 한국 | 미국 | 태그 |
|---|---|---|---|
| 에뮬레이터(MAME) 자체 | 에뮬레이터는 독립 저작물로 적법하다(MAME는 오픈소스, GPL-2.0+ 또는 BSD-3로 알려짐) | 같음 | [추정] (라이선스는 [미확인], MAME 공식 사이트 재확인 필요) |
| 인터넷에서 받은 ROM | 권리자 허락이 없으면 **복제권 침해**다. 사적이용 복제(제30조)도 "불법 복제물임을 알면서" 하는 복제에는 적용되지 않는다고 해석된다. | 다운로드·배포 모두 침해다(RomUniverse 사건). | [확인] RomUniverse https://www.videogameschronicle.com/news/a-rom-site-owner-decided-to-fight-nintendo-in-court-and-lost-2-1-million / 한국 제30조 해석은 [추정] |
| 직접 소유한 기판에서 덤프 | 제101조의5(정당한 이용자의 보존용 복제)와 제101조의3 제1항 제6호(정당한 권한으로 이용하는 자가 기초 아이디어·원리를 확인하려고 기능을 조사·연구·시험하는 목적의 복제)가 근거가 될 **수 있다**. 다만 아케이드 기판 ROM이 "프로그램 복제물"과 "정당한 이용자" 요건을 충족하는지에 대한 판례는 찾지 못했다. | 17 U.S.C. §117이 프로그램 복제물 소유자의 보존용(archival) 복제를 허용한다. ROM 덤프에도 적용되는지는 다툼이 있다. | [확인] 조문 취지 https://www.nepla.ai/wiki/지식재산/저작권/컴퓨터프로그램저작물에-대한-저작권제한-0xr84ded48q1 / ROM 적용은 [미확인] |
| 화면을 보고 관찰·메모하기 | 아이디어(규칙, 타이밍, 조작감)를 관찰하는 것은 저작권의 대상이 아니다. | 같음 | [추정] |
| 화면 캡처·녹화를 팀 내부에서 레퍼런스로 공유 | 사적이용 범위를 넘을 수 있다. 상업 개발팀 내부 공유는 "사적" 범위로 보기 어렵다. | fair use가 성립할 여지는 있으나 불확실하다. | [추정] |
| 캡처를 마케팅에 사용("원작 vs 우리 게임" 비교 영상 등) | ❌ | ❌ | [권고] |

**[권고] 개발자의 "로컬 MAME 사본"과 관련해 확인할 사항**
1. ROM을 어디서 구했는가? 원본 기판을 소유하고 직접 덤프했다면 보존용 복제를 주장할 여지가 있다. 다운로드했다면 소지 자체가 침해 리스크다. 이 경우 관찰은 **합법적으로 공개된 플레이 영상**(권리자 공식 자료 등) 위주로 하거나, **실기판 플레이**로 대체하는 방안을 고려한다.
2. 어떤 경우에도 ROM, 에뮬레이터 설정, 세이브스테이트, 캡처 원본을 **프로젝트 리포지토리·공유 드라이브·이슈 트래커에 올리지 않는다**.
3. ROM 데이터 분석(디스어셈블, 메모리 덤프, 능력치 테이블 추출)은 하지 않는다. 이는 아이디어 관찰을 넘어 **코드·데이터 복제**가 되고, 다크앤다커 사건처럼 "원작 자료 사용"의 증거가 된다. [권고]

---

## 8. 클린룸(Clean-Room) 절차

> 목적: "원작의 **표현**은 하나도 가져오지 않았고, **아이디어(감각)**만 독립적으로 재구현했다"는 점을 나중에 **증명**할 수 있게 하는 것.
> 1인 개발이면 엄격한 2팀 분리는 어렵다. **문서 경계**와 **기록**으로 대체한다. [권고]

### 8.1 역할 분리

| 역할 | 하는 일 | 접근 가능한 것 | 접근하면 안 되는 것 |
|---|---|---|---|
| **A. 관찰자** (Observer) | 원작을 플레이하며 **말로** 기록한다(템포, 반응 시간 체감, 규칙, 흐름). | 원작(정당한 경로로 확보), 관찰 노트 | 프로젝트 아트·코드 리포 쓰기 권한 |
| **B. 명세 작성자** (Spec Writer) | 관찰 노트를 **추상화된 독립 명세**(GDD)로 바꾼다. 수치는 **목표 체감**으로 기술한다(예: "패스 후 0.2~0.3초 안에 리시브 가능하게 느껴질 것"). | 관찰 노트 | 원작 화면 캡처, ROM |
| **C. 구현자·아티스트** (Implementer/Artist) | 명세만 보고 구현·디자인한다. | 독립 명세, 일반 레퍼런스(실제 축구 영상, 장르 일반 자료, 자체 무드보드) | 원작 캡처, 원작 플레이(가능하면) |

1인 개발이라면 (A) 관찰 세션과 (C) 구현 세션을 **시간적으로 분리**한다. 구현할 때는 원작 화면을 띄워두지 않는다. [권고]

### 8.2 단계별 절차

1. **관찰 (Observation)**
   - 관찰 노트에 **허용되는 것**: 규칙, 조작 매핑, 상황별 행동, 체감 템포, 경기 흐름(킥오프 → 하프 → 연장 → 승부차기), 카메라 동작의 **일반적** 묘사.
   - **금지**: 스프라이트·UI 스케치 트레이싱, 화면 캡처 첨부, 원작 문구·명칭 그대로 기록하기. 명칭은 "필살슛 A(불꽃 계열)"처럼 **추상화**해서 적는다.
   - 기록에 날짜, 관찰자, 사용 소스(기판, 영상 URL 등)를 남긴다.
2. **명세화 (Independent Spec)**
   - 관찰 노트에서 **원작 고유명사를 제거**하고 목표 체감과 동작 원리로 바꿔 쓴다.
   - "원작과 동일하게"라는 표현을 쓰지 않는다. "빠른 템포의 아케이드 감각" 같은 **목표 경험**으로 적는다.
   - 명세 리뷰 때 "이 항목은 아이디어인가, 표현인가" 체크 칸을 둔다.
3. **독립 구현 (Independent Implementation)**
   - 코드: 원작 코드나 데이터를 참조하지 않고 처음부터 작성한다. 물리·AI 파라미터는 **자체 플레이테스트로 튜닝**하고 튜닝 로그를 남긴다.
   - 아트: 자체 무드보드(실제 축구, 1990년대 일반 레트로 3D, 자체 스케치)로 작업한다. **원작 캡처는 무드보드에 넣지 않는다.**
   - 사운드: 작곡가·사운드 디자이너에게 원작 음원을 들려주지 않는다.
4. **차별성 검토 (Differentiation Review)**: 마일스톤마다 실시
   - 원작과 나란히 놓고 비교하는 것은 **검토 목적에 한해** 별도 검토자가 한다. 결과는 "다름 / 수정 필요" 체크리스트로 남긴다.
   - 대상: HUD, 팀 선택, 타이틀, 아이콘, 필살슛 명칭·이펙트, 골 연출, 컬러 팔레트.
5. **출처 기록 (Provenance)**
   - 모든 에셋의 출처를 `docs/provenance/ASSETS.csv`(파일, 제작자, 도구, 라이선스, 원본 URL, 날짜, AI 사용 여부·프롬프트 로그 위치)에 기록한다.
   - Git 커밋 이력 자체가 독립 개발의 증거다. 커밋 메시지에 원작명 대신 내부 코드명을 쓴다.
   - `.gitignore`에 `*.zip`, `*.chd`, `roms/`, `mame/`, `*.sta`, `*.png` 캡처 폴더 등을 추가하고, **pre-commit 훅으로 ROM 확장자와 대용량 바이너리 커밋을 차단**한다.

---

## 9. 서드파티 에셋 라이선스

| 유형 | 핵심 조건 | 리스크 | 완화책 | 태그 |
|---|---|---|---|---|
| **Mixamo** (캐릭터·애니메이션) | 개인·상업·비영리 프로젝트에 로열티 없이 사용할 수 있고, 비디오게임 제작이 명시적으로 허용된다. **원시 캐릭터·애니메이션 파일을 단독으로 재배포하는 것은 금지**이며, 크레딧은 선택이다. Adobe 약관이 바뀔 수 있다. | Low | 빌드에 포함된 형태로만 배포한다. 다운로드 시점의 약관을 PDF로 보관한다. 원작 모션을 흉내 낸 커스텀 모션은 쓰지 않는다. | [확인] https://helpx.adobe.com/ca/creative-cloud/faq/mixamo-faq.html , https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775 |
| **CC0** | 권리를 포기한 것이라 표시 의무가 없다. 다만 업로더가 실제 권리자인지는 별도로 확인해야 한다(CC0로 위장한 도용 에셋이 있음). | Low~Med | 신뢰할 수 있는 출처(Kenney, Poly Haven 등)를 쓰고 원본 URL과 스냅샷을 보관한다. | [추정] |
| **CC-BY 4.0** | 저작자, 라이선스, 변경 여부를 **표시**해야 한다. | Low (표시를 누락하면 Med) | 게임 내 크레딧 화면과 스토어 설명 또는 웹페이지에 고지하고, 자동 생성되는 크레딧 리스트를 관리한다. | [추정] (CC 공식 라이선스 문서 재확인 [권고]) |
| **CC-BY-NC / CC-BY-ND / CC-BY-SA** | NC는 상업 사용 금지, ND는 변경 금지, SA는 동일조건 전파(게임 전체 적용 범위에 논란) | High | **사용하지 않는다.** | [추정] |
| **폰트** | SIL OFL 1.1은 게임 임베드와 상업 사용을 허용하지만 폰트 단독 판매는 금지한다. 상용 폰트는 "앱 임베딩" 라이선스가 따로 필요한 경우가 많다. 원작 로고나 폰트를 재현한 팬메이드 폰트는 쓰지 않는다. | Med | OFL이나 앱 임베딩 라이선스를 확인하고 라이선스 파일을 동봉한다. 한글 폰트는 "게임 내 임베딩" 허용 여부를 확인한다. | [추정] |
| **음악·SFX** | 로열티 프리 라이브러리라도 "게임 배포" 범위가 포함되는지 확인해야 한다. 원작 BGM을 리메이크·편곡하는 것은 2차적저작물이라 금지. | Med | 직접 의뢰하고 저작재산권 양도 계약서를 쓰거나, 라이선스 범위가 명확한 라이브러리를 쓴다. | [추정] |
| **AI 생성 에셋** | (미국) 저작권청 2025-01-29 보고서 Part 2: 현재 기술 수준에서 "프롬프트만으로는" 저작자가 될 수 없다. 사람의 창작적 수정이나 배열이 지각될 수 있는 부분은 보호된다. (한국) 한국저작권위원회 2025-06-30 「생성형 인공지능 활용 저작물의 저작권 등록 안내서」: 인간의 창작적 기여 부분에 한해 등록 가능하다(예: 사람의 스케치에 AI가 채색하면 스케치만 등록). | Med: ① 자사 에셋이 **보호받지 못할** 수 있다(타인이 복제해도 대응이 약함). ② 출력물이 타인의 작품과 유사할 위험이 있다. ③ "Tecmo World Cup 98 스타일" 같은 프롬프트는 원작 표현을 끌어올 위험이 크다. | 핵심 아트(선수 모델, 로고, 아이콘)는 사람이 만들거나 사람이 실질적으로 수정한다. 프롬프트와 수정 과정을 기록한다. **원작명, 실존 선수명, FIFA를 프롬프트에 넣지 않는다.** 도구 약관(상업 이용, 출력물 소유, 면책 조항)을 확인한다. 스토어 정책상 AI 사용 고지 요구가 있는지 확인한다. | [확인] https://copyright.gov/newsnet/2025/1060.html , https://www.copyright.or.kr/gov/nuri/view.do?brdctsno=54851 (게시물 번호와 안내서의 대응은 [추정]), https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=209882 / 도구별 ToS는 [미확인] |

---

## 10. 앱스토어 정책과 테이크다운 리스크

| 플랫폼 | 조항 | 요지 | 태그 |
|---|---|---|---|
| Apple | **4.1(a)** | 인기 앱을 단순 복제하거나 이름·UI만 조금 바꿔 자기 것처럼 내지 말 것. IP 침해 클레임 위험이 있다. | [확인] https://developer.apple.com/app-store/review/guidelines/ |
| Apple | **4.1(b)** | 다른 앱이나 서비스를 사칭하면 개발자 행동강령 위반이며, Developer Program에서 제명될 수 있다. | [확인] 같은 URL |
| Apple | **4.1(c)** (2025. 11. 추가) | 다른 개발자의 아이콘·브랜드·제품명을 승인 없이 앱 아이콘이나 이름에 쓸 수 없다. | [확인] 같은 URL, https://9to5mac.com/2025/11/13/apple-tightens-app-review-guidelines-to-crack-down-on-copycat-apps/ |
| Apple | **5.2 / 5.2.1** | 직접 만들었거나 라이선스를 받은 콘텐츠만 쓸 것. 제3자 상표·저작물 사용 금지. 오해를 일으키거나 거짓이거나 copycat인 이름·메타데이터 금지. 권리자는 웹폼으로 분쟁을 제기할 수 있다. | [확인] 같은 URL |
| Google Play | **Impersonation** | 다른 회사·개발자·앱과 관련 있는 것처럼 오인시키는 아이콘·제목 금지 | [확인] https://support.google.com/googleplay/android-developer/answer/9888374/ (Codex C13: 기존 9888689는 Misrepresentation 페이지) (조항 번호와 URL의 대응은 [추정]) |
| Google Play | **Intellectual Property** | 상표·저작권·영업비밀 등 침해 금지. 권리자 신고는 별도 법적 절차로 처리된다. | [확인] https://play.google.com/intl/zh-CN/about/ip-impersonation/ip/ , https://support.google.com/googleplay/android-developer/answer/9888072?hl=en |
| Google Play | **Metadata** | 오해를 일으키는 제목·개발자명 금지, 제목은 30자 이하 | [확인] https://support.google.com/googleplay/android-developer/answer/9898842/ |

**테이크다운 시나리오** [추정]
- 가장 가능성 높은 경로: 권리자(Koei Tecmo나 FIFA)가 **스토어 IP 신고**를 넣고 앱이 바로 내려가는 것. 소송보다 비용이 적고 빠르다. FIFA는 월드컵 시즌에 브랜드 단속을 강화한다.
- 사전 차단: Apple 심사에서 4.1이나 5.2.1로 리젝될 수 있다(메타데이터에 "World Cup", "Tecmo"가 있으면 가능성 높음).
- 대응: 반박 서신(counter-notice)에 쓸 **독립 개발 증빙**(8장 provenance)을 미리 준비해 둔다.

---

## 11. 리스크 매트릭스

| # | 리스크 | 가능성 | 영향 | 등급 | 완화책 |
|---|---|---|---|---|---|
| R1 | 제목·메타데이터·광고에 "World Cup / 월드컵" 사용 | 높음 | 높음(테이크다운, FIFA 경고장) | **High** | 완전히 배제한다. 대체 표현도 상표 검색 후 쓴다. |
| R2 | "Tecmo", "싱가축구"를 제목·키워드·아이콘에 사용 | 높음 | 높음(4.1(c), 5.2.1, (가)목) | **High** | 완전히 배제한다. "1990년대 아케이드 축구에 대한 오마주" 같은 일반 표현만 쓴다. |
| R3 | 실존 선수 이름·외모(패러디 이름 포함) | 중 | 높음((타)목, FIFPRO, 해외 퍼블리시티) | **High** | 가상 선수를 쓰고, 랜덤 이름 생성기로 실존 인물과 겹치는지 검사한다. |
| R4 | 협회 엠블럼, 공식 유니폼, 대표팀 별칭 | 중 | 중~높음 | **High** | 가상 국가 또는 국가명 텍스트 + 독자 컬러 조합으로 한다. 엠블럼과 별칭은 쓰지 않는다. |
| R5 | 원작 그래픽·사운드·데이터를 추출·트레이싱 | 낮음(방침상 금지) | 매우 높음 | **High** (발생하면 치명적) | 클린룸 절차를 따르고, pre-commit 차단과 provenance 기록을 둔다. |
| R6 | HUD, 팀 선택 화면, 타이틀, 연출 순서를 원작과 근접하게 재현 | 중 | 중~높음(팜히어로사가의 "선택·배열", 성과도용) | **Med** | 차별성 검토 체크리스트를 쓰고 UI를 새로 디자인한다. |
| R7 | 필살슛 명칭·이펙트 유사 | 중 | 중 | **Med** | 독자 명명 체계와 독자 이펙트로 만든다. |
| R8 | 부정경쟁방지법 (파)목 성과도용 주장 | 낮음~중 | 높음 | **Med** | 표현 차별화, 원작명을 마케팅에 쓰지 않기, 원작 팬덤을 노린 비교 마케팅 금지 |
| R9 | ROM 소지·입수 경로 문제 | 중(입수 경로가 불명확할 경우) | 중(분쟁 시 악의 정황) | **Med** | 입수 경로를 확인하고, 리포지토리와 공유 공간에서 격리한다. 가능하면 실기판이나 공식 영상으로 관찰한다. |
| R10 | AI 생성 에셋의 저작권 불인정, 유사물 출력 | 중 | 중 | **Med** | 핵심 아트는 사람이 만들고, 프롬프트 금지어와 로그를 관리한다. |
| R11 | 폰트·음악 라이선스 범위 위반 | 중 | 중 | **Med** | 라이선스 대장을 만들고 OFL이나 임베딩 라이선스만 쓴다. |
| R12 | CC-BY 표시 누락, NC/ND 에셋 혼입 | 중 | 낮음~중 | **Low~Med** | 자동 크레딧을 생성하고 NC/ND는 금지한다. |
| R13 | 축구 규칙, 2버튼 조작, 로우폴리 스타일, 경기 템포 등 메커닉 계승 | 높음(의도된 것) | 낮음 | **Low** | 아이디어 영역이다. 다만 표현을 새로 만드는 것이 전제다. |
| R14 | Mixamo 등 라이선스가 명확한 에셋 사용 | 낮음 | 낮음 | **Low** | 약관 스냅샷을 보관하고 원시 파일을 재배포하지 않는다. |
| R15 | 유저가 커뮤니티에서 "싱가축구 리메이크"라고 부름 | 높음 | 낮음~중 | **Low~Med** | 공식 채널에서는 이 표현을 수용하지 않는다(리트윗, 공지 인용 금지). |

---

## 12. Do / Don't 체크리스트

### ✅ Do
- [ ] 제목은 **완전히 새로운 고유 이름**으로 짓고, 출시 전 **KIPRIS, USPTO, WIPO Global Brand Database, J-PlatPat**에서 상표를 검색한다. [권고]
- [ ] 팀은 **가상 국가**(예: 가상 대륙·도시 국가)로 만든다. 또는 **국가명 텍스트만** 쓰고 엠블럼·공식 킷·별칭은 쓰지 않는다. 깃발은 독자 디자인으로 한다. [권고]
- [ ] 선수는 **가상 이름과 가상 외모**로 만들고, 실존 선수와 같은 이름·등번호·포지션·외형 조합을 피한다. [권고]
- [ ] 필살슛, 기술, 대회명, 컵 이름, 트로피 디자인을 **모두 새로 만든다**. [권고]
- [ ] 마케팅 문구는 일반적인 오마주 표현으로 쓴다. 예: "90년대 오락실 축구의 손맛", "레트로 아케이드 축구", "low-poly retro arcade football". [권고]
- [ ] HUD, 팀 선택, 타이틀, 아이콘은 원작과 나란히 놓고 **차별성 검토**를 거친다(마일스톤마다). [권고]
- [ ] 8장의 클린룸 절차와 **provenance 대장**(에셋 출처, 라이선스, AI 사용 로그)을 운영한다. [권고]
- [ ] `.gitignore`와 pre-commit 훅으로 ROM, 캡처, 세이브스테이트 커밋을 막는다. [권고]
- [ ] 크레딧 화면에 CC-BY와 OFL 고지를 넣고 라이선스 파일을 동봉한다. [권고]
- [ ] 음악과 아트 외주 계약에 **저작재산권 양도**(2차적저작물작성권 포함, 저작권법 제45조 제2항 특약)와 **제3자 권리 비침해 보증** 조항을 넣는다. [권고]
- [ ] 출시 전 지식재산 전문 변호사에게 **제목, 아이콘, 스토어 페이지, 트레일러**를 검토받는다. [권고]

### ❌ Don't
- [ ] 제목, 부제, 키워드, 설명, 광고, 해시태그에 **"World Cup / 월드컵 / Mundial / FIFA"**를 쓰지 않는다.
- [ ] **"Tecmo / 테크모 / 싱가 / 싱가축구 / Tecmo World Cup / '98"** 조합을 공식 채널 어디에도 쓰지 않는다(키워드 필드 포함).
- [ ] "공식 리메이크", "정신적 후속작(spiritual successor) of Tecmo World Cup" 같은 표현을 쓰지 않는다.
- [ ] 원작의 스프라이트, 텍스처, 모델, 폰트, 로고, 사운드, 음악, 데이터 테이블을 추출·트레이싱·리마스터·편곡하지 않는다.
- [ ] 원작 화면 캡처를 무드보드, 아트 발주서, AI 프롬프트, 스토어 스크린샷, 트레일러에 쓰지 않는다.
- [ ] AI 프롬프트에 원작명, 실존 선수명, 클럽명, FIFA를 넣지 않는다.
- [ ] 실존 선수의 패러디 이름(한두 글자만 바꾼 것)을 쓰지 않는다.
- [ ] 협회·클럽 엠블럼, 공식 유니폼 디자인, 스폰서 로고, 실존 경기장 명칭을 쓰지 않는다.
- [ ] CC-BY-NC, CC-BY-ND 에셋이나 출처가 불명확한 "무료" 에셋을 쓰지 않는다.
- [ ] ROM, MAME 설정, 세이브스테이트를 프로젝트 리포지토리, 클라우드, 팀 메신저에 올리지 않는다.

---

## 13. 미확인 사항 및 후속 조치

| # | 항목 | 조치 |
|---|---|---|
| 1 | Tecmo World Cup '98의 현재 권리자(개별 IP 이전 경로)와 복각판 존재 여부 | Koei Tecmo IR 자료와 공식 사이트, Arcade Archives·SEGA AGES 등 복각 라인업 확인 |
| 2 | "싱가축구", "싱가" 상표 출원·등록 여부 | KIPRIS 검색 |
| 3 | FIFA의 한국 상표 등록 범위("월드컵" 한글, 9류·41류 게임 관련) | KIPRIS 검색 |
| 4 | 부정경쟁방지법 제2조 제1호 목 번호 변경 이력, (타)목 정확한 시행일 | 국가법령정보센터 신구조문대비표 |
| 5 | 팜히어로사가 환송 후 판결(서울고법 2019나2029356) 결과 | 대법원 종합법률정보 |
| 6 | 리니지M v. R2M 상고심 결과와 2심 배상액 | 대법원 종합법률정보, 보도 |
| 7 | 아케이드 ROM 덤프에 저작권법 제101조의5, 제101조의3 및 17 U.S.C. §117이 적용되는지 | 변호사 자문 |
| 8 | MAME 라이선스(GPL-2.0+/BSD-3) | mamedev.org 확인 |
| 9 | 사용할 생성형 AI 도구별 약관(상업 이용, 출력물 소유, 면책) | 각 도구 ToS 스냅샷 보관 |
| 10 | GREE v. DeNA 최고재판소 결과 | 일본 재판소 판례 검색 |

---

## 14. 출처

**판례·법령 (한국)**
- 대법원 2017다212095 (2019. 6. 27.) — https://www.nepla.ai/case/대법원/2017다212095
- 이투데이 보도 — https://www.etoday.co.kr/news/view/1771479
- 법률신문 (서울고법 2015나2063761) — https://www.lawtimes.co.kr/news/articleView.html?idxno=108887
- 법률신문 (R2M 판결) — https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=190419
- 뉴스토마토 (R2M 2심) — https://www.newstomato.com/readnews.aspx?no=1257726
- CEO스코어데일리 — https://www.ceoscoredaily.com/page/view/2025032715043646727
- 데일리안 (다크앤다커 2심) — https://www.dailian.co.kr/news/view/1582327
- 게임메카 (다크앤다커 확정) — https://www.gamemeca.com/en/mv.php?gid=1774678
- 법률신문 (부정경쟁방지법 (타)목, (파)목) — https://www.lawtimes.co.kr/news/articleView.html?idxno=195847
- 법률신문 (2026. 11. 전부개정안) — https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=229874
- 뉴시스 (지식재산처 첫 시정명령) — https://mobile.newsis.com/view/NISX20260305_0003535695
- 저작권법 프로그램 저작권 제한(해설) — https://www.nepla.ai/wiki/지식재산/저작권/컴퓨터프로그램저작물에-대한-저작권제한-0xr84ded48q1
- 한국저작권위원회 — https://www.copyright.or.kr/gov/nuri/view.do?brdctsno=54851
- 법률신문 (AI 등록 안내서) — https://www.lawtimes.co.kr/news/articleViewAmp.html?idxno=209882

**판례 (미국·일본)**
- Tetris v. Xio — https://en.wikipedia.org/wiki/Tetris_Holding,_LLC_v._Xio_Interactive,_Inc. / https://www.loeb.com/en/insights/publications/2012/06/tetris-holding-llc-v-xio-interactive-inc / https://cases.justia.com/federal/district-courts/new-jersey/njdce/3:2009cv06115/235418/61/0.pdf
- Spry Fox v. LOLApps — https://en.wikipedia.org/wiki/Spry_Fox,_LLC_v._Lolapps,_Inc. / https://www.pocketgamer.com/news/6waves-settles-with-spry-fox-in-yeti-town-triple-town-clone-debate/
- Data East v. Epyx — https://en.wikipedia.org/wiki/Data_East_USA,_Inc._v._Epyx,_Inc.
- Nintendo v. RomUniverse — https://www.videogameschronicle.com/news/a-rom-site-owner-decided-to-fight-nintendo-in-court-and-lost-2-1-million
- GREE v. DeNA — https://www.itmedia.co.jp/news/article/1208/13/1120813061/ / https://k-tai.watch.impress.co.jp/docs/news/20120808_552186.html

**원작·권리자**
- https://segaretro.org/Tecmo_World_Cup_%2798 / https://arcade-museum.com/Videogame/tecmo-world-cup-98
- https://en.wikipedia.org/wiki/Tecmo / https://www.gamedeveloper.com/pc/koei-tecmo-merger-finalized-under-207-million-deal
- https://trademark.justia.com/owners/koei-tecmo-games-co-ltd-2884960/index.html / https://trademarks.justia.com/owners/tecmo-ltd-776714
- https://namu.moe/w/%EC%8B%B1%EA%B0%80

**FIFA·FIFPRO**
- https://inside.fifa.com/tournament-organisation/brand-protection
- https://www.toronto.ca/wp-content/uploads/2026/01/95d5-FWC-Toronto26-IP-Restrictions.pdf
- https://www.finnegan.com/en/insights/articles/smart-soccer-brands-can-win-big-at-the-world-cup.html
- https://www.fifpro.org/who-we-are/commercial
- https://technologyquotient.freshfields.com/post/102gpgj/foul-play-ibrahimovic-and-the-role-of-digital-likeness-in-sports-video-games

**스토어 정책**
- Apple App Review Guidelines — https://developer.apple.com/app-store/review/guidelines/
- 9to5Mac (4.1(c) 추가) — https://9to5mac.com/2025/11/13/apple-tightens-app-review-guidelines-to-crack-down-on-copycat-apps/
- Google Play — https://support.google.com/googleplay/android-developer/answer/9888689 / https://support.google.com/googleplay/android-developer/answer/9888072?hl=en / https://support.google.com/googleplay/android-developer/answer/9898842/ / https://play.google.com/intl/zh-CN/about/ip-impersonation/ip/

**에셋·AI**
- Mixamo FAQ — https://helpx.adobe.com/ca/creative-cloud/faq/mixamo-faq.html
- Mixamo 라이선스 FAQ(커뮤니티) — https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775
- US Copyright Office AI Report Part 2 — https://copyright.gov/newsnet/2025/1060.html

---

*본 문서는 법률 자문이 아니며, 최종 판단은 반드시 자격 있는 법률 전문가의 확인을 받아야 합니다.*
