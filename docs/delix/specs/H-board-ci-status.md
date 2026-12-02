# SPEC — Spec H: delix-board'da yerel kapı ve GitHub CI durumu

> Size: **M** · Tier: 3 · Date: 2026-12-01 · Status: **approved (gate 1, 2026-12-01)** · rev 3 (rev 1: architect job A FIX P1×6 P2×1, security
> FINDINGS Medium×3 Low×4; on üçü kaynakta doğrulandı ve işlendi, biri §8'de; rev 2 yeniden incelenmedi; rev 3:
> CHANGELOG maddesi sürüm kartına, K511–K513)
> Source: bakımcının isteği (2026-12-01: "delixCrew açık oturumlarda github ve local CI ve build gibi durumları bu
> şekilde göstermemiz mümkün mü?", band ekran görüntüsüyle; seçenek 1 onayı). Grill kararları K490–K493 (kullanıcı),
> lead kararları K494–K513 (K511 kullanıcı). K aralığı K490–K529 (K520'den sonrası 2026-12-01'de eklendi; Spec G taslağı K460–K489). Kartlar T074–T076, dalgalar 41–43
> (T070 I002 lead'ine, T071–T073 Spec G'ye ayrılı). Satır numaraları main `270a2d8`'e göredir. Önceki board tasarımı:
> [`docs/spec/delix-board.md`](../../spec/delix-board.md) (delix-board 0.1.7); önceki spec: [`G-claude-security.md`](G-claude-security.md) (taslak).

## 1. Goal
delix-board'un istemin üstündeki band'i bugün yalnız oturumun kendi başlattığı Bash komutunu (`run_all.sh`,
`docker build`, `gh run watch` …) ve `delixcrew:*` alt ajanlarını gösteriyor (`plugins/delix-board/hooks/parse.ts:778-787`).
Uygulayıcı oturumda Stop kapısının koşturduğu testler (hook, Bash aracı değil) ve kimse izlemezken PR'ın GitHub
kontrolleri hiçbir oturumda görünmüyor. Spec H iki satır ekler: **yerel kapı** (dosyadan, ağsız) ve **GitHub CI**
(ayarla açılır, varsayılan kapalı). Oturumlar arası koşu paylaşımı önce ölçülür (M1). Başarı: masaüstünde açık bir
uygulayıcı oturumu kendi kapısını ve PR CI'ını, lead oturumu açık kartlarınkini band'de görür; `githubChecks` açıkça
`true` değilken board hiçbir `gh` süreci başlatmaz. Her iki satır bilgi amaçlıdır; kapı kararı Stop kapısında, merge
kararı GitHub'da kalır.

## 2. Out of scope
- Stop kapısının hook zincirine girmek (`classic.Stop` sarmak) (K490); `scripts/stop_gate.py`'yi değiştirmek.
- `/delixcrew:status`, `scripts/board.py` ve `parse.ts` (parite ikizi yok, K497).
- `$.http.fetch` ile GitHub API'si, token okumak, `git fetch`; CI yeniden başlatma, log indirme, PR'a yazma düğmesi.
- github.com dışındaki uzak depolar (GHE, GitLab): CI satırı yok (K507).
- Oturumlar arası koşu paylaşımı: M1 sonucuna kadar (K492); "go" ise yeni spec revizyonuyla REQ eklenir, T076 açılır.
- delix-board sürüm artışı ve H'nin CHANGELOG maddesi: G ve H için ortak 🔐 sürüm kartı, ikisi kapandıktan sonra
  (K493, K511).

## 3. Requirements (testable)

### Requirement: REQ-1 Yerel kapı durumu dosyadan
The system SHALL her kart worktree'si için `.delix/test-result.txt`'ın boyutu, mtime'ı ve metninden kapı durumunu
türetmek. Komut listesi `C` = o worktree'nin `docs/delix/delix.json`'ından `[test_command || "pytest -q"]` +
`extra_checks` (dizge listesiyse), `stop_commands` gibi (`scripts/common.py:243-251`); okunamazsa `["pytest -q"]`;
`N = min(|C|, 20)`. Blok k, `$ C[k]` başlık satırıyla başlar; k < N için `$ C[k+1]` başlığı göründüğünde, k = N için
metin `[exit n]\n\n` ya da `[timeout]\n\n` ile bittiğinde **tamam** sayılır (K506); bloğun sonucu, sonraki başlıktan
ya da EOF'tan önceki son boş olmayan satırdır. `B` = tamam blok sayısı; `L = min(540 × N, 600) + 60` sn (komut
zaman aşımı `stop_gate.py:62`, hook zaman aşımı `hooks/hooks.json:20`).
Durumlar: metin `[not run:` ile başlıyorsa **onaysız**; B = N ve tüm sonuçlar `[exit 0]` ise **geçti**, B = N
değilse **kaldı**; B < N ve `şimdi − mtime < L` → **sürüyor**; B < N ve `şimdi − mtime ≥ L` → **yarım kaldı**;
dosya yoksa durum yok. Dosya bugünkü kurallarla okunur (bağlantı değil, ≤ `MAX_FILE_BYTES`, `data.ts:47,96`).
#### Scenario: kapı başladı
- WHEN dosya 0 bayt, mtime 5 sn önce, N = 2
- THEN sürüyor
#### Scenario: ilk komut bitti
- WHEN metin `$ C[1]` bloğunu `[exit 0]\n\n` ile içeriyor, `$ C[2]` başlığı yok, N = 2, mtime 30 sn önce
- THEN sürüyor (geçti değil)
#### Scenario: sahte işaret
- WHEN `C[1]`'in çıktısı kendi `[exit 0]` satırını basıyor, `$ C[2]` başlığı yok, N = 2
- THEN sürüyor
#### Scenario: süreç öldü
- WHEN dosya 0 bayt, N = 2, mtime 700 sn önce (L = 660)
- THEN yarım kaldı
#### Scenario: onaysız komutlar
- WHEN ilk satır `[not run: commands not approved, hash …]`
- THEN onaysız

