# SPEC — Spec I: Tek Lead oturumu, alt oturum bildirimi ve kapı 2'de arşiv

> Size: **M** · Tier: 2 · Date: 2026-12-02 · Status: **approved (gate 1, 2026-12-02)** (rev 3)
> rev 2 (2026-12-02): architect job A FIX (P1×6, P2×1); yedisi kaynakta doğrulandı ve işlendi (K586–K593); rev 2
> yeniden incelenmedi. rev 3 (2026-12-02): bakımcının ek isteği REQ-8 (mimari ve güvenlik eklemeleri insan diliyle
> onaya; döngü sınırı), K594–K597; rev 2'nin ekleme niteliğindeki kararları (K586–K589) REQ-8'e göre onaya sunuldu ve onaylandı.
> Source: bakımcının isteği (2026-12-02: projede tek bir Lead oturumu alt oturumları yönetsin; alt oturumlar işleri
> bitince Lead'e bildirsin; Lead işi biten oturumu arşivleyip yeni işi yeni oturumla sürdürsün; Lead'i proje bitince
> kullanıcı elle arşivlesin). Grill kararları K570–K575 (kullanıcı), lead kararları K576–K599; K586–K589, K596 ve K599 kullanıcı onaylı (REQ-8 paketi, 2026-12-02 "öneri"). K aralığı K570–K599.
> Satır numaraları main `505928d`'ye göredir. Kartlar T085–T089, dalgalar 50–51 (K598). Önceki spec: [`H-board-ci-status.md`](H-board-ci-status.md).

## 1. Goal
Bugün "lead" bir oturum değil, bir dal adı: `STATE.json`'daki uygulayıcı kayıtlarında `by` beş ayrı değer taşıyor
(main 28, `claude/spec-c-board` 9, …), lead'ler ayrı worktree'lerde kendi `STATE.json` kopyalarıyla çalıştı ve T032'yi
iki lead paralel yaptı. Alt oturum bittiğinde Lead'e haber yalnız masaüstü uygulamasının "alt oturum turunu bitirdi"
notuna kalıyor; hiçbir skill oturum arşivlemiyor (T076'nın oturumunu bakımcı elle arşivledi, `STATUS.md` §19.3c).
Spec I masaüstünde (Code sekmesi) projeye **ana checkout'ta çalışan tek bir Lead oturumu** kaydeder: Lead adımları
kayıtla eşleşmeyen oturumda ya da başka bir worktree'de durur, kart oturumları Lead'e bildirir, Lead kapı 2 onayıyla
biten oturumu arşivler ve dalga planındaki sıradaki kartı yeni oturumla açar. Lead'i yalnız kullanıcı, proje bitince
arşivler. Ayrıca grill'den sonra architect ya da security'nin önerdiği her yeni özellik ve güvenlik önlemi
kullanıcıya insan diliyle, örnek kullanımla anlatılıp onayı alınmadan spec'e ve kartlara girmez; inceleme döngüsü
sınırlıdır (REQ-8). Başarı: bir spec'in bütün kartları tek Lead oturumundan açılır; oturum kimliği bilinen her
`accepted` kartın oturumu arşivlenir (`archived_at` dolu); ikinci bir oturum dispatch, review ve close çalıştıramaz;
spec'teki her `add` bulgusunun bir kullanıcı kararı (K, "kullanıcı") vardır.

## 2. Out of scope
- Hook ile zorlama: `write_gate.py`, `bash_gate.py`, `common.py`, `hooks/hooks.json` değişmez (K571).
- Terminal yolu (`claude -p`, `claude -w`): bugünkü akış aynen; Lead kontrolü "atlandı" notuyla geçilir, arşiv ve
  sabitleme yok (K575).
- `/delixcrew:verify` (K43 tek oturum modu), `/delixcrew:start` ve `/delixcrew:spec`: kontrol yok (K587, K588).
- `scripts/board.py` içindeki `derive()` ve `tests/fixtures/board_parity.json`; delix-board paneli (TS) (K578).
- Uygulamanın hesap ayarları (`auto_archive_on_pr_close`, `auto_archive_inactive_days`) değişmez (K570, K574).
- Genel `~/.claude/CLAUDE.md`'deki "ilk compaction'da yeni oturum öner" kuralının Lead istisnası: Claude kurulum
  dosyası, ayrı oturumda (K573).
- Lead oturum başlığı kuralı (`<project> | Lead • <topic>`, `skills/dispatch/SKILL.md:56-62`) değişmez (K583).
- Sürüm artışı, `data-version` ve CHANGELOG maddesi: bekleyen sürüm kartına (STATUS §19.5) eklenir.
- `rejected` / `escalated` kartın oturumunu otomatik arşivlemek: Lead kullanıcıya sorar, bugünkü gibi.
- PR incelemesindeki (`/delixcrew:review`) bulgular: zaten `max_review_rounds` ile sınırlı ve kartın kapsamı dışındaki
  her bulgu intake'e gidiyor (K415, K419); REQ-8 yalnız spec ve kart yazımı aşamasında.

## 3. Requirements (testable)

### Requirement: REQ-1 Lead kaydı ve adım başı kontrol
Yeni `scripts/lead.py`, ana checkout'taki `docs/delix/STATE.json`'un üst düzey `lead` alanını okur ve yazar.
`/delixcrew:dispatch`, `/delixcrew:review` ve `/delixcrew:close` her çalışmada önce `get_session("self")` ile kendi
oturum kimliğini ve başlığını alır ve `lead.py check` çalıştırır; çıkış 0 değilse skill hiçbir dosya yazmadan durur ve
aracın stderr satırını kullanıcıya aynen gösterir (K571, K577). `lead` yazımı, adımın bir sonraki STATE kayıt
commit'ine girer (bugünkü kayıt commit'leri gibi).
#### Scenario: İlk kayıt
- WHEN ana checkout'ta, `STATE.json`'da `lead` yok ya da `null` ve `lead.py check --session local_<uuid> --title "<t>"`
- THEN `lead` = `{"session": "<id>", "title": "<t>", "since": "<ISO-8601 Z>"}` yazılır, stdout `registered`, çıkış 0
#### Scenario: Aynı oturum
- WHEN `lead.session` çağıranın kimliğiyle aynı
- THEN dosya değişmez (bayt bayt), stdout `ok`, çıkış 0
#### Scenario: Başka oturum
- WHEN `lead.session` farklı
- THEN dosya değişmez, çıkış 3, stderr tek satır: kayıtlı Lead'in başlığı, kimliği, `since` ve
  `/delixcrew:lead takeover` yolu
