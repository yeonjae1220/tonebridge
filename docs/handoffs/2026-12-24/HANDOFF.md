# ToneBridge 인수인계 — 스토어 출시 작업 (2026-12-24 기준)

다른 Claude 계정·세션에서 이 문서 하나만 읽고 이어갈 수 있게 정리했다.
아래 "현재 상태"는 2026-12-24에 레포·GitHub·운영 클러스터에서 직접 확인한 값이다. 이어받을 때는 맨 아래 "상태 재확인 명령"으로 먼저 다시 확인한다.

## 1. 한 줄 요약

남은 일은 전부 **iOS·Android 스토어 출시**다. 운영 서비스는 정상이고, 지금 막혀 있는 곳은 **메일 발송을 Gmail에서 Resend로 바꾸는 단계**다. 사용자가 Resend API 키를 만들어 스크립트를 한 번 실행해야 다음으로 넘어간다.

## 2. 현재 상태

| 항목 | 상태 |
|---|---|
| 브랜치 | `main` = `origin/main` = `bf7f20b`, 미푸시 커밋 없음 |
| 운영 배포 | backend·frontend 모두 `bf7f20b` 이미지, Running, 재시작 0 (2026-12-21 배포) |
| 웹 | `https://tonebridge.mungji.com/` 200 |
| `/privacy`, `/terms` | **404** (PR #94가 draft라서 아직 없음) |
| 메일 발송 | **아직 Gmail** (`tonebridge-mail` Secret의 `MAIL_HOST=smtp.gmail.com`) |
| 신고 알림 주소 | `REPORT_ALERT_TO=support@mungji.com`, 운영에 들어가 있음 |
| 스토리지 키 | 백엔드가 `tonebridge-storage` Secret의 버킷 전용 키를 사용 (#103) |
| 열린 PR | [#94](https://github.com/yeonjae1220/tonebridge/pull/94) draft · [#104](https://github.com/yeonjae1220/tonebridge/pull/104) Renovate, CI 통과 |
| Android AAB | build 374, gpunode `~/store-builds/tonebridge-android-374/`. `9951c7a` 이후 `mobile/` 변경이 없어 그대로 쓸 수 있음 |

## 3. 최근 세션에서 끝낸 일

- **2026-12-21:** 남은 일을 전수 조사했다. PR #103(MinIO 버킷 전용 자격증명)을 merge commit `bf7f20b`로 머지하고 배포를 확인했다.
  - 확인한 것: 배포 run 성공, 파드 이미지, 파드 안 health `UP`, 웹 200, 기동 후 로그에 ERROR 없음.
  - **확인하지 못한 것:** 새 파드에서 음성 업로드·재생(presigned PUT/GET). 로그인 계정이 필요해서 돌리지 못했다. 앱에서 녹음 하나를 올리고 재생해 보면 된다.
- **2026-12-22:** Resend 전환 스크립트를 만들고 가짜 키로 서버 dry-run을 통과시켰다. 운영 Secret은 바꾸지 않았다. 사용자의 키 입력을 기다리는 상태로 끝났다.
- **2026-11-26 ~ 11-30 (그 이전):** 신고·차단 기능(#96~#98), 계정 삭제 시 음성 삭제(#95), 예시 음성 신고(#99), Google 로그인 오류 표시(#100), 스토어 양식 문서(#101), `REPORT_ALERT_TO` 주입(#102)이 머지됐다.

## 4. 지금 막힌 지점: Resend 전환

**왜 바꾸나:** 지금은 발송 계정(개인 Gmail)과 `support@mungji.com`이 전달되는 계정이 같다. Gmail은 자기가 보낸 메일을 받은편지함에 보여주지 않아서 신고 알림 수신을 확인할 수 없다. 이 확인이 PR #94의 마지막 머지 조건이다.

**사용자가 할 일:**

1. https://resend.com 에 로그인한다. SnapGuide 때 쓴 계정이어야 `mungji.com` 도메인이 인증돼 있다.
2. **API Keys → Create API Key**: Name `tonebridge`, Permission **Sending access**, Domain `mungji.com`.
3. 키(`re_`로 시작)를 복사한다. 채팅에는 붙이지 않는다.
4. Mac 터미널에서 실행하고, 물으면 키를 붙여넣는다(입력은 화면에 보이지 않는다).

```bash
bash ~/Desktop/Project/ToneBridge/docs/handoffs/2026-12-24/scripts/resend-switch.sh
```

**스크립트가 하는 일:** [resend-switch.sh](scripts/resend-switch.sh)가 키를 ssh 표준입력으로 lenovo의 `/home/yeonjae/tonebridge-resend-apply.sh`에 넘긴다. 그 스크립트가 `tonebridge-mail` Secret의 값 5개만 바꾼다.

| 키 | 지금 | 바뀐 뒤 |
|---|---|---|
| `MAIL_HOST` | smtp.gmail.com | smtp.resend.com |
| `MAIL_PORT` | 587 | 587 |
| `MAIL_USERNAME` | 개인 Gmail | resend |
| `MAIL_FROM` | 개인 Gmail | no-reply@mungji.com |
| `MAIL_PASSWORD` | Gmail 앱 비밀번호 | 입력한 API 키 |

- lenovo의 원격 스크립트는 2026-12-24에 남아 있고, 레포 사본 [resend-apply-remote.sh](scripts/resend-apply-remote.sh)와 해시가 같다. 없어졌으면 이 사본을 같은 경로에 올리고 `chmod 700` 한다.
- `DRY_RUN=1`로 원격 스크립트를 실행하면 Secret을 바꾸지 않고 형식만 검증한다.
- **되돌리기:** Gmail 설정 백업이 lenovo `/root/secret-backups/tonebridge-mail-gmail-20261128.yaml`에 있다.
- CI는 이 Secret을 건드리지 않으므로 이후 배포가 값을 덮어쓰지 않는다.
- mungji.com의 Resend 발신 DNS(DKIM, `send.mungji.com` SPF·MX)는 2026-12-22에 살아 있었다.

**키 입력 뒤 Claude가 할 일:**

1. 백엔드를 재시작한다(`kubectl rollout restart deploy/backend -n tonebridge`). Secret만 바꾸면 파드는 예전 값으로 계속 돈다. 기동 로그에 SMTP 오류가 없는지 본다.
2. 테스트 신고를 넣고, 알림 메일이 `support@` → Gmail 받은편지함에 오는지 사용자에게 확인받는다.
3. 도착하면 PR #94를 ready로 바꿔 **merge commit**으로 머지하고 `/privacy`·`/terms`가 200인지 확인한다.
4. `docs/product/password-reset.md`의 SPF 설명(Gmail 기준)과 출시 문서의 낡은 "남은 차단 요소" 표를 고치는 PR을 만든다. `REPORT_ALERT_TO`가 "넣기 필요"로 적혀 있는데 이미 운영에 들어가 있다.

## 5. 남은 일 전체 (권장 순서)

1. **Resend 전환** — 위 4절.
2. **PR #94 머지** (처리방침·약관). draft 조건 3개 중 음성 삭제(#95)와 신고 기능(#96~98)은 끝났고, 남은 조건은 `support@` 메일 수신 확인뿐이다. 두 스토어의 처리방침 URL과 Play 계정 삭제 URL이 이 페이지를 쓴다.
   - `support@` 전달 자체(Cloudflare Email Routing 규칙이 Active인지, 목적지 Gmail이 Verified인지)는 **한 번도 확인된 적이 없다.** Cloudflare 대시보드 → mungji.com → Email → Email Routing에서 확인하고, 다른 메일 계정에서 `support@mungji.com`으로 테스트 메일을 보내 본다.
3. **운영자 콘솔의 테스트 신고 기각** — `/admin/login` 로그인이 필요하다. 11-27에 넣은 테스트 신고가 남아 있다.
4. **Android (Play Console)** — 계정 인증은 끝났다(2026-11-30). 상세는 [android-play.md](../../release/android-play.md).
   - 앱 만들기(`ToneBridge`, 한국어, 앱, 무료) → 내부 테스트에 AAB 374 업로드 → 앱 서명 키 SHA-1 복사. 앱을 만들었는지는 기록에 없다.
   - Google Cloud에 Android OAuth 클라이언트 2개(패키지 `com.mungji.tonebridge`): 업로드 키 SHA-1용, 앱 서명 키 SHA-1용. 없으면 Play에서 받은 앱의 Google 로그인이 실패한다. 업로드 키 SHA-1은 메모리 `android_upload_key.md`에 있다.
   - 그래픽 이미지 1024×500과 9:16 스크린샷이 없다. iOS 스크린샷은 비율(2796/1290)이 Play 기준을 넘어 그대로 못 쓴다.
   - 데이터 보안·콘텐츠 등급·타겟 연령 양식 답안은 android-play.md 3~5절에 있다.
   - **비공개 테스트는 테스터 12명 이상이 14일 참여해야 한다.** 일정에서 가장 긴 구간이라 먼저 시작할수록 좋다.
5. **iOS (App Store Connect)** — 순서는 [app-store.md](../../release/app-store.md).
   - **Apple 토큰 revoke가 미구현이다.** 계정 삭제 시 Apple 로그인 연결을 끊어야 심사를 낼 수 있다(가이드라인 5.1.1(v)). .p8 키·Key ID·Team ID가 필요하다.
   - App ID에 Sign in with Apple 켜기 → 앱 만들기 → `make store-ios` → TestFlight.
6. **두 스토어 공통**
   - 심사 전용 계정 2개와 샘플 데이터(친구 연결, 카드·음성·피드백).
   - 실기기 QA [device-qa.md](../../release/device-qa.md) 전 항목이 미체크다.
   - 앱 아이콘이 임시 브랜드 아이콘이다.
7. **정리**
   - Renovate PR #104: Flutter 3.47.9 → 3.50.3, Kotlin 2.5.0이 들어 있다. 머지하면 스토어 빌드를 다시 확인해야 하므로 AAB 업로드 일정과 맞춘다.
   - 머지된 로컬 브랜치 20여 개와 원격 브랜치(`claude/*`, `test/lab-console-filter` 등)가 남아 있다. 지우기 전에 사용자에게 확인한다.

## 6. 이어받을 때 주의할 점

- **PR은 merge commit으로 머지한다.** LLM-Wiki가 커밋 해시를 인용하므로 squash·rebase를 쓰지 않는다.
- **`main` push가 곧 운영 배포다.** 배포 run은 25~30분 걸린다.
- **비밀값은 채팅·로그·인자에 남기지 않는다.** Secret 값은 길이나 비밀이 아닌 키(`MAIL_HOST` 등)만 확인한다.
- **레포 `CLAUDE.md`의 스택 서술이 일부 틀리다.** 운영 웹은 `frontend/`의 Next.js, `mobile/`은 네이티브 Flutter이고 Firebase Auth는 쓰지 않는다(메모리 `project_stack.md`).
- **Android 업로드 키는 gpunode WSL에 있다.** 새로 만들지 않는다(메모리 `android_upload_key.md`).
- 스토어 빌드는 gpunode(Android)와 Mac(iOS)으로 나뉜다. 자리를 옮기기 전에 push, 시작할 때 pull.

## 7. 계정이 바뀌어도 남는 것과 사라지는 것

| 종류 | 위치 | 계정 변경 시 |
|---|---|---|
| 이 문서와 스크립트 | `docs/handoffs/2026-12-24/` | 남는다. 다만 **아직 커밋 전**이라 이 Mac에만 있다 |
| 프로젝트 메모리 | `~/.claude/projects/-Users-kim-yeonjae-Desktop-Project-ToneBridge/memory/` | 로컬 파일이라 같은 Mac·같은 OS 사용자면 남는다 |
| 이전 세션 원문 | 같은 폴더의 `*.jsonl` (최근: `8a549272…` 12-21~22, `7caf307a…` 11-30) | 파일은 남지만 앱의 세션 목록·세션 링크는 계정에 묶여 안 보일 수 있다 |
| 하네스(스킬·규칙) | `~/.claude` = `yeonjae1220/claude-harness` | 남는다 |
| 축적 지식 | `~/Desktop/LLM-Wiki/Projects/ToneBridge/` | 남는다 |
| 임시 폴더 | `/private/tmp/claude-501/…/scratchpad` | 재부팅·정리 때 사라진다. 필요한 스크립트는 이 폴더로 옮겨 뒀다 |
| GitHub·ssh·Resend·Play·Apple 로그인 | OS 사용자·브라우저 | Claude 계정과 무관하다 |

## 8. 상태 재확인 명령

```bash
cd ~/Desktop/Project/ToneBridge && git fetch && git status -sb && gh pr list --state open
```

```bash
ssh lenovo 'sudo kubectl get pods -n tonebridge; echo MAIL_HOST=$(sudo kubectl get secret tonebridge-mail -n tonebridge -o jsonpath="{.data.MAIL_HOST}" | base64 -d)'
```

```bash
for p in / /privacy /terms; do curl -s -o /dev/null -w "$p %{http_code}\n" https://tonebridge.mungji.com$p; done
```

`MAIL_HOST`가 `smtp.resend.com`이면 4절의 키 입력은 끝난 것이고, `/privacy`가 200이면 #94까지 끝난 것이다.

## 9. 새 세션에 붙여넣을 시작 문장

> `docs/handoffs/2026-12-24/HANDOFF.md`를 읽고 8절의 명령으로 현재 상태를 다시 확인한 다음, 5절의 남은 일 중 지금 진행할 수 있는 것부터 이어서 해줘.