### Requirement: REQ-2 Yerel kapı band'de ve bildirimde
The system SHALL oturumun checkout'unda (`findTop(cwd)`, `register.tsx:51`) `.delix/card` varsa (`data.ts:319-324`
kuralıyla, `Snapshot.selfCard`) yalnız o kartın, yoksa tüm kart worktree'lerinin kapı durumunu göstermek (K495).
Başlangıç zamanı, durumun 0 baytta sürüyor görüldüğü ilk bakıştaki mtime'dır ve kart başına `$.state`'te tutulur;
kapı 0 baytı geçtikten sonra görülmeye başlandıysa başlangıç bilinmez (K505). Band satırı başlangıç biliniyorsa
`T074 · yerel kapı 3:12`, bilinmiyorsa `T074 · yerel kapı sürüyor`; aynı kartın son geçen koşusu varsa ilerleme
çubuğu. Sürüyor → geçti / kaldı / yarım kaldı geçişinde oturum başına tek toast (`delix · T074 yerel kapı geçti ·
4 dk 10 sn`; kaldı ve yarım kaldı önde; başlangıç bilinmiyorsa süresiz). Geçmiş (`history-1`, etiket
`stop-gate:<kart>`) yalnız başlangıcı bilinen geçti koşusunda yazılır.
#### Scenario: geçiş bir kez bildirilir
- WHEN aynı kart için iki bakış sürüyor, üçüncüsü geçti görür
- THEN tam bir toast; dördüncü bakış toast üretmez
#### Scenario: sonradan açılan oturum
- WHEN oturumun ilk bakışında dosya 9 KB ve sürüyor
- THEN satırda süre yok; geçince toast süresiz, geçmiş yazılmaz
#### Scenario: uygulayıcı oturumu başka kartı göstermez
- WHEN `selfCard` T074, T075'in kapısı sürüyor
- THEN band T075'i göstermez