#### Scenario: Ana checkout dışında
- WHEN çalışma dizini bağlı bir worktree (`git rev-parse --git-dir` ≠ `git rev-parse --git-common-dir`) ya da git
  deposu değil
- THEN dosya yazılmaz, çıkış 5, stderr "the lead runs in the main checkout: <yol>" (K586)
#### Scenario: Geçersiz girdi
- WHEN `--session` `^[A-Za-z0-9_-]{1,80}$`'a uymuyor ya da `--title` satır sonu / denetim karakteri içeriyor ya da
  120 karakterden uzun; ya da `STATE.json` yok / okunamıyor / geçersiz JSON
- THEN dosya değişmez, çıkış 2 (fail closed)
#### Scenario: Terminal
- WHEN `get_session` aracı yok (terminal)
- THEN skill kontrolü atlar ve çıktısına `Lead check: skipped (terminal)` satırını yazar (K575)

### Requirement: REQ-2 Devir (takeover)
Yeni `/delixcrew:lead` skill'i: argümansız kayıtlı Lead'i gösterir (`lead.py show`); `takeover` çağıran oturumu Lead
yapar (`lead.py takeover`). Devir varsayılan olarak yalnız açık kart oturumu yokken olur (K573, K580); kayıtlı Lead
kaybolduysa (silindi, geri açılamıyor) kullanıcının açık kartları adıyla onayladığı zorunlu devir vardır (K589).
#### Scenario: Sessiz anda devir
- WHEN hiçbir kartın `status`'u `in_progress`, `in_review` ya da `fixing` değil ve `takeover --session <yeni>`
- THEN `lead` yeni oturumla yazılır, stdout eski Lead'in başlığı ve kimliği, çıkış 0; skill kullanıcıya eski Lead'i
  sabitlemesini kaldırıp kendisinin arşivleyeceğini söyler
