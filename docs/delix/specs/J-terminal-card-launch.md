# SPEC — Spec J: Terminal ve IDE'de kart oturumunu lead başlatır, izler; worktree başına tek oturum

> Size: **M** · Tier: 2 · Date: 2026-12-18 · Status: **approved (gate 1, 2026-12-18)** (rev 7)
> rev 7 (2026-12-18, T097 review tur 3): security Low (depo dışı notta, K418) tur sınırında kabul edildi; düzeltme dalga 59'dan sonra (K723).
> rev 6 (2026-12-18, T097 review tur 2): security Low (geri okumada FIFO) kullanıcı kararıyla kartta düzeltilir (K721).
> rev 5 (2026-12-18, T098 review tur 1): security Low (düzeltme turu istem dosyası) kullanıcı kararıyla kartta düzeltilir (K720).
> rev 4 (2026-12-18, T097 review tur 1): security Low (sert bağ log yolunda) kullanıcı kararıyla kartta düzeltilir (K717).
> rev 3 (2026-12-18, dispatch): architect job B `add` (kilit ve log `O_NOFOLLOW`, log 0600, özet değerleri izin
> listesi) kullanıcı onay paketinde onayladı (K710). Dispatch kararları K710–K729 aralığında.
> rev 2 (2026-12-18): architect job A FIX (P1×4, P2×3), yedisi kaynakta doğrulandı. P1 `fix` üçü işlendi (REQ-6,
> REQ-7, K706, K707); P1 `add` (`CLAUDE_CONFIG_DIR`) kullanıcı onayladı (K708); P2'lerin çelişki olanları işlendi (REQ-1
> örneği, REQ-2 `lsof`, REQ-4 tam sayı, REQ-8 eksik yerler, DoD'de grup öldürme), kalanı §8'de.
> Source: intake I073 (`accept`, kullanıcı, 2026-12-18; ref `lead.2026-12-18.2`): IDE eklentisinde çalışan bir lead
> oturumunun raporu. Grill kararları K690–K695 (kullanıcı), lead kararları K696–K707, K708 (kullanıcı, onay paketi). K aralığı K690–K709 (K672–K689
> aynı gün başka bir lead oturumunda). Satır numaraları main `1e7bf12`'ye göredir. Önceki spec:
> [`I-single-lead.md`](I-single-lead.md).

