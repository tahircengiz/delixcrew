# SPEC — Spec H: delix-board'da yerel kapı ve GitHub CI durumu

> Size: **M** · Tier: 3 · Date: 2026-12-01 · Status: **approved (gate 1, 2026-12-01)**; rev 4 **approved (gate 1,
> 2026-12-02)** · rev 4 (rev 1: architect job A FIX P1×6 P2×1, security
> FINDINGS Medium×3 Low×4; on üçü kaynakta doğrulandı ve işlendi, biri §8'de; rev 2 yeniden incelenmedi; rev 3:
> CHANGELOG maddesi sürüm kartına, K511–K513; rev 4, 2026-12-02: M1 go (K521) sonrası REQ-7, grill K522–K525,
> lead K526–K529; rev 4 architect job A FIX P1×3 P2×4, security FINDINGS Low×4 + iki "emin değilim"; hepsi
> kaynakta doğrulandı ve işlendi, K529; rev 4'ün satır numaraları main `c0b605d`'ye göredir)
> Source: bakımcının isteği (2026-12-01: "delixCrew açık oturumlarda github ve local CI ve build gibi durumları bu
> şekilde göstermemiz mümkün mü?", band ekran görüntüsüyle; seçenek 1 onayı). Grill kararları K490–K493 (kullanıcı),
> lead kararları K494–K513 (K511 kullanıcı). K aralığı K490–K529 (K520'den sonrası 2026-12-01'de eklendi; Spec G taslağı K460–K489), T075 için K550–K569. Kartlar T074–T076, dalgalar 41–43
> (T070 I002 lead'ine, T071–T073 Spec G'ye ayrılı). Satır numaraları main `270a2d8`'e göredir. Önceki board tasarımı:
> [`docs/spec/delix-board.md`](../../spec/delix-board.md) (delix-board 0.1.7); önceki spec: [`G-claude-security.md`](G-claude-security.md) (taslak).

## 1. Goal
delix-board'un istemin üstündeki band'i bugün yalnız oturumun kendi başlattığı Bash komutunu (`run_all.sh`,
`docker build`, `gh run watch` …) ve `delixcrew:*` alt ajanlarını gösteriyor (`plugins/delix-board/hooks/parse.ts:778-787`).
Uygulayıcı oturumda Stop kapısının koşturduğu testler (hook, Bash aracı değil) ve kimse izlemezken PR'ın GitHub
kontrolleri hiçbir oturumda görünmüyor. Spec H iki satır ekler: **yerel kapı** (dosyadan, ağsız) ve **GitHub CI**
(ayarla açılır, varsayılan kapalı). Oturumlar arası koşu paylaşımı önce ölçüldü (M1, go, K521); rev 4 aynı projedeki
öteki oturumların uzun koşularını ekler (REQ-7). Başarı: masaüstünde açık bir
uygulayıcı oturumu kendi kapısını ve PR CI'ını, lead oturumu açık kartlarınkini ve uygulayıcıların süren build ve
testlerini band'de görür; `githubChecks` açıkça
`true` değilken board hiçbir `gh` süreci başlatmaz. Her iki satır bilgi amaçlıdır; kapı kararı Stop kapısında, merge
kararı GitHub'da kalır.

## 2. Out of scope
- Stop kapısının hook zincirine girmek (`classic.Stop` sarmak) (K490); `scripts/stop_gate.py`'yi değiştirmek.
- `/delixcrew:status`, `scripts/board.py` ve `parse.ts` (parite ikizi yok, K497).
- `$.http.fetch` ile GitHub API'si, token okumak, `git fetch`; CI yeniden başlatma, log indirme, PR'a yazma düğmesi.
- github.com dışındaki uzak depolar (GHE, GitLab): CI satırı yok (K507).
- Öteki oturumların koşuları için toast, geçmiş yazımı ve `delixcrew:*` alt ajan satırları (K522); CI sonucunu
  oturumlar arasında paylaşmak; `history-1`'in göçü ve projeler arası etiket çakışması (bugün bir etiketin tahmini
  tüm projelerde ortak, K524).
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
- THEN her `$.process.run` çağrısında `argv[0] === "git"` ve hiçbirinde `remote.origin.url` yok (K551: boolean olmayan
  değerde motor modülü hiç yüklemez; test edilen değerler yok ve `false`)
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
(2) sürüyor durumundaki yerel kapı, (3) öteki oturumun koşusu (REQ-7, yalnız `selfCard === null`), (4) kalan CI,
(5) süren CI, (6) bekleyen kapılar (bugünkü davranış). Aynı
sınıfta birden çoksa ilki ve `+k`; hiçbiri yoksa `next(e)` (K496, K522).
#### Scenario: kapı ve CI birlikte
- WHEN T074'ün yerel kapısı sürüyor ve T075'in CI'ı kaldı
- THEN band T074 yerel kapı satırını gösterir; pane'in Bekleme görünümünde ikisi de var