#### Scenario: Açık kart varken
- WHEN en az bir kart `in_progress` / `in_review` / `fixing` ve `--force` yok
- THEN dosya değişmez, çıkış 4, stderr o kartların kimliklerini sayar
#### Scenario: Zorunlu devir
- WHEN kullanıcı sohbette açık kartları adıyla sayarak "evet" der ve skill `takeover --force --confirm T081,T082`
  çalıştırır; `--confirm` kümesi açık kartların kümesine tam eşit
- THEN `lead` yazılır, çıkış 0, stdout bu kartların bitiş notlarının eski Lead'e gideceğini söyler; Lead bu kartların
  durumunu `/delixcrew:status` ile izler
#### Scenario: Zorunlu devirde eksik onay
- WHEN `--force` var ama `--confirm` kümesi açık kartlarla eşit değil
- THEN dosya değişmez, çıkış 4, stderr gerçek açık kart listesi

### Requirement: REQ-3 Kart oturumunun bildirimi ve düzeltme turu
Uygulayıcının son mesajının **ilk satırı** `DELIX T<nnn> <STATUS> PR #<n>` olur (`<STATUS>` raporun durum tokeni:
`DONE`, `DONE_WITH_CONCERNS`, `BLOCKED`, `NEEDS_CONTEXT`; PR yoksa `PR none`) (`skills/implement/SKILL.md:71`).
Uygulamanın Lead'e taşıdığı not yalnız uyandırır: Lead durumu ve PR'ı `.delix/report.md` ve `gh pr view`'den alır,
notun metninden değil (K581). Kartın `session_id`'si `start_session` sonucundan; kullanıcının tek tıkla başlattığı
kart oturumunda ilk notta `list_sessions {"linked": true}` içinde başlığı `<project> | T<nnn> ` ile başlayan **tek**
satırdan gelir; tek satır yoksa `null` kalır (K590). Düzeltme turu `session_id` varsa ona, yoksa bugünkü review §3
yoluyla gider (`skills/review/SKILL.md:63`).
#### Scenario: Bitiş notu
- WHEN Lead'in açtığı kart oturumu turunu bitirir ve Lead bildirimle uyanır
- THEN Lead `.delix/report.md`'yi okur; `**PR:**` doluysa `in_review` ve `pr` yazar (bugünkü dispatch §5), sonra
  `/delixcrew:review`
#### Scenario: Tek tıkla başlatılan oturum
- WHEN kartın `session_id`'si `null` ve linked listede başlığı `<project> | T<nnn> ` ile başlayan tek oturum var
- THEN Lead `session_id`'yi yazar (ve kart `open` ise `in_progress`)
#### Scenario: Oturum arşivlenmiş
- WHEN düzeltme gönderilecek kartın oturumu arşivlenmiş (ör. 7 gün hareketsizlik)
- THEN Lead önce `unarchive_session` dener, sonra mesajı gönderir; olmazsa kullanıcıya söyler ve bugünkü yeniden
  dispatch yolunu önerir

### Requirement: REQ-4 Kapı 2'de arşiv
Kapı 2 ekranı birleştirme komutunun altında arşivlenecek oturumu adıyla söyler: "Birleştirdiğini söylediğinde
`<oturum başlığı>` oturumunu arşivleyeceğim" (K570). Kart `accepted` yazıldıktan sonra (MERGED ve birleşen head =
son qa SHA'sı, bugünkü kural `skills/review/SKILL.md:83-90`) Lead `archive_session(session_id, reason: "delix
T<nnn> merged <sha7>")` çağırır ve kartın `archived_at`'ini yazar.
#### Scenario: Birleşti, arşivlendi
- WHEN kullanıcı birleştirdiğini söyler, `gh pr view` `MERGED` ve head eşleşir, `session_id` dolu
- THEN aynı STATE yazımında `merged` ve `accepted`; arşiv aracı başarılıysa `archived_at` = `<ISO-8601 Z>`
#### Scenario: Oturum kimliği yok
- WHEN `session_id` `null`
- THEN arşiv çağrılmaz, `archived_at` `null` kalır, Lead kullanıcıya tek satırla "oturumu sen arşivle" der
#### Scenario: Arşiv reddedildi
- WHEN araç oturumu arşivlemez (çalışıyor, ekranda açık, kaydedilmemiş değişiklik)
- THEN `archived_at` `null` kalır; Lead aracın gerekçesini tek satırda kullanıcıya söyler, yeniden denemez
#### Scenario: İncelenmemiş head birleşti
- WHEN birleşen head son qa SHA'sından farklı (`escalated`)
- THEN arşiv yapılmaz