## 1. Goal
`start_session` aracı olmayan yüzeylerde (terminal, IDE eklentisi) dispatch adım 4 kullanıcıya bir `claude -p`
komutu veriyor (`skills/dispatch/SKILL.md:90-99`). Komut bitene kadar hiçbir şey basmıyor, lead kartın bittiğini
kullanıcıdan öğreniyor, aynı worktree'de ikinci bir implementer'ı engelleyen bir şey yok (raporda aynı Tier 2 kart
üç kez başlatıldı). Lead'in kabuğu kart worktree'sine `cd` edince (`:96`, `:103-104`; `skills/review/SKILL.md:76`)
gate'ler onu implementer sayıyor: `docs/delix` yazımı ve main push'u reddediliyor (main@1e7bf12'de yeniden üretildi).
Spec J yeni bir başlatıcı betik (`scripts/run_card.py`) getirir: lead sohbetteki evet'ten sonra Tier 1–2 kartı arka
planda kendisi başlatır, bitişte uyanır ve maliyet, tur, süreyi okur; aynı worktree'de ikinci başlatma reddedilir;
skill'ler lead'e üst düzeyde `cd` yaptırmaz. Başarı: terminal yolunda bir kartın başladığı (log yolu) ve bittiği
(özet satırı) lead'e görünür; ikinci başlatma çıkış 3 alır; dispatch ve review metninde üst düzey `cd <worktree> &&`
kalmaz.

## 2. Out of scope
- Rolü oturum kimliğinden almak (raporun 4. önerisi) ve hook'ta kilit (2. öneri: SessionStart, pid dosyası):
  `write_gate.py`, `bash_gate.py`, `common.py`, `hooks/hooks.json` değişmez (K701, K702, K571).
- Ret mesajına "lead isen ana checkout'a dön" ipucu (K691).
- `docs/delix/delix.json` `protected_paths` değişikliği (K692).
- Terminalde `lead.auto_open`: her dalga sohbette ayrıca sorulur (K700).
- Masaüstü yolu (`start_session`, Spec I REQ-3/REQ-5): değişmez.
- İlerleme ekranı: log yolu ve özet satırı dışında gösterge yok; `/delixcrew:status` ve delix-board başlatıcıyı okumaz.
- Windows: `fcntl` yoksa betik çıkış 2 ile durur.
- I010'un kararı: needs-info kalır (K704).
- Model ve effort bayrakları; sürüm artışı, `data-version` ve CHANGELOG maddesi (bekleyen sürüm kartına).

## 3. Requirements (testable)
### Requirement: REQ-1 Başlatıcı kartı worktree'de çalıştırır, çağıranın dizini değişmez
The system SHALL `scripts/run_card.py` ile tek bir kart oturumunu verilen bağlı worktree'de başlatmak: child'ın
cwd'si worktree olur, betik kendi dizinini değiştirmez (§4).
#### Scenario: cwd
- WHEN lead ana checkout'tan `run_card.py <worktree> T001 <prompt> --max-budget-usd 1` çalıştırır
- THEN stub `claude`'un `pwd -P` çıktısı worktree'dir; çağıran kabuğun `pwd -P`'si önceki gibidir
#### Scenario: ana checkout reddedilir
- WHEN `<worktree>` ana checkout'un kendisidir (`--git-dir` = `--git-common-dir`) ya da git deposu değildir
- THEN çıkış 2, stub çağrılmaz

### Requirement: REQ-2 Worktree başına tek kart oturumu
The system SHALL kilit alınmadan child başlatmamak; kilit child yaşadıkça tutulur (K697).
#### Scenario: ikinci başlatma
- WHEN ilk çağrının child'ı sürerken aynı worktree için ikinci çağrı gelir
- THEN ikinci çağrı çıkış 3 ile ve stderr'de kilit yolunu ve `lsof <kilit>`'i anarak biter; stub toplam 1 kez
  çağrılmıştır
#### Scenario: kilit bırakılır
- WHEN ilk child biter, ya da betik ve child pid'leri ayrı ayrı `kill -9` ile ölür
- THEN sonraki çağrı başlar
#### Scenario: yalnız betik ölür
- WHEN yalnız betik `kill -9` ile ölür, child sürer
- THEN yeni çağrı çıkış 3 alır (child kilidi tutar)

### Requirement: REQ-3 Log ve özet
The system SHALL child'ın stream-json çıktısını worktree'nin git dizinine yazmak, başlarken log yolunu, bitişte
özet satırını basmak (K693).
#### Scenario: başarı
- WHEN stub bir `{"type":"result",…}` satırı yazıp 0 ile çıkar
- THEN stdout `log: <yol>`, `pid: <n>` ve `result: success cost_usd=… turns=… duration_ms=… session=…` taşır;
  çıkış 0; log `git rev-parse --git-path delix-run.jsonl` yolundadır; worktree'de `git status --porcelain` boştur
#### Scenario: başarısız child
- WHEN stub sıfır olmayan kodla çıkar ya da log'da `result` satırı yoktur
- THEN çıkış 5; varsa result satırının özeti (ör. `error_max_budget_usd`), yoksa `result: missing` basılır

### Requirement: REQ-4 Yalnız Tier 1–2
The system SHALL kartın tier'ını ana checkout'taki `docs/delix/STATE.json`'dan okumak ve yalnız tam sayı 1 ya da 2
ise başlatmak (K699).
#### Scenario: Tier 3 ya da bilinmeyen kart
- WHEN `cards.<T>.tier` 3'tür, tam sayı değildir (`"2"`), yoktur, kart yoktur ya da STATE okunamaz
- THEN çıkış 4, ret mesajı eksik ya da geçersiz alanı anar, stub çağrılmaz

### Requirement: REQ-5 Lead'in oturum değişkenleri child'a geçmez
The system SHALL child ortamından adı `CLAUDE` ile başlayan her değişkeni, `CLAUDE_CONFIG_DIR` dışında, çıkarmak;
gerisini aynen geçirmek (K695, K708).
#### Scenario: ortam
- WHEN çağıranın ortamında `CLAUDECODE=1`, `CLAUDE_CODE_SESSION_ID=x`, `CLAUDE_CONFIG_DIR=/c` ve `KEEP_ME=1` vardır
- THEN stub'ın ortamında ilk ikisi yoktur, `CLAUDE_CONFIG_DIR=/c` ve `KEEP_ME=1` vardır

### Requirement: REQ-6 Dispatch terminal dalı
The system SHALL `skills/dispatch/SKILL.md` adım 4'ün terminal dalını şöyle tanımlamak (K690, K698, K700):
Tier 1–2 için lead dalganın kartlarını bu sohbetteki evet'ten sonra açar: worktree'yi
`git -C <main checkout> worktree add .claude/worktrees/delix-T<nnn> -b worktree-delix-T<nnn> <default_branch>` ile
kurar, `run_card.py`'yi Bash `run_in_background: true` ile başlatır, kaydı (`in_progress`, implementer kaydı
`session: "-p"`, `branch`) yazar; bitiş bildiriminde adım 5'e geçer. Metrikler (K707): her koşunun `cost_usd`'si
(tur 0 ve her fix round) `cards.<T>.cost_usd`'ye eklenir; `turns` ve `duration_ms` lead'in kullanıcıya mesajında
geçer; `cards.<T>.session_id` terminalde `null` kalır, `-p` oturum kimliği hiçbir STATE alanına yazılmaz. Çıkış
3'te kartı yeniden başlatmaz, kullanıcıya söyler; `in_progress` bir kartı kullanıcının sohbetteki evet'i olmadan
yeniden başlatmaz. Var olan worktree yeniden kullanılır, ikinci `worktree add` yapılmaz. Tier 3 bugünkü gibi
kullanıcının açtığı interaktif oturumdur. Fix round (`skills/review/SKILL.md:76-77`) aynı betikle, istem
`${TMPDIR}` altındaki bir dosyada; dalganın evet'i `max_review_rounds`'a kadar fix round'ları da kapsar
(masaüstünde review :72-75 gibi). Review kartı Tier 3'e çıkardıysa (`review:41-42`) betik çıkış 4 verir ve kart aynı
worktree'de kullanıcının açtığı interaktif oturuma geçer (K706). `dispatch:100-104` uyarısı bu dalla değişir.
#### Scenario: metin testi
- WHEN `tests/lead_flow_tests.sh` koşar
- THEN dispatch terminal dalı `run_card.py`, `run_in_background`, sohbetteki evet'i ve `session_id`'nin `null`
  kaldığını anar; review fix round dalı `run_card.py`'yi ve çıkış 4 yolunu anar