### Requirement: REQ-6 Belgeler aynı değişiklikte
The system SHALL her kartın davranışını aynı PR'da `plugins/delix-board/README.md` ve `docs/spec/delix-board.md`'ye
yazmak; README iki satırın bilgi amaçlı olduğunu söyler. CHANGELOG maddesi kartlarda değil, ortak sürüm kartında
(K511: T068 `## Unreleased` başlığını 0.8.0'a çeviriyor, `docs/delix/tasks/T068-release-0-8-0.md:90`).
T075 ayrıca "delix-board runs no git fetch and no gh" bilinen sınır cümlesini `README.md`, `README.tr.md`,
`site/usage.html` ve `site/tr/usage.html`'de "`githubChecks` açık değilse" koşuluyla günceller (CLAUDE.md site kuralı).
T076 kök belgelere ve siteye dokunmaz; `docs/spec/delix-board.md:82`'deki "oturumlar arası" cümlesine kanıtı (K521,
K525) ve `history-1`'in bilinen sınırını (K524) yazar.
#### Scenario: site testi
- WHEN T075'in dalında `bash tests/site_tests.sh`
- THEN geçer; iki usage sayfasında ve iki README'de `githubChecks` geçer

### Requirement: REQ-7 Öteki oturumların uzun koşuları
The system SHALL delix projesindeki (`Snapshot.isDelix`) etkin her oturumun süren Bash koşularını (`kind === 'bash'`,
`status === 'running'`) `$.store`'da oturum başına bir anahtara yazmak ve aynı projedeki öteki oturumların girdilerini
göstermek (K522–K526, K529).
**Bağlam:** `refresh` (`register.tsx:30-44`) snapshot'ı yazdıktan sonra, kendi try/catch'inde, `share` atomuna
`ShareCtx` yazar: `key` = `runs-1:${await $.session.id()}`; `project` = `rt.cache.worktrees.git.common_dir ?? rt.top`
(ana checkout ve worktree'leri için aynı dizgi, `data.ts:182-183`); `where` = `selfCard ?? basename(rt.top)`.
`isDelix` değilse `share` `null`. `Snapshot` değişmez.
**Değer:** `sharedEntry(runs, ctx, now)` = `{ v: 1, project, where, at: now, runs }`; `runs` en çok 5 koşu, her biri
yalnız `{ label, startedAt, pass, fail, expectedMs }`; süren Bash koşusu yoksa `null`. `label` bir `DEFAULT_PATTERNS`
etiketiyse (`parse.ts:778-787`) olduğu gibi, değilse sabit `özel desen` yazılır, çünkü extraPatterns etiketi komut
metninin kendisi (`parse.ts:795`). `command`, `tail`, `outputPath`, `taskId` yazılmaz.
**Yazım:** `wait.ts` `publishRuns($, force)` `share` ve `runs` atomlarını okur; modül en son yazdığı anahtarı ve
zamanı (`written`) tutar. Değer `null` iken `written` varsa o anahtarı siler, yoksa store'a dokunmaz. Değer varken
`force`, `written` yok, anahtar değişmiş (önce eskisi silinir) ya da `now − written.at ≥ 20 sn` ise yazar. Çağrılar:
`startRun` ve `finishRun` sonunda ve `register.tsx:146`'daki ret silmesinden sonra `force: true`; `pollRuns` tikinde
(`register.tsx:57`) `force: false`. `session.end` (`/clear` dahil) `runs-1:${e.sessionId}`'yi siler.
**Okuma:** aynı try/catch'te `keys()`'in son 20 `runs-1:` anahtarı için `get` ve `readShared(key, value, ctx, now)`;
fonksiyon throw etmez, yalnız listelenen alanlarla yeni nesne kurar. Girdi kabulü: düz nesne, `v === 1`,
`project === ctx.project`, `key !== ctx.key`, `typeof where === 'string'`, `Array.isArray(runs)`,
`Number.isFinite(at)`, `0 ≤ now − at < 60 sn`. `where` `^T\d{3}$` ya da `^[A-Za-z0-9._-]{1,40}$` değilse `?` olur.
İlk 5 koşudan şunlar atlanır: `label`'ı `DEFAULT_PATTERNS` etiketi ya da `özel desen` olmayan; `startedAt`, `pass`,
`fail`'i sonlu ve ≥ 0 olmayan; `expectedMs`'i `null` ya da sonlu > 0 olmayan. Koşusu kalmayan girdi gösterilmez.
Kabul edilen en çok 10 girdi, `at`'i yeni olan önce, `others` atomuna; `others` boş değilse `now` atomu da güncellenir
(`wait.ts:146` gibi).
**Temizlik:** `activate`'te timer'lar kurulduktan sonra beklenmeden (`void`), `isSweepable(value, now)` olan en çok
64 `runs-1:*` anahtarı silinir: düz nesne değil, `at` sonlu değil, `now − at ≥ 1 sa` ya da `at − now > 60 sn`. Başka
önekli anahtara dokunulmaz.
**Gösterim:** Bekleme'de "Diğer oturumlar" bölümü: her koşu için `where · label`, `clock(now − startedAt)`,
`expectedMs` varsa çubuk, `pass + fail > 0` ise sayaç. Band REQ-5 sınıf (3), yalnız `selfCard === null` iken: tek Text
`${where} · ${label} ${clock(now − startedAt)}`, `at`'i en yeni girdinin ilk koşusu; `expectedMs` varsa çubuk, sayaç
yok; `+k` = gösterilen tüm girdilerde kalan koşu sayısı. Toast yok, geçmiş yazılmaz. Store hatası yutulur; debug loga
yalnız sabit sınıf (`store`) yazılır.
**Geçmiş:** `finishRun` ve `followGates` `history-1`'i okuyamazsa (`get` reddederse) yazmaz. Bugün red `{}` sayılıyor
ve anahtar tek girdiyle yeniden yazılıyor (`wait.ts:54-56,151-153`) (K529).
#### Scenario: yayın ve bitiş
- WHEN `isDelix` oturum `a` (proje P, `selfCard` T076) `run_all.sh`'yi arka planda başlatır, sonra koşu biter
- THEN koşu sürerken `runs-1:a` = `{ v: 1, project: P, where: "T076", at, runs: [{ label: "run_all.sh", startedAt,
  pass, fail, expectedMs }] }`, başka alan yok; bitince `runs-1:a` yok
#### Scenario: özel desen
- WHEN `extraPatterns` `deploy.*`, komut `deploy --token x`
- THEN `runs-1:a`'daki etiket `özel desen`; değerin JSON'unda `token` geçmez
#### Scenario: lead band'i
- WHEN store'da `runs-1:b` (proje P, `where` T076, `at` 5 sn önce, `startedAt` 42 sn önce); oturumun projesi P,
  `selfCard` null, kendi koşusu ve süren yerel kapısı yok
- THEN band `T076 · run_all.sh 0:42`, 4 sn sonraki refresh'te `T076 · run_all.sh 0:46`; Bekleme'nin "Diğer oturumlar"
  bölümünde aynı koşu
#### Scenario: gösterilmeyenler
- WHEN `runs-1:b`'nin `at`'i 61 sn önce; ya da projesi Q; ya da anahtar oturumun kendisininki; ya da oturumun
  `selfCard`'ı T075; ya da oturum `isDelix` değil
- THEN band'de yok; yalnız `selfCard` T075 durumunda Bekleme gösterir
#### Scenario: heartbeat
- WHEN `a`'nın arka plan koşusu 90 sn sürer
- THEN okuyanın gördüğü `now − at` hep < 25 sn
#### Scenario: alt ajan paylaşılmaz
- WHEN `a`'da 10 sn boyunca yalnız `delixcrew:qa` sürüyor
- THEN `store.set` ve `store.delete` çağrısı yok
#### Scenario: temizlik
- WHEN açılışta store'da `at`'i 3601 sn önce `runs-1:c`, 61 sn önce `runs-1:d`, değeri `[]` `runs-1:e`, `at`'i 120 sn
  ileride `runs-1:f` ve `history-1` var
- THEN `runs-1:c`, `runs-1:e`, `runs-1:f` silinir; `runs-1:d` ve `history-1` kalır
#### Scenario: okuma ve silme sınırı
- WHEN store'da 100 bayat ve 30 taze `runs-1:` anahtarı var
- THEN açılışta en çok 64 silme; refresh başına en çok 20 `runs-1:` `get`'i
#### Scenario: kötü değer
- WHEN `runs-1:x`'in `where`'i `"\u001B[2J" + "x".repeat(200)`, ilk 5 koşusundan birinin `startedAt`'i `"abc"`,
  birinin `label`'ı `rm -rf ~`, üçü geçerli; ayrıca `where: 5`, `runs: {}`, `null` değer ve kendi `__proto__`
  anahtarı olan girdiler
- THEN `x` `?` adıyla üç koşu gösterir; ötekiler gösterilmez; refresh hata vermez, snapshot güncellenir
#### Scenario: okunamayan geçmiş
- WHEN `get("history-1")` reddeder ve bir koşu geçer
- THEN `store.set("history-1", …)` çağrısı yok

## 3b. Ölçüm M1 (lead, kod yok, dalga 41)
Soru: masaüstünde aynı anda açık A ve B oturumunda A'nın `$.store.set`'i B'nin sonraki `get`'inde görünüyor mu?
Kurulu 0.1.7'nin `history-1` anahtarıyla (`wait.ts:17-25,51-54`); B hiç geçmiş yazmaz, çünkü B'nin koşuları hep
başarısız biter (başarısız koşu geçmiş yazmaz, `wait.ts:51`). (0) B'de `false # install_trial`: toast "başarısız"
değilse yöntem geçersiz, dur. (1) B'de `sleep 15; false # install_trial`: band'de çubuk varsa etiketin eski geçmişi
var, `upgrade_restore_drill` ile baştan. (2) A'da `sleep 3 # install_trial` geçer, A geçmişi yazar. (3) B yeniden
başlatılmadan `sleep 15; false # install_trial`: çubuk görünür ve ~3 sn'de dolarsa **go**. Görünmezse B yeniden
başlatılıp (3) tekrarlanır: çubuk varsa "store oturum açılışında okunuyor", yoksa "paylaşılmıyor"; ikisi de **no-go**.
Kanıt B band'inin ekran görüntüleri; sonuç STATUS'a K satırı. Go: yeni spec revizyonu + T076 (oturum başına ayrı anahtar);
no-go: T075'in README cümlesine bilinen sınır. **Sonuç: go** (K521, 2026-12-02); rev 4 REQ-7'yi ekler.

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
| test | yeni dosyalar | `plugins/delix-board/tests/gate.test.ts` (T074), `ci.test.ts` (T075), `share.test.ts` (T076) | `claude plugin test` |
| function | `share.ts` `sharedEntry(runs: Run[], ctx: ShareCtx, now)` | `→ SharedEntry \| null` (REQ-7 değeri; süren Bash koşusu yoksa null) | `wait.ts` |
| function | `share.ts` `readShared(key, value: unknown, ctx: ShareCtx, now)` | `→ SharedEntry \| null`; throw etmez (REQ-7 okuma kuralları) | `register.tsx` |
| function | `share.ts` `isSweepable(value: unknown, now)` | `→ boolean` (REQ-7 temizlik) | `register.tsx` `activate` |
| function | `wait.ts` `publishRuns($, force: boolean)` | REQ-7 yazım kuralı; modülde `written: { key, at } \| null` | `wait.ts`, `register.tsx` |
| type | `ShareCtx` | `{ key: string, project: string, where: string }` | `share.ts`, `wait.ts` |
| store | `runs-1:<session id>` | `SharedEntry = { v: 1, project, where, at, runs: SharedRun[] }`, `SharedRun = { label, startedAt, pass, fail, expectedMs }` | öteki oturumlar |
| state | `share` atomu | `ShareCtx \| null`, şekil `share-1`; `refresh` yazar, `wait.ts` okur | `wait.ts` |
| state | `others` atomu | `SharedEntry[]`, şekil `others-1`; yalnız oturumda; `Ctx` `+ others`; `Snapshot` değişmez | `views.tsx` |
| hook | `session.end` | `runs-1:${e.sessionId}`'yi siler (1,5 sn sınırı içinde) | `register.tsx` |

## 5. Data and migration
Yeni dosya yazılmaz. `$.store`'da yalnız `history-1` içine `stop-gate:<kart>` girdileri eklenir; CI sonucu yalnız
`$.state`'te. Göç yok; atom şekli artışı eski önbelleği bırakır. `githubChecks` yoksa kapalı.
REQ-7 aynı store dosyasına oturum başına bir `runs-1:<session id>` anahtarı ekler (girdi ≤ ~1 KB); sahibi siler,
kalıntıyı `activate` temizler. `history-1` değişmez (K524); göç yok.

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
- REQ-7 (T076, Tier 2): korumalı yola, `plugin.json`'a ve `userConfig`'e dokunmaz; ağ ve süreç yok, yalnız `$.store`
  (kullanıcının `~/.claude/plugins/store/` altındaki 0600 dosyası, K526) ve yalnız delix projelerinde. Yazılan yalnız
  izinli etiket (yerleşik desen adı ya da `özel desen`), sayılar, zamanlar, kart kimliği ya da klasör adı ve git common
  dir yolu; komut metni, extraPatterns eşleşmesi, çıktı satırları ve dosya yolları yazılmaz, çünkü komutta sır olabilir.
- Okunan girdi güvenilmez JSON: throw etmeyen tip denetimi, yalnız listelenen alanlarla yeni nesne (spread yok),
  etiket ve `where` için izin listesi (fail closed: etiket dışı koşu atlanır, `where` `?` olur), sonlu sayılar; okuma
  refresh başına 20, temizlik açılış başına 64 anahtarla sınırlı. Metin modele, dosyaya ve loga gitmez.
- Görüntü sahteciliği: kullanıcı olarak çalışan her süreç store'a sahte satır yazabilir; güvenilmeyen bir dizinde
  (arşivden açılmış klasör) klasör adı ve `.git` yönlendirmesiyle common dir de sahte olabilir. Yeni bir güven sınırı
  yok; satır bilgi amaçlı, kapı ve merge kararını etkilemez.
- Store dolması ve kilit: girdi ≤ ~1 KB ve temizlik 4 MiB sınırını pratikte dışlar; `set` kilidi 10 denemede alamazsa
  hata yutulur, sonraki tikte yeniden yazılır. `history-1` okunamazsa yazılmaz (K529), böylece okunamayan bir store
  geçmişi tek girdiyle ezmez. `session.end` yetişmezse girdi 60 sn sonra gizlenir, 1 saat sonra silinir.

## 7. Acceptance criteria (DoD)
- [ ] Her REQ senaryosu için `gate.test.ts` / `ci.test.ts` / `share.test.ts`'te geçen test; `claude plugin test plugins/delix-board`
      yeşil, `claude plugin validate plugins/delix-board` hatasız
- [ ] `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` ve `claude plugin validate .` yeşil
- [ ] T074, T075 ve T076: `qa` ACCEPT; T075: `security` CLEAN + 🔐 bakımcı onayı
- [ ] M1 sonucu STATUS'ta K satırı ve ekran görüntüsü kanıtıyla
- [ ] Ortak sürüm kartında kurulu sürümle gerçek kanal doğrulaması: masaüstünde uygulayıcı oturumu band'inde
      yerel kapı, lead band'inde `githubChecks` açıkken CI satırı (ekran görüntüsü); kapalıyken `ps` ile `gh` yok;
      lead band'inde bir uygulayıcı worktree oturumunun süren koşusu (K525, ekran görüntüsü)
- [ ] PR gövdesinde "How I tested"

## 8. Open questions
- P2 (security F6): `cut` UTF-16 birimiyle keser (`parse.ts:821`); astral bir karakter 40. birimde ikiye bölünürse
  tek vekil karakter kalır. Board'un tüm metni için var olan davranış; `parse.ts` değişmediği için (K497) burada
  düzeltilmez, istenirse ayrı intake.
- P2 (rev 4): `common_dir` ana checkout'ta `join(top, ".git")`, worktree'de git'in verdiği mutlak yol; ikisi bugün aynı
  dizgi, ama symlink'li bir yolda (`/tmp` ↔ `/private/tmp`) ayrışabilir ve o oturumlar birbirini görmez. Bilgi amaçlı
  satırda kabul edildi; gerekirse `--path-format=absolute` ayrı intake.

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
- K522 (kullanıcı, geri alınır, 2026-12-02): öteki oturumların süren Bash koşuları Bekleme'de hep, band'de yalnız
  `selfCard === null` iken REQ-5 sınıf (3) olarak; kart oturumunun band'i değişmez (K495). Alt ajan satırları, toast
  ve geçmiş paylaşılmaz.
- K523 (kullanıcı, geri alınır): oturum başına anahtar `runs-1:<session id>`; sahip yalnız kendi anahtarını yazar ve
  siler; 20 sn heartbeat, 60 sn bayatlık, açılışta 1 saatlik temizlik. Komut metni, çıktı ve dosya yolu yazılmaz.
  Seçilmeyen: koşu başına anahtar (kazancı yok), tek ortak anahtar (get+set arası kilitsiz, yazımlar kaybolur).
- K524 (kullanıcı, geri alınır): `history-1` olduğu gibi kalır; iki oturum birkaç ms arayla geçerse son yazan kazanır
  ve bir etiketin tahmini bir koşu gecikir. Bilinen sınır, README'de. Seçilmeyen: etiket başına anahtar (göç),
  yaz-sonra-doğrula (pencereyi kapatmaz).
- K525 (kullanıcı, geri alınır): kart worktree oturumları dahil; ayrı ölçüm (M2) yapılmaz. Kanıt K526'nın kod okuması
  ve M1; gerçek kanal doğrulaması G+H sürüm kartının DoD'unda. Paylaşılmazsa satır yalnız görünmez.
- K526 (lead, kod okuması, 2026-12-02): masaüstünün Claude Code 2.1.332'sinde `$.store` eklenti başına tek dosya:
  yol `~/.claude/plugins/store/<eklenti kimliği>-<sha256 ilk 12>.json` (bugün `delix-board_delixcrew-66d063c37510.json`),
  yalnız eklenti kimliğinden türer, cwd girmez; dosya kipi 0600. `get` ve `keys` her çağrıda dosyayı okur (önbellek
  yok, M1 ile tutarlı). `set` ve `delete` `<dosya>.lock` kilidini alır (10 deneme, 5–100 ms), dosyayı yeniden okur,
  yalnız kendi anahtarını birleştirir ve dosyanın tamamını yazar; böylece farklı anahtarlar birbirini ezmez, aynı
  anahtarda eklentinin get+set'i kilitsizdir (K524). Sınırlar: anahtar ≤ 256 karakter, store ≤ 4 MiB JSON.
- K527 (lead, geri alınır): T076 (frontend, Tier 2, dalga 43: REQ-7, REQ-5 sınıf 3, REQ-6) T075'i beklemez; T075
  T070 ve T073'ü bekliyor, T076 kök belgelere ve siteye dokunmuyor. İkisi `register.tsx`, `views.tsx`,
  `types/index.d.ts`, plugin README ve `docs/spec/delix-board.md`'yi paylaşır; hangisi önce birleşirse öteki onun
  üstüne kurulur, band sırası REQ-5'te ikisi için sabit. K509'un "43 T076 yalnız M1 go ise" koşulu K521 ile sağlandı.
- K528 (lead, geri alınır): yeni mantık yeni `share.ts`'te, saf fonksiyonlar `share.test.ts`'te (K497 deseni);
  `wait.ts` ve `register.tsx` yalnız çağırır. Proje kimliği yeni git çağrısı açmaz, `worktrees()`'ın `common_dir`'ini
  kullanır (bütçe 4 + 3N değişmez).
- K529 (lead, geri alınır): rev 4 incelemesi işlendi. Architect: `wait.ts`'e bağlam `share` atomuyla, `Snapshot`
  değişmez (P1); diğer oturum varken `refresh` `now` atomunu ilerletir (P1); yazım başlangıç, bitiş ve 20 sn
  heartbeat, 10 sn kısma kuralı ve `suites`/`expectedChecks` çıktı; yalnız yazdığı anahtarı siler, `/clear`
  `session.end` ile; band satırı tek Text; okuma 20 anahtarla sınırlı. Security: extraPatterns etiketi `özel desen`
  olur (architect P1 ile aynı bulgu, `parse.ts:795`); `readShared` throw etmez, tip ve izin listesi, `where` `?`;
  temizlik 64 silme, beklenmeden; `v` farkı tek başına silme nedeni değil (başka sürümdeki canlı oturum). İki "emin
  değilim": motorun dosya yazımının atomik olduğu ikilide doğrulanamadı, bunun yerine `history-1` okunamazsa yazılmaz;
  yayın yalnız `isDelix` iken (delix dışı klasörlerin yolu store'a girmez). Mevcut davranış farkı: `history-1`'in red
  durumunda yazılmaması T076'da `wait.ts:54-56,151-153`'e iki satırlık değişiklik.
- K550 (lead, geri alınır, 2026-12-02): T075 kartı taban `713ee17`'de (T070 `3606f20`, T076 `33ca45f` birleşti),
  dalga 42, Tier 3 🔐 frontend, 15 dosya, 21 yeni test; architect job B + C, çakışma yok. G onaysız: K493 gereği T073
  beklenmez.
- K551 (lead, ölçüm): motor `userConfig` değerini modül yüklenmeden denetler; `boolean` `githubChecks` için `"true"`,
  `"false"`, `"0"`, `""`, `0`, `1` modülü yükletmez, `null`'ı `test()` reddeder. REQ-3 "varsayılan kapalı" senaryosu
  yok ve `false` ile test edilir; kod `=== true` ile açar (kit 2.1.332).
- K552 (lead, ölçüm): test kitinde fırlatan `process.run` kancası çağrıyı "no implementation" ile reddettirir (sınıf
  `timeout`); `{ deny: 'spawn gh ENOENT' }` mesajı taşır (sınıf `enoent`). Gerçek motorun eksik `gh` mesajı sürüm
  kartında doğrulanır.
- K553 (lead, geri alınır): `Card.statePr`; `ci` atomu `CiRow { pr, at, checks | null }` (`ci-1`, §4'teki şekil `CI ?`'yi
  ve sorulan PR'ı tutamaz); `cancel` kaldı, `skipping` toplam dışı; toast her pending → pending-değil geçişinde; K520
  sınırı `age >= -60_000`; ilk tur 60 sn sonra; seçenek açıkken origin okuması delix olmayan depoda da yapılır.
- K554 (lead, geri alınır): K520 kartta ve belgelerde yalnız kural ve testiyle geçer; ayrıntı birleşene dek depo dışı
  lead notunda (K418).
- K555 (kullanıcı, geri alınır, 2026-12-02): kapı 1 🔐 "Evet T075 🔐, I046 hariç"; I046'nın cümlesi sürüm kartına.

## 10. Close note (drift check, 2026-12-02, main `666ed05`; intake I057)
§1–§9 stay as approved at gate 1 (rev 4). Decisions taken after gate 1 were recorded in `STATUS.md` §19 and the cards,
so the spec lines below no longer describe the merged code. Each entry names the spec line, what holds instead and the
decision that changed it; read those lines with this note. Refs are I057's; line numbers are this file's at `666ed05`.
- `H.close.6` · §4 (lines 247–248): the snapshot atom is `snapshot-7` (`plugins/delix-board/hooks/register.tsx:19`),
  and the `ci` atom is `Record<kart, CiRow>` with `CiRow = { pr, at, checks: CiSummary | null }`
  (`plugins/delix-board/types/index.d.ts:191`), so `CI ?` and the PR asked about are kept. `gateState` also returns
  `size` and `mtimeMs`, and `prNumber` is used in `ci.ts`, not `register.tsx`. Decisions: K513, K553.
- `H.close.7` · REQ-1 (lines 48–49) has no bound for a future mtime. A result dated more than 60 s ahead is not a
  running gate: `age >= -60_000` (`plugins/delix-board/hooks/gate.ts:74`), documented in the plugin README.
  Decisions: K520, K553, K554 (intake I052).
- `H.close.8` · §2 (lines 35–36) and REQ-6 (lines 142–143) plan one 🔐 release card for G and H, with T068 turning
  `## Unreleased` into 0.8.0. 0.8.0 shipped before; H shipped alone as delix-board 0.2.0 (T078, PR #110,
  `plugins/delix-board/.claude-plugin/plugin.json:4`), its items under `## Unreleased` naming delix-board 0.2.0, and
  the root version stayed 0.8.0. Decisions: K563, K564.
- `H.close.9` · §7 (lines 301 and 303–305): T075's security verdict was `🔐 HUMAN_APPROVAL` with no finding (the
  protected path), not `CLEAN`, with the maintainer's 🔐 (K555, K558). The desktop screenshots of the CI line and of
  the lead band's other-session row were not taken; terminal evidence of the real engine and the store entry stood in
  (K569). A desktop session the maintainer never opened does not start the board, so it shares no runs (K568,
  intake I053).
- `H.close.10` · REQ-7 "Geçmiş" (lines 185–186) still describes the behaviour before T076 (a rejected read counted as
  `{}` and the key rewritten). Since T076 a rejected read writes nothing (`plugins/delix-board/hooks/wait.ts:60-61`,
  `:160-161`); a stored value that is a string or a number still skips the write and the run-end delete (intake I054).
  The header (line 11) also leaves out T078 and wave 45. Decision: K529.

Open work from this close, outside the spec text: I055 (a CI toast is lost after a failed check round) and I056 (the
pane spec and README trail the code), both `accept`, for the next card that touches the board.