### Requirement: REQ-5 Sıradaki kartı açma
Dispatch'te kullanıcı sohbette dalgaların sırayla açılmasını onaylarsa Lead bunu
`lead.auto_open` = `{"waves": [<dalga no>, …], "session": "<Lead kimliği>", "at": "<ISO-8601 Z>"}` olarak yazar (K572,
K582). Dalga numarası `STATE.json.waves[]` öğesinin `wave` alanı; liste biçimli dalgada 1'den başlayan sıra (K591).
`accepted` yazan her kapı 2 STATE yazımından sonra (`escalated` kart açmaz; T095), arşiv sonucundan bağımsız, Lead şu
kuralla bakar: **boş yer** = `in_progress`,
`in_review`, `fixing` kart sayısı < `delix.json.max_parallel`; **uygun kart** = `open`, dalgası `auto_open.waves`'te
ve önceki bütün dalgaların bütün kartları `accepted`; dalga ve kart kimliği sırasıyla ilk uygun kart açılır.
#### Scenario: Tier 1–2 kart
- WHEN boş yer ve uygun kart var, kart Tier 1–2 ve `auto_open.session` Lead'in kendi kimliği
- THEN `start_session` (`initiation: user_asked`, `use_worktree: true`, `context: fresh`) ve bugünkü dispatch kaydı
  (`STATE` → `in_progress`, implementer kaydı, `session_id`)
#### Scenario: Tier 3 ya da uygulama reddi
- WHEN kart Tier 3, ya da `start_session` reddedilir, ya da `auto_open.session` Lead'in kimliği değil
- THEN tek tıklık öneri kartı (`initiation: own_initiative`); `session_id` REQ-3'teki gibi ilk notta
#### Scenario: Önceki dalgada bitmemiş kart
- WHEN önceki bir dalgada `accepted` olmayan kart var (`rejected`, `escalated`, açık)
- THEN kart açılmaz; Lead kullanıcıya tek satırla hangi kartın beklettiğini söyler

### Requirement: REQ-6 Lead'in sabitlenmesi ve kapanış satırı
`lead.py` `registered` ya da başarılı `takeover` döndürdüğünde, hangi skill çalıştırdıysa, skill Lead'i
`set_pinned("self", true)` ile sabitler. Uygulama belgesine göre sabitlenmiş oturum otomatik arşivlemenin dışında
kalır (K574). `/delixcrew:close` son satırı: "Lead oturumu açık kalır; proje bittiyse sabitlemeyi kaldırıp sen
arşivle." Lead kendini arşivlemez.
#### Scenario: Devirde sabitleme
- WHEN `takeover` çıkış 0
- THEN skill `set_pinned("self", true)` çağırır
#### Scenario: Kendini arşivlemez
- WHEN close biter
- THEN `archive_session("self")` çağrılmaz; çıktı yukarıdaki satırı içerir

### Requirement: REQ-7 Durum ekranında Lead
`/delixcrew:status` (`scripts/board.py`) "## Leads" bölümünün başına `STATE.json.lead`'den tek satır ekler:
`Lead: <title> · <session> · since <since>`, kayıt yoksa `Lead: not registered`. `derive()` çıktısındaki `leads`
satırlarından ana checkout olmayan, `stale` olmayan ve `open` > 0 olanlar varsa altına uyarı satırı gelir (K578,
K593).
#### Scenario: Tek Lead
- WHEN `lead` kayıtlı ve ana checkout dışında açık kartlı, bayat olmayan lead satırı yok
- THEN Lead satırı var, uyarı yok
#### Scenario: Başka checkout'ta lead
- WHEN ana checkout dışında `stale` olmayan ve `open` > 0 olan n ≥ 1 lead satırı var
- THEN `⚠ <n> lead checkout(s) other than the main checkout carry open cards; the registered lead is <title>`
#### Scenario: Kayıtlı Lead yok
- WHEN `lead` kayıtlı değil ve uyarı koşulu sağlanıyor
- THEN uyarı satırı `; no lead is registered` ile biter (K599)
#### Scenario: Kaçış
- WHEN `title` `|`, satır sonu ya da backtick içeriyor
- THEN başlık `git_sections`'taki `code()` (backtick siler) ve `cell()` (`|` ve satır sonu) ile yazılır; tablo bozulmaz