### Requirement: REQ-3 GitHub CI ayarla açılır, varsayılan kapalı
The system SHALL CI sorgusunu yalnız `options.githubChecks === true` iken açmak; değer `register`'da bir kez okunur,
değişiklik oturum yeniden başlayınca geçer (K508). Kapalıyken board hiçbir `gh` süreci başlatmaz ve depo kimliğini
okumaz.
Açıkken: **depo kimliği** 20 sn'lik her bakışta bir kez, ana checkout'ta
`[...GIT, "config", "--no-includes", "--file", <common_dir>/config, "--get", "remote.origin.url"]` ile okunur
(`common_dir` `data.ts:181`; bütçe 4 + 3N yerine 5 + 3N); yalnız `https://github.com/<o>/<n>`,
`git@github.com:<o>/<n>` ve `ssh://git@github.com/<o>/<n>` biçimleri, sondaki `.git` atılır, her parça
`^[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}$` (K507). **Kapsam** (K503): arşivlenmemiş, `status` `OPEN_STATUSES` içinde
(`parse.ts:21`), `isMerged` olmayan kartlar; `selfCard` varsa yalnız o. **PR numarası** yalnız `^#?(\d{1,7})$` ya da
`^https://github\.com/<o>/<n>/pull/(\d{1,7})$` (o/n depo kimliğine eşit) biçiminden; kart oturumunda `STATE` boşsa
`.delix/report.md`'den. **Çağrı** tam olarak
`["gh", "pr", "checks", <n>, "-R", "github.com/<o>/<n>", "--json", "name,bucket,workflow"]`, `cwd` `/`, `timeoutMs`
10000, ortama eklenen (host ortamının üstüne yazılan) `GH_PROMPT_DISABLED=1`, `GH_NO_UPDATE_NOTIFIER=1`, `NO_COLOR=1`,
`GH_DEBUG=0` (K499). **Ritim** (K504): 60 sn'de bir tur, turda en çok 10 PR; son sonucu `pending` içermeyen ya da
hatalı PR 5 dk sonra yeniden sorulur; önceki tur bitmeden yeni tur başlamaz. **Sonuç:** çıkış 0, 1 ve 8'de stdout
(≤ 1 MiB, `utf8Bytes` `data.ts:59`) JSON dizisi olarak ayrıştırılır, `bucket` ∉ {pass, fail, pending, skipping,
cancel} olan girdi atlanır; başka çıkış, zaman aşımı, `gh` yok ya da ayrıştırma hatası satırı `CI ?` yapar ve debug
loga yalnız sabit sınıf (`timeout`, `enoent`, `exit <k>`, `parse`) yazılır, stdout ya da stderr değil.
#### Scenario: varsayılan kapalı
- WHEN `githubChecks` ∈ {yok, `null`, `false`, `"false"`, `"true"`, `"0"`, `0`, `1`, `""`}, açık durumlu ve PR'lı 3 kart, 10 dk
- THEN her `$.process.run` çağrısında `argv[0] === "git"` ve hiçbirinde `remote.origin.url` yok
#### Scenario: tarihî PR'lar
- WHEN 45 `accepted` kart sayısal `pr` taşıyor, açık durumlu kart yok
- THEN `gh` çağrısı yok
#### Scenario: kötü PR alanı ve depo
- WHEN `pr` `#12; rm -rf ~`, `-R evil/x` ya da `https://github.com/other/repo/pull/5`; ya da origin `https://gitlab.com/a/b`
- THEN o kart (ya da depo) için `gh` çağrısı yok
#### Scenario: argv birebir
- WHEN açık kart T075, `pr` `#103`, origin `git@github.com:tahircengiz/delixcrew.git`
- THEN çağrı `["gh","pr","checks","103","-R","github.com/tahircengiz/delixcrew","--json","name,bucket,workflow"]`, `cwd` `/`
#### Scenario: ayrıştırma
- WHEN stdout 2 `pass`, 1 `pending`, 1 `skipping`, 1 `weird` döner, çıkış 8
- THEN satır `T075 · CI 2/3 · 1 sürüyor`