### Requirement: REQ-7 Lead kabuğunu taşımaz
The system SHALL dispatch ve review skill'lerinde lead'e worktree komutlarını `git -C <worktree>` ya da alt kabukla
`( cd <worktree> && … )` verdirmek; üst düzey `cd <worktree> &&` kalmaz (K691, K704).
#### Scenario: metin testi
- WHEN `tests/lead_flow_tests.sh` koşar
- THEN `skills/dispatch/SKILL.md` ve `skills/review/SKILL.md`'de `cwd = worktree`, ``run `cd` +`` ve
  `claude -p --worktree` geçmez; backtick içinde `cd ` ile başlayan ve `( … )` içinde olmayan komut yoktur

### Requirement: REQ-8 Doküman
The system SHALL README (EN ve TR), dört site sayfası ve `README.md:237-238` ağ paragrafını yeni yola göre yazmak:
K575 cümlesi (`README.md:441-443`) Tier 1–2'yi lead'in başlattığını, Tier 3'ü kullanıcının açtığını söyler; Known
limits şunları yazar: elle çalıştırılan `claude -p` kilidi atlar; `--max-budget-usd` ilk turu sınırlamaz (K694);
IDE'de bitişte uyanma ölçülmedi; `CLAUDE*` değişkenleri (`CLAUDE_CONFIG_DIR` dışında) child'a geçmez, sağlayıcı
ayarı ayar klasöründeki `settings.json`'un `env` bloğunda verilir. Yeni cümle `Lead check: skipped (terminal)`'ı korur (`tests/lead_skill_tests.sh:33`). Aynı
cümlenin site ikizleri (`site/usage.html:230`, `site/tr/usage.html:230`) ve `site/index.html:338` "Implementer
session" satırı (TR ikiziyle) güncellenir. README "Files it writes" (`README.md:217-229`, TR ikizi) kilit, log
(oturumun tam akışı) ve `${TMPDIR}` altındaki fix round istemi için satır alır.
#### Scenario: site ve metin testleri
- WHEN `bash tests/site_tests.sh` ve `tests/lead_flow_tests.sh` koşar
- THEN ikisi geçer; K575 cümlesinin yeni hali EN ve TR README'de vardır; eski "flow is as before" cümlesi iki
  README'de ve iki usage sayfasında (TR karşılığıyla) kalmamıştır