### Requirement: REQ-8 Mimari ve güvenlik eklemeleri kullanıcı onayıyla, sınırlı döngü
Grill'den sonra spec incelemesi (architect job A, Tier 3'te spec düzeyinde security) ve kart yazımı (architect job B)
her bulguyu `fix` ya da `add` diye işaretler. `fix`: yeni davranış getirmeyen düzeltme (çelişki, yanlış satır, eksik
test, tanımı eksik kalmış onaylı karar). `add`: yeni özellik, komut, kısıt, güvenlik önlemi ya da kapsam değişikliği.
Lead `fix`'leri kendisi işler ve raporda her birini tek satırla sayar; `add`'leri spec'e yazmadan önce tek bir onay
paketiyle kullanıcıya sunar (K594, K595). Kapı 1, her `add` kararlanmadan istenmez.
Onay paketindeki her madde dört satırdır, teknik kısaltmasız:
- **Ne değişir:** bir cümle.
- **Örnek:** somut bir kullanım ya da sorun senaryosu ("Lead'i kapatmadan başka bir pencereden dispatch çalıştırırsan …").
- **Eklemezsek:** ne olur.
- **Önerim:** evet / hayır / sonra, tek gerekçeyle.
Kullanıcı her maddeye `evet`, `hayır` ya da `sonra` der (`öneri` = hepsinde önerimi uygula).
#### Scenario: Ekleme onaylandı
- WHEN kullanıcı bir `add` maddesine `evet` der
- THEN madde spec'e girer ve kararı `K<n> (kullanıcı)` olarak yazılır
#### Scenario: Ekleme reddedildi ya da ertelendi
- WHEN kullanıcı `hayır` ya da `sonra` der
- THEN madde spec'e girmez; "Out of scope"a bir satır yazılır, `sonra` ise (`docs/delix/intake.json` varsa) intake
  maddesi açılır; aynı spec içinde yeniden önerilmez
#### Scenario: Döngü sınırı
- WHEN kullanıcı onay paketini kararladı
- THEN otomatik yeniden inceleme yapılmaz; yeniden inceleme yalnız kullanıcı isterse ve spec başına en çok bir kez;
  o turdaki yeni `add`'ler yalnız P0 ise pakete girer, gerisi doğrudan `sonra` (intake) olur (K596)
#### Scenario: Kart yazımında ekleme
- WHEN architect job B onaylı spec'te olmayan bir davranışı karta koymayı önerir
- THEN aynı paketle dispatch'ten önce sorulur; onaysız ekleme karta girmez

## 4. Interface contracts
| Kind | Name | Signature / shape | Consumer |
|---|---|---|---|
| CLI | `scripts/lead.py check --session <id> --title <t> [--state <path>]` | çıkış 0 `registered`/`ok`, 2 geçersiz, 3 başka Lead, 5 ana checkout değil | dispatch, review, close |
| CLI | `scripts/lead.py show [--state <path>]` | stdout `lead` JSON ya da `none`; çıkış 0 / 2 / 5 | `/delixcrew:lead` |
| CLI | `scripts/lead.py takeover --session <id> --title <t> [--force --confirm <T,…>] [--state <path>]` | çıkış 0 / 2 / 4 / 5 | `/delixcrew:lead takeover` |
| STATE | `lead` | `null` \| `{"session", "title", "since", "auto_open"?}` | lead.py, board.py, dispatch, review |
| STATE | `cards.<T>.session_id`, `cards.<T>.archived_at` | `"<session id>"\|null`, `"<ISO-8601 Z>"\|null` | dispatch, review |
| message | uygulayıcının son mesajı, 1. satır | `DELIX T<nnn> <STATUS> PR #<n>` \| `… PR none` | Lead (yalnız uyandırma) |
| skill | `/delixcrew:lead [takeover [--force]]` | yeni komut | kullanıcı |
| agent output | architect job A/B, spec düzeyi security | `[P0\|P1\|P2] [fix\|add] <finding> · <spec line> · <suggestion>` | Lead (REQ-8) |
| skill text | spec §3, dispatch (job B sonrası) | onay paketi: Ne değişir / Örnek / Eklemezsek / Önerim | kullanıcı |