### Requirement: REQ-4 CI metni temizlenir ve bildirilir
The system SHALL `gh` çıktısından gelen her adı mevcut `cut(s, 40)` ile çizmek (`parse.ts:817-822`: `\p{C}`, U+2028
ve U+2029 boşluk olur) (K510); bu metin dosyaya, `$.store`'a, debug loga ya da model bağlamına yazılmaz. Bir PR'ın
sonucu `pending` içerenden içermeyene geçince oturum başına tek toast: `delix · T075 CI kaldı: test` (ilk kalan
kontrolün adı) ya da `delix · T075 CI geçti (3/3)`.
#### Scenario: terminal kaçışı
- WHEN bir kontrol adı `"\u001B[2J\u202Etest"`
- THEN çizilen ve bildirilen ad `" [2J test"`

### Requirement: REQ-5 Band önceliği
The system SHALL band'de tek satır göstermek, öncelik sırasıyla: (1) oturumun kendi koşusu (bugünkü davranış),
(2) sürüyor durumundaki yerel kapı, (3) kalan CI, (4) süren CI, (5) bekleyen kapılar (bugünkü davranış). Aynı
sınıfta birden çoksa ilki ve `+k`; hiçbiri yoksa `next(e)` (K496).
#### Scenario: kapı ve CI birlikte
- WHEN T074'ün yerel kapısı sürüyor ve T075'in CI'ı kaldı
- THEN band T074 yerel kapı satırını gösterir; pane'in Bekleme görünümünde ikisi de var