## 4. Interface contracts
| Kind | Name | Signature / shape | Consumer |
|---|---|---|---|
| CLI | `scripts/run_card.py` | `python3 <plugin root>/scripts/run_card.py <worktree> <card> <prompt-file> --max-budget-usd <usd> [--max-turns <n>] [--plugin-dir <dir>]`; `<card>` fullmatch `^T[0-9]{3,}$`; `--max-turns` varsayılan 60 | dispatch adım 4, review fix round |
| child | `claude` | `claude -p --permission-mode auto --max-turns <n> --max-budget-usd <usd> --output-format stream-json --verbose [--plugin-dir <dir>] "<prompt-file içeriği>"`; cwd = worktree; ortam = çağıranınki eksi `CLAUDE*` (`CLAUDE_CONFIG_DIR` kalır); stdout → log; stderr → betiğin stderr'i | — |
| file | kilit | `<git-dir>/delix-run.lock`; `fcntl.flock(LOCK_EX \| LOCK_NB)`; fd child'a geçer (`pass_fds`) | REQ-2 |
| file | log | `<git-dir>/delix-run.jsonl`, kilit alındıktan sonra sıfırlanır; `<git-dir>` = `git -C <worktree> rev-parse --path-format=absolute --git-dir` | lead, kullanıcı (`tail -f`) |
| stdout | satırlar | başta `log: <mutlak yol>`, `pid: <child pid>`; sonda `result: <subtype> cost_usd=<total_cost_usd> turns=<num_turns> duration_ms=<duration_ms> session=<session_id>` ya da `result: missing` | lead (bitiş bildirimi) |
| exit | kodlar | 0 başarı · 2 kullanım/ortam (argüman, kart kimliği, worktree, istem dosyası, `claude` PATH'te yok, `fcntl` yok) · 3 kilit tutuluyor · 4 tier reddi (Tier 1–2 dışı, kart yok, STATE okunamaz) · 5 child başarısız ya da result satırı yok | lead |

Denetim sırası: argümanlar ve worktree (2) → tier (4) → istem dosyası (2) → kilit (3) → child.
Ana checkout = `git -C <worktree> rev-parse --path-format=absolute --git-common-dir`'in üst dizini.

## 5. Data and migration
`STATE.json` biçimi değişmez: implementer kaydı bugünkü alanlarla, terminal kartında `session: "-p"`. Yeni dosyalar
yalnız worktree'nin git dizininde (kilit, log); worktree silinince giderler. Göç yok.

## 6. Security note
Korumalı yol yok (K692); Tier 2. Lead'in başlattığı komut, skill'in bugün kullanıcıya verdiği komutla aynı hakları
taşır (`--permission-mode auto`); masaüstündeki eşi K572. Tier reddi bir skill korumasıdır, güvenlik sınırı değildir:
lead ya da kullanıcı `claude`'u doğrudan da çalıştırabilir, kilit o zaman devrede değildir (README'ye yazılır). Child
ortamından `CLAUDE*` değişkenleri çıkar: auto mode'daki kart oturumu lead'in oturum kimliğini ve mesajlaşma
token'ını taşımaz (K695). Log oturumun tam akışını (araç çıktıları dahil) tutar: yerel git dizininde kalır, commit'e
ve push'a girmez. Kart kimliği yola girmeden önce regex ile doğrulanır; STATE yalnız okunur. Raporun 4. önerisi
(rol oturum kimliğinden) kapı 2'yi atlatma yolu açardı (K701). Genel güvenlik kapısı tetiklenmez: prod, sır,
dışarı açma yok.