`STATE.json` yolu: `git rev-parse --show-toplevel` + `docs/delix/STATE.json` (ana checkout'ta); `--state` yalnız
testler için ve onunla da çıkış 5 kontrolü çalışma dizinine uygulanır. Yazım: dosyanın tamamı okunur, yalnız `lead`
anahtarı değişir, `json.dumps(data, indent=2) + "\n"` (varsayılan `ensure_ascii`) geçici dosyaya yazılıp `os.replace`
edilir. Bu biçim bugünkü `STATE.json`'u bayt bayt yeniden üretir (ölçüldü: main `505928d`, `ensure_ascii=True`
gidiş-dönüş aynı, `False` farklı; dosya yalnız ASCII) (K592). Python 3.9 uyumlu.

## 5. Data and migration
`STATE.json` üst düzey `lead` (yoksa `null` sayılır), kartlarda `session_id` ve `archived_at` (yoksa `null`). Göç yok:
eski kayıtlar dokunulmadan kalır; `templates/STATE.json` üç alanı `null` ile taşır. `agents` kayıt biçimleri değişmez
(`tests/ledger_tests.sh` bu metinleri sabitler, K579).

## 6. Security note
- Korunan yol yok: `scripts/lead.py` yeni ve `delix.json.protected_paths`'te değil; `board.py` ve skill'ler de değil.
  Tier 2.
- Girdi: oturum kimliği ve başlığı uygulamadan (`get_session`) gelir; `lead.py` regex ve uzunlukla doğrular, geçersizde
  yazmaz (fail closed). Başlık board'da `code()` + `cell()` ile basılır. `--confirm` yalnız `T[0-9]{3}` öğeleri.
- Onay: arşiv yalnız kapı 2'de oturumu adıyla anan ekrandan sonra kullanıcının sohbetteki "birleştirdim" cevabıyla
  (K570); otomatik oturum açma yalnız aynı Lead oturumunun sohbette aldığı ve `auto_open.session` ile bağlı onayla,
  Tier 3 asla (K582); zorunlu devir yalnız kullanıcının açık kartları adıyla sayan "evet"iyle (K589). Bir dalın
  değiştirdiği `STATE.json` onay sayılmaz: Lead `STATE`'i yalnız ana checkout'tan okur (K586).
- `archive_session` geri alınabilir (`unarchive_session`); worktree'yi temizler, `.delix/` dosyaları gider: Lead
  raporu arşivden önce zaten okumuştur (REQ-3).