### Requirement: REQ-6 Belgeler aynı değişiklikte
The system SHALL her kartın davranışını aynı PR'da `plugins/delix-board/README.md` ve `docs/spec/delix-board.md`'ye
yazmak; README iki satırın bilgi amaçlı olduğunu söyler. CHANGELOG maddesi kartlarda değil, ortak sürüm kartında
(K511: T068 `## Unreleased` başlığını 0.8.0'a çeviriyor, `docs/delix/tasks/T068-release-0-8-0.md:90`).
T075 ayrıca "delix-board runs no git fetch and no gh" bilinen sınır cümlesini `README.md`, `README.tr.md`,
`site/usage.html` ve `site/tr/usage.html`'de "`githubChecks` açık değilse" koşuluyla günceller (CLAUDE.md site kuralı).
#### Scenario: site testi
- WHEN T075'in dalında `bash tests/site_tests.sh`
- THEN geçer; iki usage sayfasında ve iki README'de `githubChecks` geçer

## 3b. Ölçüm M1 (lead, kod yok, dalga 41)
Soru: masaüstünde aynı anda açık A ve B oturumunda A'nın `$.store.set`'i B'nin sonraki `get`'inde görünüyor mu?
Kurulu 0.1.7'nin `history-1` anahtarıyla (`wait.ts:17-25,51-54`); B hiç geçmiş yazmaz, çünkü B'nin koşuları hep
başarısız biter (başarısız koşu geçmiş yazmaz, `wait.ts:51`). (0) B'de `false # install_trial`: toast "başarısız"
değilse yöntem geçersiz, dur. (1) B'de `sleep 15; false # install_trial`: band'de çubuk varsa etiketin eski geçmişi
var, `upgrade_restore_drill` ile baştan. (2) A'da `sleep 3 # install_trial` geçer, A geçmişi yazar. (3) B yeniden
başlatılmadan `sleep 15; false # install_trial`: çubuk görünür ve ~3 sn'de dolarsa **go**. Görünmezse B yeniden
başlatılıp (3) tekrarlanır: çubuk varsa "store oturum açılışında okunuyor", yoksa "paylaşılmıyor"; ikisi de **no-go**.
Kanıt B band'inin ekran görüntüleri; sonuç STATUS'a K satırı. Go: yeni spec revizyonu + T076 (oturum başına ayrı anahtar);
no-go: T075'in README cümlesine bilinen sınır.

## 4. Interface contracts
| Kind | Name | Signature / shape | Consumer |
|---|---|---|---|
| function | `gate.ts` `commandList(json: unknown)` | `→ string[]` (REQ-1 `C`, en çok 20) | `data.ts` |
| function | `gate.ts` `gateState(text, size, mtimeMs, now, commands: string[])` | `→ { state: 'none'\|'running'\|'passed'\|'failed'\|'notRun'\|'stalled', blocks }` | `data.ts`, `gate.test.ts` |
| function | `ci.ts` `repoSlug(url: string)` | `→ { owner, name } \| null` (REQ-3 biçimleri) | `data.ts` |
| function | `ci.ts` `prNumber(pr: string \| number \| null, slug)` | `→ string \| null` (rakamlar) | `register.tsx` |
| function | `ci.ts` `checksArgv(n, slug)` | REQ-3 argv, birebir | `register.tsx` timer |
| function | `ci.ts` `parseChecks(stdout, exitCode)` | `→ { pass, fail, pending, failed: string[] } \| null` | `views.tsx`, toast |
| git argv | depo kimliği | `[...GIT, "config", "--no-includes", "--file", <common_dir>/config, "--get", "remote.origin.url"]`, cwd ana checkout | `data.ts` (yalnız `githubChecks === true`) |
| userConfig | `githubChecks` | `{ type: "boolean", default: false }` | `register.tsx` |
| type | `Snapshot` | `+ selfCard: string \| null`, `+ slug: { owner, name } \| null`; `Card` `+ gate: GateState \| null`; atom şekli `snapshot-5` → `snapshot-6` (`register.tsx:17`) | `views.tsx` |
| state | `ci` atomu | `Record<kart, CiSummary & { at: number }>`, şekil `ci-1`; yalnız oturumda | `views.tsx` |
| test | yeni dosyalar | `plugins/delix-board/tests/gate.test.ts` (T074), `ci.test.ts` (T075) | `claude plugin test` |

## 5. Data and migration
Yeni dosya yazılmaz. `$.store`'da yalnız `history-1` içine `stop-gate:<kart>` girdileri eklenir; CI sonucu yalnız
`$.state`'te. Göç yok; atom şekli artışı eski önbelleği bırakır. `githubChecks` yoksa kapalı.

## 6. Security note
- 🔐 T075 `plugins/delix-board/.claude-plugin/plugin.json`'a dokunur (`protected_paths`: `plugins/*/.claude-plugin/**`).
  T074 korumalı yola dokunmaz (Tier 2).
- Varsayılan ağsız: yalnız `=== true` açar; REQ-3 testi her çağrının `argv[0]`'ını `"git"` diye denetler.
- `gh` yalnız okur: tek argv biçimi birebir test edilir, kabuk yok, PR numarası ve depo kimliği allowlist'ten
  (K498, K507); kullanıcının mevcut `gh` oturumu kullanılır, mod token okumaz, `$.http.fetch` yok.
- Güvenilmeyen klon: `gh` `/`'da ve host'u açık `-R github.com/<o>/<n>` ile koşar; ölçüldü (K502): bu biçim git
  süreci başlatmaz, deponun git ayarı devreye girmez. Depo kimliği `--no-includes --file <common_dir>/config` ile
  okunur; `config.worktree`, include ve `insteadOf` okunmaz.
- Görüntü bütünlüğü: kart oturumu ortak config'i başka yollarla değiştirip kendi kartına başka bir PR'ın "geçti"sini
  gösterebilir; kart oturumunda `git config remote.*` yazımı zaten reddediliyor (bash_gate). Satırlar bilgi amaçlıdır,
  README böyle yazar; merge GitHub'ın kendi kontrolüne bakar.
- Dış içerik: kontrol adları fork PR'ının workflow dosyasından gelebilir; `cut` (REQ-4) terminal kaçışını ve bidi'yi
  boşluğa çevirir; metin modele, dosyaya ve loga gitmez; stdout 1 MiB ile sınırlı; `GH_DEBUG=0`.
- Yerel kapı satırı test çıktısıyla taklit edilebilir (REQ-1 "sahte işaret" bunu tek başlıkta keser); gerçek kapı
  etkilenmez, satır bilgi amaçlıdır. `N` 20 ile sınırlı.
- Board Stop kapısının zincirine girmez (K490). Global güvenlik kapısının yedi maddesinden hiçbirine girmez.

## 7. Acceptance criteria (DoD)
- [ ] Her REQ senaryosu için `gate.test.ts` / `ci.test.ts`'te geçen test; `claude plugin test plugins/delix-board`
      yeşil, `claude plugin validate plugins/delix-board` hatasız
- [ ] `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` ve `claude plugin validate .` yeşil
- [ ] T074 ve T075: `qa` ACCEPT; T075: `security` CLEAN + 🔐 bakımcı onayı
- [ ] M1 sonucu STATUS'ta K satırı ve ekran görüntüsü kanıtıyla
- [ ] Ortak sürüm kartında kurulu sürümle gerçek kanal doğrulaması: masaüstünde uygulayıcı oturumu band'inde
      yerel kapı, lead band'inde `githubChecks` açıkken CI satırı (ekran görüntüsü); kapalıyken `ps` ile `gh` yok
- [ ] PR gövdesinde "How I tested"

## 8. Open questions
- P2 (security F6): `cut` UTF-16 birimiyle keser (`parse.ts:821`); astral bir karakter 40. birimde ikiye bölünürse
  tek vekil karakter kalır. Board'un tüm metni için var olan davranış; `parse.ts` değişmediği için (K497) burada
  düzeltilmez, istenirse ayrı intake.

## 9. Decisions
- K490 (kullanıcı, geri alınır): yerel kapı `test-result.txt`'tan izlenir; `classic.Stop` sarılmaz. Board kapının
  zincirine girmez, aynı kod lead'de ve uygulayıcıda çalışır. Bedel: kapının yazma biçimine örtük bağımlılık
  (`stop_gate.py:14-30,47-73`, `hooks/hooks.json:20`); REQ-1 testleri bu biçimi sabitler.
- K491 (kullanıcı, geri alınır): kart worktree'si olmayan oturum açık kartların PR'larını, kart oturumu yalnız kendi
  PR'ını sorgular.
- K492 (kullanıcı, geri alınır): oturumlar arası paylaşım önce ölçülür (M1); go/no-go STATUS'ta.
- K493 (kullanıcı, geri alınır): H, G'den sonra sıralanır; delix-board 0.2.0 G ve H için tek 🔐 sürüm kartı. G kapı
  1'de onaylanmazsa H beklemez.
- K494 (lead, geri alınır): spec `docs/delix/specs/H-…` (Spec C'den beri düzen); `docs/delix/SPEC.md` (Spec B) yerinde.
- K495 (lead, geri alınır): kart oturumunun band'i yalnız kendi kartını gösterir; pane tümünü gösterebilir.
- K496 (lead, geri alınır): band önceliği REQ-5; kendi koşu en üstte çünkü kullanıcının şu an beklediği odur.
- K497 (lead, geri alınır): yeni mantık yeni dosyalarda (`gate.ts`, `ci.ts`); `parse.ts` ve parite fixture'ı
  değişmez, yalnız `cut` içe aktarılır. T074, G'nin T071'iyle dosya paylaşmadığı için onu beklemez; `board.py` ikizi yok.
- K498 (lead, geri alınır): `gh api` ya da `$.http.fetch` yerine `gh pr checks`, çünkü kimlik doğrulama `gh`'de, mod
  token görmez.
- K499 (lead, geri alınır): `gh` `/`'da, sabit ortamla; ortam host ortamının üstüne yazılır (mod API tipi: "Variables
  set over the host process's own environment"). Bedel: `/` olmayan bir platformda kart cwd'yi sabitler.
- K500 (lead, geri alınır): yerel kapı geçmişi kart başına (`stop-gate:<kart>`); süre kart başına ölçülür, uydurma
  tahmin yok (delix-board.md §5).
- K501 (lead): rev 1'in dalga kararı; K509 ile değişti.
- K502 (lead, ölçüm): `gh` 2.86.0, `/`'dan `pr checks 99 -R github.com/tahircengiz/delixcrew --json
  name,bucket,workflow`: çıkış 0, 3 kontrol, `GIT_TRACE=1` ile git süreci yok, stderr boş (2026-12-01, Mac).
- K503 (lead, geri alınır): CI kapsamı açık durum (`OPEN_STATUSES`); "PR dolu ve merge değil" STATE'teki 45 `accepted`
  kartın hepsini kapsardı (`isMerged` yalnız `/^merge\b/` arar, `data.ts:351`).
- K504 (lead, geri alınır): turda en çok 10 PR, bitmiş ya da hatalı PR 5 dk aralıkla; kotayı lead'in kendi `gh`
  işleriyle paylaşır.
- K505 (lead, geri alınır): başlangıç yalnız 0 baytta görülen mtime; tamponlu yazma ara mtime'ı ileri ittiği için
  (`stop_gate.py:30,65`) süre ondan sayılmaz, bilinmeyen başlangıç uydurulmaz.
- K506 (lead, geri alınır): blok sonu bir sonraki komut başlığıyla ya da EOF'ta `[exit n]\n\n` ile ölçülür; tek
  `[exit 0]` satırı sayılmaz.
- K507 (lead, geri alınır): depo kimliği ortak config dosyasından, include'suz; yalnız github.com, host `-R`'de açık
  (miras kalan `GH_HOST` devreye girmez). Bedel: GHE ve ayna depolarda CI satırı yok.
- K508 (lead, geri alınır): `githubChecks` yalnız `=== true`; ayar bir kez okunur, değişiklik yeniden başlatmayla.
- K509 (lead, geri alınır): dalgalar: 41 T074 (frontend, Tier 2: REQ-1, REQ-2, REQ-5'in kapı kısmı, REQ-6) ve M1;
  42 T075 (frontend, Tier 3 🔐: REQ-3, REQ-4, REQ-5'in CI kısmı, REQ-6 kök belgeler) T074'ten (`views.tsx`,
  `types/index.d.ts`) ve README / README.tr / iki usage sayfasını değiştiren T070 ile (G onaylanırsa) T073
  birleştikten sonra; 43 T076 yalnız M1 go ise.
- K510 (lead, geri alınır): CI metni için yeni temizleyici yok, `cut` kullanılır; pane'de tek kural kalır.
- K511 (kullanıcı, geri alınır): H'nin CHANGELOG maddesi kartlarda değil, G+H ortak sürüm kartında; T068 henüz
  dağıtılmadı ve `## Unreleased`'ı 0.8.0'a çeviriyor, kartın maddesi önce girerse 0.8.0 notlarına düşerdi. Emsal:
  T064, T063'ün maddesini yazdı.
- K512 (lead, geri alınır): REQ-2'deki "kaldı ve yarım kaldı önde": aynı bakışta biten kapılarda kaldı ve yarım kaldı
  bildirimleri geçtiden önce gider (T074 D5, test I6).
- K513 (lead, geri alınır): T075 `Snapshot`'a `slug` eklerken atom şeklini `snapshot-7`'ye çıkarır; şekil artışı
  ucuzdur ve G'nin bir kartı da `Snapshot`'ı değiştirirse sıradan bağımsız kalır.
- K515 (ölçüm, M1, 2026-12-01): **geri çekildi**. İlk denemede B ve C'deki `sleep 40; false # install_trial` koşuları
  harness tarafından engellendi ve hiç başlamadı; "çubuk yok" gözlemi bir şey ölçmüyor. Geçerli kalan: başarısız koşu
  geçmiş yazmıyor, A kendi yazdığı geçmişi okuyor. M1 `sleep` olmayan bir iş yüküyle yeniden yapılacak.
- K516 (lead, geri alınır): T074 15 yerine 16 yeni testle kabul; kart I3(b)'yi "ayrı test" diye tanımlıyor (I3a, I3b).
- K517 (lead, geri alınır): T074 tur 1'de qa ve security, CI yeşilken yerel sıralı koşu bitmeden başladı; yerel koşu
  sonra 22/22 paket ve 67 test geçti.
- K518 (lead, geri alınır; T074.R1): satır sonu içeren bir kapı komutu varsa `gateState` arama yapmaz, durum `none`.
  Ölçüm (`3ef38c1`, `claude plugin test`): `['x', 'b' + '\n'.repeat(m)]` ile başlık araması karesel, 512 KiB'de tek
  bakış 28,7 sn. Satır sonu olmayan komutlarda arama sınırlı kalır (dört kötü durum kalıbı 512 KiB'de ≤ 0,1 ms).
  Böyle bir komutun kapı satırı görünmez; satır bilgi amaçlı (K490).
- K519 (lead, geri alınır): T074 tur 2'de qa ve security, Stop kapısı ve CI bitmeden başladı (K517 gibi); ikisi sonra
  yeşil geldi (`[exit 0]` ×2, CI `test`).
- K520 (kullanıcı, geri alınır, 2026-12-01): T074.R2'nin security Low bulgusu T075'te düzeltilir; ayrıntısı düzeltilene
  dek depo dışı lead notunda (K418). T075 kartının Files'ına `plugins/delix-board/hooks/gate.ts` ve
  `plugins/delix-board/tests/gate.test.ts` girer; kartı yazarken lead nottaki bulguyu ve önerilen testi architect'e verir.
- K521 (ölçüm, M1, 2026-12-02): **go**. Aynı klasörde (ana checkout) aynı anda açık iki masaüstü oturumunda A'nın
  `$.store.set`'i, yeniden başlatılmamış B'nin sonraki `get`'inde görünüyor. Yöntem §3b; `sleep` yerine
  `claude plugin test plugins/delix-board` (≈5 sn), etiket `upgrade_restore_drill` (`install_trial` ilk denemede A'da
  geçmiş kazandı). (0) B'de `false # upgrade_restore_drill`: Bekleme "Son koşular"da başarısız, yöntem geçerli.
  (1) B'de 16 koşuluk döngü + `false` (57,4 sn): Bekleme "İlk koşu: beklenen süre yok", etiketin geçmişi yok.
  (2) A (lead) tek geçen koşu (68 test) ile geçmiş yazdı; kontrol: A'nın başarısız 4 koşuluk döngüsünde A'nın
  bandında çubuk. (3) B yeniden başlatılmadan aynı döngü (70,4 sn): 0:13'te B'nin bandında ve Bekleme'de dolu çubuk,
  "beklenen süre aşıldı". B'nin her koşusu oturum kaydının zaman damgalarıyla doğrulandı (09:12:44, 09:19:10,
  09:24:56 UTC). Kanıt: B'nin ekran görüntüsü, depo dışı lead notunda. Sınır: yalnız aynı klasördeki oturumlar
  ölçüldü; kart worktree'sindeki bir oturumla paylaşım ölçülmedi. Sonuç (§3b): yeni spec revizyonu ve T076 (dalga 43);
  K492 kapandı; `docs/spec/delix-board.md:82`'deki "oturumlar arası" iddiası aynı klasör için doğrulandı.