## 7. Acceptance criteria (DoD)
- [ ] `tests/run_card_tests.sh` (PATH'te stub `claude`; REQ-1–REQ-5): ikinci çağrı çıkış 3 ve stub 1 kez; bitiş ve
      betik pid'i (`$!`) ile child pid'inin (`pid:` satırı) ayrı ayrı `kill -9`'u sonrası yeni çağrı başlar (süreç grubu
      öldürülmez: test her Stop gate'te koşar); yalnız betik ölünce çıkış 3; `pwd -P`; özet ve log yolu, `git status`
      temiz; başarısız stub ve result'suz log çıkış 5; Tier 3, eksik tier ve yok kart çıkış 4; ana checkout çıkış 2;
      `CLAUDE*` süzgeci.
- [ ] `tests/lead_flow_tests.sh` yeni durumları (REQ-6, REQ-7, REQ-8 K575 cümlesi); `bash tests/site_tests.sh` geçer.
- [ ] Tier 2: `qa` ACCEPT, `security` CLEAN.
- [ ] Ölçüldü (2026-12-18, Claude Code 2.1.334, masaüstü, bu Mac; iki koşu, toplam 0,69 USD): iç içe `claude -p`
      miras ortamla da `CLAUDE*` atılmış ortamla da başladı, ayrı `session_id` aldı, `permission_denials` boş; auto
      mode arka plan başlatmasına izin verdi; bitişte lead uyandı; `--max-budget-usd 0.07` ile ilk tur 0,35 ve 0,34 USD
      tuttu (`error_max_budget_usd`, 1 tur): sınır turdan sonra denetleniyor (K694).
- [ ] Ölçülmedi, ilk gerçek kullanımda lead ölçer ve STATUS'a yazar: M1 IDE eklentisi bitişte lead'i uyandırıyor mu;
      M2 düz terminal CLI'da aynısı; M3 lead oturumu kapanınca child ve kilit ne oluyor; M4 kart oturumunun başlattığı
      bir süreç `claude` bittikten sonra kilidi tutuyor mu (tutarsa çıkış 3, mesaj `lsof <kilit>`'i anar).
- [ ] "How I tested" PR gövdesinde.

## 8. Open questions
- M1–M4 ölçümdür. M1 olumsuzsa lead bitişi kullanıcının sonraki mesajında log ve özetten okur, karar değişmez.
- Architect P2'leri (kart yazımında job B uygular; öneri yanlarında):
  - Child çağıranın süreç grubunda kalır, `stdin=DEVNULL` (§4 child satırı).
  - `tests/run_card_tests.sh`, `command -v claude` stub'a çözülmezse başlamadan durur (gerçek, ücretli `claude`
    koşmasın).
  - Dispatch adım 1 (ve start'ın S yolu) her kart kaydına tam sayı `tier` yazar; yazmazsa betik çıkış 4 ile alanı
    anar (fail closed).

## 9. Decisions
- **K690** (kullanıcı, geri alınır) K575 terminal ve IDE için değişir: lead sohbetteki evet'ten sonra Tier 1–2
  kartları başlatıcıyla arka planda kendisi açar ve bitişte haber alır; Tier 3 kullanıcının açtığı interaktif
  oturumda kalır.
- **K691** (kullanıcı, geri alınır) Ret mesajına "lead isen ana checkout'a dön" ipucu eklenmez: aynı mesajı implementer
  da okur ve ipucu ona hook'ların kapalı olduğu dizini gösterir; sebep (lead'in `cd`'si) REQ-7 ile kalkar.
- **K692** (kullanıcı, geri alınır) `scripts/run_card.py` `protected_paths`'e girmez; spec Tier 2. Betik bir güvenlik
  sınırı değil; implementer'ın değişikliği ana checkout'a yalnız kapı 2'den ulaşır.
- **K693** (kullanıcı, geri alınır) Log ve kilit worktree'nin git dizininde: child onları yanlışlıkla silemez,
  `git status` temiz kalır, worktree ile birlikte gider; uzun yol başta basılır.
- **K694** (kullanıcı, ölçüm) Spec'ten önce prototip: sonuçlar §7'de. Söylenen tavan 0,15 USD'ydi, gerçekleşen 0,69 USD;
  `--max-budget-usd` ilk turu sınırlamıyor, README'ye girer.
- **K695** (kullanıcı, geri alınır) Child ortamından adı `CLAUDE` ile başlayan her değişken çıkar (masaüstünde 34
  değişken: oturum kimliği, mesajlaşma soketi ve token'ı dahil). Bedel: `CLAUDE_CODE_*` ile kurulan sağlayıcı ayarı
  child'a geçmez; ayar klasöründeki `settings.json` `env` bloğu yol. `CLAUDE_CONFIG_DIR` istisnası K708.
- **K696** (lead, geri alınır) Spec harfi J (G izlenmeyen bir taslak), dosya `docs/delix/specs/J-terminal-card-launch.md`.
- **K697** (lead, geri alınır) Kilit `fcntl.flock`: çekirdek her çıkışta bırakır, bayat kilit ve pid yeniden kullanımı
  yok. fd child'a geçer, böylece yalnız betik ölse de child sürdükçe kilit durur (fail closed). Bedel: child'ın
  başlattığı ve fd'yi miras alan bir süreç kilidi uzatabilir (M4); mesaj `lsof`'u anar.
- **K698** (lead, geri alınır) Betik worktree kurmaz; lead `git -C <main> worktree add … <default_branch>` ile kurar.
  `claude -p --worktree`'nin güncel main'den dallanmama uyarısı (`skills/dispatch/SKILL.md:100-104`) böylece kalkar;
  betik tek iş yapar.
- **K699** (lead, geri alınır) Tier kaynağı `STATE.json` `cards.<T>.tier`; yalnız 1 ve 2 çalışır, gerisi çıkış 4.
  Yapılı JSON, kart başlığı tablosunu ayrıştırmaktan basit; okuma hatası reddeder.
- **K700** (lead, geri alınır) Terminalde `lead.auto_open` yok (kayıtlı lead ve oturum kimliği yok): her dalga sohbette
  sorulur. `in_progress` kart kullanıcının evet'i olmadan yeniden başlatılmaz.
- **K701** (lead, geri alınır) Rol oturum kimliğinden alınmaz: `lead.py` `local_<uuid>` saklar, hook'lar `session_id`
  okumaz, terminalde kayıtlı lead yok; kimlik `STATE.json`'da public, `--session-id` ile açılan bir oturum muafiyet
  alıp default branch'e push edebilir (kapı 2 atlanır); 4 korumalı dosyaya dokunur ve K571 ile çelişir.
- **K702** (lead, geri alınır) Tek oturum kilidi betikte, hook'ta değil: `hooks/hooks.json` korumalı ve K571 skill
  düzeyini seçti. Elle `claude -p` kilidi atlar; README'ye yazılır.
- **K703** (lead, geri alınır) §4 sabit (CLI, child bayrakları, dosyalar, çıkış kodları): betik kartı ile skill ve
  doküman kartı aynı dalgada, interface-first. Kart taslağı (dispatch'te kayıtlı lead architect job B ile
  kesinleştirir): A = `scripts/run_card.py` + `tests/run_card_tests.sh` (S, Tier 2, backend); B = iki skill, iki
  README, dört site sayfası, `tests/lead_flow_tests.sh` (M, Tier 2, docs).
- **K704** (lead, geri alınır) I010 (Stop gate lead oturumunda, cwd kart worktree'sindeyken; needs-info) aynı kök
  nedenden: lead'in kabuğu. REQ-7 sebebi kaldırır; I010'un kararı değişmez, kapanışta lead yeniden bakar.
- **K705** (lead, geri alınır) İstem bugünkü gibi son argüman (`"$(cat …)"` ile ölçülen yol); fix round istemi
  `${TMPDIR}` altında bir dosyaya yazılır, ana checkout'a ya da git dizinine değil.
- **K706** (lead, geri alınır; architect P1-2) Dalganın sohbetteki evet'i `max_review_rounds`'a kadar fix round'ları da
  kapsar (masaüstünde de tur başına sorulmuyor, `review:72-75`). Review kartı Tier 3'e çıkarınca betiğin çıkış 4'ü
  kartı aynı worktree'de kullanıcının interaktif oturumuna gönderir. Yeniden başlatma var olan worktree'yi kullanır.
- **K707** (lead, geri alınır; architect P1-3) Metrik eşlemesi: koşu maliyetleri `cards.<T>.cost_usd`'de toplanır;
  `session_id` terminalde `null` (o alan fix round'u masaüstü oturumuna yollar); `-p` oturum kimliği için yeni alan
  açılmaz (§5: biçim değişmez).
- **K708** (`add`, kullanıcı, 2026-12-18, geri alınır; architect P1-4) `CLAUDE_CONFIG_DIR` child'a geçer: ayrı ayar
  klasörüyle çalışan lead'in kart oturumu varsayılan klasörü açmaz; delixcrew yalnız orada kuruluysa korumalar
  (yazma, Bash, Stop gate) kart oturumunda da yüklenir.
- **K710** (`add`, kullanıcı, 2026-12-18, geri alınır; architect job B P2) `run_card.py` kilidi ve logu `O_NOFOLLOW`
  ile açar, logu 0600 izniyle oluşturur; özet satırındaki her değer `[A-Za-z0-9_.:+-]{1,100}` ile tam eşleşmezse `?`
  basılır. Kart oturumu log yolunu sembolik bağla değiştirip sonraki koşuya başka bir dosyayı sıfırlatamaz ve lead'in
  okuduğu çıktıya satır ekleyemez (T097).
- **K717** (kullanıcı, 2026-12-18, geri alınır; T097 review tur 1, security Low) K710'u genişletir (K218 emsali): `run_card.py`
  logu `O_TRUNC` olmadan `O_WRONLY|O_CREAT|O_NOFOLLOW|O_NONBLOCK` ile açar; `fstat` normal dosya ve tek bağ göstermezse
  çıkış 2 verir; ancak sonra `ftruncate` ve `fchmod 0600` uygular ve `O_NONBLOCK`'u kaldırır. Sert bağ ya da FIFO başka bir
  dosyayı boşaltamaz, koşuyu bekletemez. Test stub'ı ortamın yalnız `CLAUDE*` ve `KEEP_ME` satırlarını yazar (T097).
- **K720** (kullanıcı, 2026-12-18, geri alınır; T098 review tur 1, security Low) Terminalde düzeltme turunun istem
  dosyasını lead `mktemp "${TMPDIR:-/tmp}/delix-fix-T<nnn>.XXXXXX"` ile oluşturur (benzersiz ad, 0600); paylaşılan
  `/tmp`'te başka bir kullanıcı adı önceden alıp istemi değiştiremez. Review skill'i ve iki README (T098).
- **K721** (kullanıcı, 2026-12-18, geri alınır; T097 review tur 2, security Low) `run_card.py` sonucu geri okurken
  logu `O_NONBLOCK` ile açar ve düzenli dosya değilse sonuç yok sayar; koşu sırasında loga konan bir FIFO koşuyu
  bekletemez (K717'yi geri okumaya genişletir). Testler G6 ve G7 (T097 tur 3).
- **K723** (kullanıcı, 2026-12-18, geri alınır; T097 review tur 3, tur sınırı 3) T097'nin security Low'u (depo dışı
  notta, K418) kart oturumuna yeni hak vermediği için T097 olduğu gibi kabul edilir; düzeltme dalga 59'dan sonra
  küçük bir kartta.