## 7. Acceptance criteria (DoD)
- [ ] Her REQ için geçen test: `lead.py` için yeni `tests/lead_tests.sh` (REQ-1, REQ-2: kayıt, aynı, başka, ana
      checkout dışı, geçersiz, devir, açık kart, zorunlu devir ve eksik onay; yazımdan sonra fikstürle farkın yalnız
      `lead` satırları olması); board için `tests/board_tests.sh`'e yeni durumlar (REQ-7); skill metinleri için yeni
      grep testleri (REQ-3–REQ-6, REQ-8: `fix|add` etiketi architect ve security tanımlarında, onay paketinin dört
      satırı ve döngü sınırı spec ve dispatch skill'lerinde); `bash tests/site_tests.sh` geçer.
- [ ] Tier 2: `qa` ACCEPT, `security` CLEAN.
- [ ] README (Flow, Files, Known limits: terminal satırı) ve dört site sayfası yeni komutla (CLAUDE.md kuralı).
- [ ] Gerçek kanal (ilk kullanımda lead ölçer, sonuç STATUS'a): M1 kapı 2 cevabından sonraki turda `start_session`
      `user_asked` kabul ediliyor mu; M2 `archive_session` sonrası kartın transkript dosyası
      (`~/.claude/projects/…/<session>.jsonl`) duruyor mu (close metrikleri ona bakar) ve yerel dal kalıyor mu
      (`delete_branch` eylemi); M3 sabitlenmiş Lead'in otomatik arşivden muafiyeti: yalnız uygulama belgesi, canlı
      ölçüm yok (7 gün).
- [ ] "How I tested" PR gövdesinde.

## 8. Open questions
- (yok; M1–M3 ölçümdür, kararı değiştirmezler: M1 olumsuzsa REQ-5'in öneri kartı yolu zaten var.)

## 9. Decisions
- **K570** (kullanıcı, geri alınır) Arşiv onayı kapı 2'ye bağlı: kapı 2 ekranı oturumu adıyla anar; Lead birleşmeyi
  doğrulayınca arşivler ve kaydeder. `auto_archive_on_pr_close` kapalı kalır.
- **K571** (kullanıcı, geri alınır) Tek Lead skill düzeyinde: adım başı kontrol + durum ekranında uyarı; hook yok.
- **K572** (kullanıcı, geri alınır) Dalga onayıyla Tier 1–2 kartları Lead açar; Tier 3 ve uygulama reddi tek tıklık
  kart.
- **K573** (kullanıcı, geri alınır) Lead compaction'da aynı oturumda kalır; devir yalnız kullanıcı isteyince, açık kart
  oturumu yokken.
- **K574** (kullanıcı, geri alınır) Lead kendini sabitler; otomatik arşiv muafiyeti uygulama belgesinden
  (`set_pinned`: "kept out of automatic archiving"), canlı ölçülmedi.
- **K575** (kullanıcı, geri alınır) Yeni davranış yalnız masaüstünde; terminal akışı aynen, README'de sınır satırı.
- **K576** (lead, geri alınır) Spec harfi I, dosya `docs/delix/specs/I-single-lead.md`.
- **K577** (lead, geri alınır) Kontrol deterministik bir betikte (`lead.py`), skill metninde STATE okuma yorumuna
  bırakılmaz: test edilebilir (AX), çıkış kodları sabit.
- **K578** (lead, geri alınır) Başka checkout uyarısı `derive()`'ın mevcut `leads` çıktısından, render'da hesaplanır;
  `derive()` ve parite fikstürü değişmez, panel ikizi gerekmez.
- **K579** (lead, geri alınır) Oturum kimliği ve arşiv zamanı kart düzeyinde iki düz alan; `agents` kayıt biçimi
  değişmez (mevcut testler o metni sabitler).
- **K580** (lead, geri alınır) Devir için "sessiz an" = hiçbir kart `in_progress` / `in_review` / `fixing` değil:
  o oturumların bildirimleri eski Lead'e gider.
- **K581** (lead, geri alınır) Not yalnız uyandırır; gerçek durum `.delix/report.md` ve `gh`'den. Not metnine güvenilmez
  ve ilk 400 karakterini özet kutusu doldurabilir.
- **K582** (lead, geri alınır) Dalga onayı `lead.auto_open`'da Lead'in kimliğiyle; başka oturum (devirden sonra yeni
  Lead) onu kullanamaz, yeniden sorar.
- **K583** (lead, geri alınır) Başlık kuralı değişmez.
- **K584** (lead, geri alınır) Devir için yeni `/delixcrew:lead` komutu; README ve site aynı kartta (CLAUDE.md kuralı).
- **K585** (lead, geri alınır) Kapsam M, Tier 2; kartları ve dalgaları architect job B yazar.
- **K586** (`add`, kullanıcı, 2026-12-02 "öneri", geri alınır; architect P1-1) Lead ana checkout'ta çalışır; `lead.py` bağlı worktree'de çıkış 5.
  Worktree'deki ikinci lead'i (T032, `claude/spec-c-board` kayıtları) aynı kayıt üzerinden yakalar; bedel: lead
  worktree'de spec yazamaz, ama dispatch/review/close ana checkout'ta.
- **K587** (`add`, kullanıcı, 2026-12-02 "öneri", geri alınır; architect P1-2) `/delixcrew:verify` kontrol edilmez: K43 tek oturum modunda verify
  kullanıcının iş oturumunda koşar ve `STATE.json` yokken onu kendisi yaratır.
- **K588** (`add`, kullanıcı, 2026-12-02 "öneri", geri alınır; architect P1-2) `/delixcrew:start` ve `/delixcrew:spec` kontrol edilmez: oturum
  açmaz, inceleme yapmaz; ilk kontrol dispatch'te.
- **K589** (`add`, kullanıcı, 2026-12-02 "öneri", geri alınır; architect P1-3) Zorunlu devir `--force --confirm <açık kartlar>`; küme tam eşit
  olmalı; sohbetteki "evet" olmadan skill çalıştırmaz. Sabitleme her `registered` ve devirde.
- **K590** (lead, geri alınır; architect P1-4) `session_id` kaynağı: `start_session` sonucu ya da linked listede
  başlıktan tek eşleşme; yoksa `null`, arşiv yok, kullanıcıya tek satır.
- **K591** (lead, geri alınır; architect P1-5) Boş yer, uygun kart ve dalga numarası tanımları REQ-5'te; kontrol her
  kapı 2 yazımından sonra, arşiv sonucundan bağımsız.
- **K592** (lead, ölçüm; architect P1-6) STATE yazımı varsayılan `ensure_ascii` ile; bugünkü dosyayı bayt bayt üretir.
- **K593** (lead, geri alınır; architect P2-7) Uyarı yalnız ölçtüğünü söyler (ana checkout dışı, bayat olmayan, açık
  kartlı lead satırı); kaçış `code()` + `cell()`.
- **K594** (lead, geri alınır) Bakımcının ek isteği (2026-12-02: "grill ya da sonrasında architect ile eklenecek
  özellikler ya da güvenlik önlemleri insan dilinde detay ve use case ile açıklanıp onayım alınmalı; sonsuz döngüye
  girmemeli; gerekiyorsa bu plana dahil et ya da ayrı oturum aç") bu spec'e REQ-8 olarak girer: aynı lead davranışı,
  aynı skill dosyaları (spec, dispatch), ayrı oturum bağlamı yeniden kurmak zorunda kalırdı.
- **K595** (lead, geri alınır) `fix`/`add` ayrımını bulguyu yazan ajan etiketler, Lead kaynakta doğrular; Lead bir
  `fix`'i `add` sayabilir, tersini yapamaz (şüphede onaya sunulur).
- **K596** (kullanıcı, 2026-12-02 "öneri", geri alınır) Döngü sınırı: spec başına bir otomatik inceleme + kullanıcı isterse bir yeniden
  inceleme; ikinci turun P0 dışı `add`'leri doğrudan `sonra`.
- **K597** (lead, geri alınır) REQ-8 PR incelemesini kapsamaz: orada tur sınırı ve intake yolu zaten var.
- **K598** (lead, geri alınır) Kartlar T085–T089, dalgalar 50–51. Dispatch sırasında (2026-12-02) aynı klasörde
  başka lead oturumları T078 (dalga 45, sürüm kartı) ve T079 (dalga 46, I049) kartlarını yazdı; architect numarayı
  `STATE.json`'dan aldığı için görmemişti. T080–T084 ve dalga 47–49 o işlere boşluk; REQ-1'in çözdüğü sorunun canlı örneği.
- **K599** (`add`, kullanıcı, 2026-12-02 "öneri", geri alınır; architect job B A1) Kayıtlı Lead yokken REQ-7 uyarısı
  `no lead is registered` ile biter; yoksa var olmayan bir başlığı anardı.

## 10. Kapanış notu (drift kontrolü, 2026-12-03, main `07985f4`)
§1–§9 kapı 1'de onaylandığı gibi kalır. REQ-1, REQ-4, REQ-6 ve REQ-7 uygulandı; REQ-2, REQ-3, REQ-5 ve REQ-8'in kalan
boşlukları intake'te: `I.close.1`–`I.close.7` (I058–I064).
- §6 "worktree'yi temizler": ölçüm M2 tersini gösterdi. Arşivden sonra worktree dizini kalır ve uygulama onu yeni bir
  oturuma verebilir; yerel dal, uzak dal ve transkript de kalır.
- §7 M1 ölçüldü (kabul edildi), M3 ölçülmedi.
