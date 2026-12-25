# delix-board — tech spec ve mimari

Tarih: 2026-11-02 · Durum: **onaylandı** (2026-11-02, "Onayla, kodla") · Sürüm: delix-board 0.3.1 (ilk onay 0.1.1;
kök plugin sürümünü bu belge değiştirmez)

## 1. Amaç

delix akışında insan uzun süre bekliyor: GTR9'da `tests/run_all.sh` (~11 dk), imaj derlemesi, CI, `delixcrew:qa` /
`delixcrew:security` alt ajanları. Bugün durumu görmenin tek yolu `/delixcrew:status`'un sohbete bastığı markdown tablo.
delix-board, Claude Code'un yanında duran **canlı bir panel**dir: kartları, kapıları, bekleyen koşuyu ve ölçümleri
sohbete yazı dökmeden gösterir. Salt okunur; delix'in hiçbir dosyasına yazmaz.

## 2. Kullanıcı kararları (değişmez)

- **K1 yüzey:** canlı Pane + istemin üstünde band (AbovePrompt) + olaylarda toast ve status satırı. Artifact sayfası yok.
- **K2 görünümler:** (a) genel pano, (b) bekleme, (c) kart ayrıntısı, (d) ölçüm grafikleri.
- **K3 paket:** ayrı eşlik plugin'i, aynı repo (`prj_Ekip`) ve aynı marketplace (`delix-local`); delix'in kendisi
  değişmez; headless uygulayıcılar ve `claude -p` UI yüklemez.

## 3. Kapsam dışı

Karta yazma, kapı onaylama, merge, komut çalıştırma düğmeleri (panel yalnız gösterir; kapılar sohbette kalır,
delix spec §14 "ajan panodan komut almaz" ilkesiyle aynı). GTR9'a kendi başına bağlanma (ssh yok; yalnız oturumun
zaten çalıştırdığı komutun çıktısını izler). Artifact/HTML sayfası. delix'in `board.py`'sini değiştirmek.

## 4. Veri kaynakları ve okuma

Hepsi `$.fs` ve `$.process.run` ile; Node/DOM yok.

| Kaynak | Ne alınır | Not |
|---|---|---|
| `docs/delix/STATE.json` | spec, size, tier, updated, `env_owner`, waves, cards (role, tier, wave, status, rounds, pr, cost_usd, cost_attempts_usd, qa, security, approved, note), verifications | `waves` iki biçimde gelir: şablondaki `[["T001"]]` ve LLMPortal'daki `[{wave, cards, note}]`; ikisi de okunur |
| `docs/delix/tasks/T<nnn>-*.md` | kart başlığı, üst tablo satırı (STATE'te eksik alanlar için yedek, `board.py` `from_card_file` ile aynı), `## Files` maddeleri, `## Review findings` / `## İnceleme bulguları` altındaki tur maddeleri | Başlıklar Türkçe ya da İngilizce olabilir; ikisi de tanınır |
| `docs/delix/verifications/*.md` | yalnız STATE.verifications'ta adı geçen rapor yolu (ayrıntıda link/ad) | İçerik parse edilmez |
| `docs/delix/metrics.md` | kart satırı olan markdown tablolar: ilk hücrede `T\d{3}` geçen satırdan maliyet (ilk sayı, Türkçe ondalık virgül), tur, süre (`N dk`, `N,N dk`, `N sn`, `HH:MM–HH:MM`) | Serbest metin; yalnız STATE'te olmayan değerleri doldurur. Bulunamayan "ölçülmedi" |
| `git worktree list --porcelain -z` | worktree yolu + dal → kart eşlemesi (`.delix/card`, yoksa dal adındaki `T\d{3,}`) | `board.py` ile aynı kural; NUL ile ayrılmış alanlardan biri `\n` ya da `\r` içerirse liste boş sayılır (K263) |
| `<worktree>/.delix/report.md` | Status (DONE…BLOCKED), PR, tek satır özet | `board.py` `report_summary` mantığı |
| `<worktree>/.delix/test-result.txt` | son 12 satır + GEÇTİ/KALDI/PASS/FAIL sayısı; `.delix/card`'lı worktree'de ayrıca boyut, mtime ve komut blokları | Kart ayrıntısında "test sonucu"; yerel kapı durumu (Spec H REQ-1, §5) |
| `<worktree>/docs/delix/delix.json` (`.delix/card`'lı worktree) | `test_command` (boşsa `pytest -q`) + `extra_checks` (dizge listesiyse), en çok 20 | Yerel kapının komut listesi; okunamazsa `["pytest -q"]` (Spec H REQ-1) |
| STATE `previous` (arşiv STATE yolu) | önceki spec'in kartlarının status, tier, rounds, pr, cost kaydı | Uygulamada eklendi: güncel STATE'te olmayan ama dosyası duran kart **arşiv kartı** sayılır; kaydı arşiv STATE'ten okunur, wave'i yoktur, **kapı tutmaz**, panoda "Önceki spec" grubunda en sonda durur. Eski Türkçe anahtarlar (`kartlar`, `kademe`, `rol`, `tur`, `kabul`…) da okunur |
| `git for-each-ref refs/heads refs/remotes --format=%(refname)%09%(objectname)%09%(upstream)%09%(upstream:track,nobracket)%09%(committerdate:unix)` | dal ucu, upstream, ahead/behind, commit zamanı | Ağ yok; listede `refs/remotes/origin/HEAD` yoksa hiçbir kart merge'e hazır olmaz (K277) |
| worktree başına `git --no-lazy-fetch status --porcelain`; `.delix/card`'ı hiçbir biçimde (dosya, bağlantı, dizin, okunamayan dosya) olmayan ve STATE'i commit'lenmemiş olmayan worktree'de `git --no-lazy-fetch diff --no-ext-diff --quiet origin/<default>...HEAD -- docs/delix/STATE.json` | commit'lenmemiş dosya sayısı; lead tespiti (çıkış 1 = dal STATE'i değiştirmiş) | Üç noktalı, merge-base'e göre (Spec C REQ-1); `--no-ext-diff` dış diff yardımcısını çalıştırmaz (K275); `--no-lazy-fetch` kısmi klonda eksik nesneyi çekmez (K284, K294); kart kuralı K293 |
| `git --no-lazy-fetch --no-replace-objects cat-file blob refs/remotes/origin/HEAD:docs/delix/STATE.json` | güvenilir STATE: merge'e hazır, merge komutu ve `merged`'e dayanan temizlik yalnız bu kopya aynı kartı, PR'ı ve SHA'yı gösterince | Bakış başına bir kez, oturumun checkout'unda; hata = hiçbir kart hazır değil (K262, K276, K277) |
| `<common-dir>/FETCH_HEAD` ve `<common-dir>/worktrees/*/FETCH_HEAD` mtime | son fetch: başlıkta `son fetch: <zaman>`, hiçbiri yoksa `fetch yok` | `<common-dir>` = `git rev-parse --git-common-dir` |
| STATE `cards.<T>.agents` / `merged` | kim açtı, kim inceledi (rol, tur, SHA, verdict, `by`), merge kaydı | Spec C REQ-2; yalnız lead yazar |
| `git config --no-includes --file <common-dir>/config --get remote.origin.url` (yalnız `githubChecks` açıkken) | origin'in github.com depo kimliği (`<o>/<n>`) | Bakış başına bir kez, ana checkout'ta: 5 + 3N'deki beşinci depo çağrısı; üç github.com biçimi dışında CI satırı yok (Spec H REQ-3, K507; §5) |
| `gh pr checks <n> -R github.com/<o>/<n> --json name,bucket,workflow` (yalnız `githubChecks` açıkken) | kapsamdaki kartların PR'larında `pass`, `fail` (`cancel` dahil) ve `pending` sayısı, ilk 5 kalan kontrolün adı | 60 sn'de bir tur, turda en çok 10 PR, `/`'da kabuksuz, 10 sn zaman aşımı; sonuç yalnız `ci` atomunda (Spec H REQ-3, REQ-4, K504; §5) |

**Proje kökü (0.1.4):** oturumun checkout'u `cwd`'den `git rev-parse --show-toplevel`. Okunan STATE ise
`git worktree list`'teki worktree'lerin `docs/delix/STATE.json` taşıyanları arasından seçilir: `.delix/card` taşıyan
uygulayıcı worktree'leri elenir (dağıtım anındaki kopyayı tutarlar); kalanlardan **en son gerçekten değişen kopya**
kazanır: commit edilmemiş değişikliği olan kopyada dosyanın mtime'ı (`git --no-lazy-fetch status --porcelain`
çıktısında 3. dizinden sonrası `docs/delix/STATE.json` olan bir satır var), temiz kopyada o dosyaya dokunan son commit'in zamanı (`git --no-lazy-fetch log -1 --no-show-signature --format=%ct -- docs/delix/STATE.json`).
Eşitlikte oturumun kendi checkout'u, sonra ana checkout (listede ilk). Neden: Claude Desktop her oturuma worktree açar;
orkestratör STATE'i kendi worktree'sinde yazar ve ana checkout geride kalır (0.1.2'de pano ana checkout'u seçtiği için
yeni spec'in kartlarını hiç göstermiyordu). Ne `updated` ne mtime tek başına güvenilir: orkestratör `updated`'i her
yazışta ilerletmiyor (canlıda iki kopya 18:30 derken durumları farklıydı; 0.1.3 eşitlikte kendi checkout'u seçip eski
durumları gösterdi), checkout ya da pull eski bir kopyaya taze mtime verir. Seçilen kopya ana checkout değilse başlıkta
"kaynak: <worktree> worktree'i" yazar;
proje adı ana checkout'un adıdır. Hiçbirinde STATE yoksa oturumun checkout'u; orada da kart yoksa **boş durum**: "Bu
klasör bir delix projesi değil" ve `/delixcrew:start` ipucu.

**Tazeleme:** `$.clock.every(4000)` ile yalnız `stat` (mtime) okunur; değişen dosya yeniden parse edilir. Worktree
listesi ve onunla okunan STATE'in seçimi 20 sn'de bir; sonradan açılan orkestratör worktree'si en geç 20 sn'de görünür. Bu bakış N worktree için en çok 4 + 3N git çağrısı yapar, `githubChecks` açıkken 5 + 3N (K257, K262, K507); çağrılar §8'de. Ayrıştırılmış görüntü (`Snapshot`) `$.state`'e yazılır; render yalnız onu okur.
Bütçe: bir tik ≤ ~15 `stat`; LLMPortal'da 22 kart dosyası mtime değişmedikçe tekrar okunmaz.

## 5. Bekleme görünümü: uzun koşu nasıl yakalanır (karar)

**Karar B1: `tool.call` hook'u, ilerleme dosyası değil.** delix değişmeyeceği için (K3) `.delix/` altına ilerleme
dosyası yazdıramayız; oturumun kendi Bash çağrısını izlemek ek sözleşme gerektirmez ve LLMPortal'daki gerçek
komutları (`ssh build-host '… bash tests/run_all.sh'`, `scripts/build.sh`, `gh run watch`) olduğu gibi yakalar.

- **Tanıma:** `on('tool.call', { tool: 'Bash' })` komut metnini desen listesine bakar. Varsayılanlar:
  `run_all.sh`, `build.sh`, `release.sh`, `install_trial`, `upgrade_restore_drill`, `gh run watch`,
  `gh pr checks … --watch`, `docker (compose )?build`. Etiket, eşleşen desenin kısa adıdır (`run_all.sh`).
  `userConfig.extraPatterns` (virgüllü regex listesi) ek desen verir.
- **Ön plan koşusu:** `next(e)` beklenirken satır "çalışıyor" görünür (geçen süre, önceki koşuya göre tahmini kalan).
  Bash ara çıktı akıtmadığı için ön planda canlı satır yoktur; bitince son satırlar ve sayımlar sonuçtan alınır.
- **Arka plan koşusu** (`run_in_background`, ~11 dk'lık koşularda olağan): sonuç `backgroundTaskId` ve çıktı dosyası
  yolunu verir; dosya 2 sn'de bir `stat` edilir, büyüdükçe son ~64 KB okunur → canlı son satırlar ve sayaç.
  **Bitiş:** `session.append` hook'u, görev bildirimi satırında bu görev kimliğini ve durumunu (`completed` / `failed` /
  `killed`) görünce koşuyu kapatır; bir metinde birden çok bildirim varsa yalnız kendi kimliğininki okunur. Yedek: çıktı dosyası 15 dk büyümezse "sessiz" işaretlenir (bitti sayılmaz).
- **İlerleme:** takım sayısı = `=== <ad>` satırları; kontrol sayısı = `GEÇTİ|PASS|ok` ve `KALDI|FAIL` ile başlayan
  satırlar, satır başındaki `✔` ve `✘`, bir de pytest'in son satırı (`1 failed, 3 passed in 0.10s`; `error` kaldı
  sayılır). Sayı tanınmazsa sıfır yazılmaz: koşuda `-`, kart ayrıntısında "Test sayısı tanınmadı". Beklenen toplam ve süre, aynı etiketin son başarılı koşusundan (`$.store`, oturumlar arası; aynı
  klasördeki iki oturumda ölçüldü, Spec H K521; worktree oturumları kod okumasıyla, K525). İlk koşuda
  yalnız sayaç ve geçen süre görünür, yüzde yok (uydurma tahmin yok).
- **Alt ajanlar:** `on('tool.call', { tool: 'Agent' })` `subagent_type` `delixcrew:*` olanları (qa, security, architect,
  scout) aynı listeye "inceleyici" satırı olarak ekler; ön plan alt ajanı `next` dönünce kapanır.
- **Bitince:** toast (`run_all.sh bitti: 670 GEÇTİ / 0 KALDI · 10 dk 47 sn`; KALDI > 0 ise "KALDI" önde) ve status
  satırı temizlenir. Koşu sürerken status satırı: `delix · run_all.sh 6:12 · 410/670`.
- Liste son 20 koşuyu tutar (`$.state`); geçmiş süre/sayım özeti son 10 koşu `$.store`'da.
- **Yerel kapı (Spec H, T074).** `.delix/card`'lı her worktree'nin `.delix/test-result.txt`'i, o worktree'nin
  `delix.json` komut listesiyle (en çok 20) okunur; board hiçbir şey çalıştırmaz. Blok k `$ <komut>` başlığıyla
  başlar; k < N için sonraki komutun başlığı görününce, son blok için metin `[exit n]\n\n` ya da `[timeout]\n\n`
  ile bitince tamam sayılır; çıktıdaki tek bir `[exit 0]` satırı bloğu bitirmez (K506). Durumlar: metin `[not run:`
  ile başlıyorsa onaysız; tüm bloklar tamam ve hepsi `[exit 0]` ise geçti, değilse kaldı; eksik blok varken dosya
  `L = min(540 × N, 600) + 60` sn'den kısa süredir değişmediyse sürüyor, değilse yarım kaldı. Başlangıç yalnız dosya
  0 bayttayken görülen mtime'dır (K505) ve kart başına `gates` atomunda (`$.state`) tutulur; sonradan açılan
  oturumda başlangıç bilinmez, süre uydurulmaz. Sürüyor görülen kapı bitince oturum başına tek toast
  (`delix · T074 yerel kapı geçti · 4 dk 10 sn`; kaldı ve yarım kaldı önde; başlangıç bilinmiyorsa süresiz).
  Başlangıcı bilinen geçti koşusu `stop-gate:<kart>` geçmişini yazar; sonraki koşunun band çubuğu ondan gelir. Kart
  worktree'sindeki oturumda band, toast ve `stop-gate:` geçmişi yalnız kendi kartını izler, pane
  hepsini gösterir (K495). Satır bilgi
  amaçlıdır; kararı Stop kapısı verir (K490). Bitmemiş kapının dosyası 60 sn'den fazla ileri tarihliyse (mtime)
  kapı sürüyor sayılmaz, yarım kaldı görünür (K520). Kapı komutlarından biri (`test_command` ya da bir `extra_checks`
  girdisi) satır sonu içeriyorsa o worktree'nin yerel kapı satırı yoktur (K518).
- **Öteki oturumlar (Spec H REQ-7, T076).** delix projesinde modu başlamış her oturum (§8; masaüstünde açılmamış
  oturum değil), süren Bash koşularını (alt
  ajanları değil) `$.store`'da kendi anahtarına yazar: `runs-1:<oturum kimliği>` =
  `{ v: 1, project, where, at, runs }`. `project` git common dir'idir (ana checkout ve worktree'lerinde aynı;
  yeni git çağrısı yok, K528), `git rev-parse --git-common-dir` bir şey vermezse oturumun kendi checkout'unun
  mutlak yolu; `where` oturumun kartı, yoksa klasör adı; `runs` en çok 5 koşu, her biri yalnız
  etiket, başlangıç, GEÇTİ ve KALDI sayısı ve beklenen süre. Etiket yerleşik desen adı ya da `özel desen`'dir,
  çünkü `extraPatterns` etiketi komut metninin kendisidir; komut metni, çıktı ve başka dosya yolu yazılmaz. Anahtar
  koşu başlarken ve biterken, koşu sürdükçe 20 sn'de bir yazılır; süren koşu kalmayınca ve oturum bitince
  (`/clear` dahil) silinir. Okuyan oturum her tazelemede `runs-1:` önekli son 20 anahtarı okur; aynı projenin
  60 sn'den taze, başka oturuma ait girdisini alan alan denetler (yeni nesne, izinli etiket, sonlu sayılar;
  `where` `T\d{3}` ya da en çok 40 karakterlik güvenli ad değilse `?`) ve en yeni 10 girdiyi `others`
  atomunda tutar. Açılışta 1 saatten eski ya da 60 sn'den fazla ileri tarihli en çok 64 `runs-1:` anahtarı
  silinir. Bekleme hepsini gösterir, band yalnız kart worktree'si olmayan oturumda (K522); toast ve geçmiş
  yok, store hatası yutulur. Oturumlar arası paylaşım aynı klasördeki iki oturumda ölçüldü (K521); worktree
  oturumları kod okumasıyla (K525, K526). Bilinen sınır (K524): `history-1` tüm oturumların ve projelerin
  ortak anahtarıdır; iki oturum birkaç ms arayla geçerse son yazan kazanır ve bir etiketin tahmini bir koşu
  gecikir. `history-1` okunamazsa yazılmaz (K529).
- **GitHub CI (Spec H REQ-3, REQ-4, T075).** `userConfig.githubChecks` varsayılan kapalıdır; `register` onu bir kez
  okur ve yalnız `true` (boolean) açar, değişiklik oturum yeniden başlayınca geçer (K508). Kapalıyken `gh` çalışmaz
  ve depo kimliği okunmaz. Açıkken 20 sn'lik bakış ana checkout'ta beşinci depo çağrısını yapar (5 + 3N):
  `config --no-includes --file <common_dir>/config --get remote.origin.url`; yalnız `https://github.com/<o>/<n>`,
  `git@github.com:<o>/<n>` ve `ssh://git@github.com/<o>/<n>` kabul edilir, sondaki `.git` atılır, her parça
  `^[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}$` (K507); başka uzak depoda CI satırı yok. Kapsam (K503): arşivlenmemiş,
  açık durumlu, merge edilmemiş kartlar; kart oturumunda yalnız kendi kartı. PR numarası `#n`, `n` ya da bu deponun
  `https://github.com/<o>/<n>/pull/<n>` adresi (en çok 7 rakam); lead oturumunda yalnız STATE'ten, kart oturumunda
  STATE boşsa `.delix/report.md`'nin `**PR:**` satırından. 60 sn'de bir tur, turda en çok 10 PR; sonucu `pending`
  içeren PR her turda, öteki 5 dk sonra yeniden sorulur; tur bitmeden yenisi başlamaz (K504). İlk tur açılıştan
  60 sn sonradır. Çağrı `/`'da, kabuksuz:
  `gh pr checks <n> -R github.com/<o>/<n> --json name,bucket,workflow`, 10 sn zaman aşımı, ortama
  `GH_PROMPT_DISABLED=1`, `GH_NO_UPDATE_NOTIFIER=1`, `NO_COLOR=1`, `GH_DEBUG=0` eklenir (K499); kullanıcının `gh`
  oturumu kullanılır, mod token okumaz. Çıkış 0, 1 ve 8'de en çok 1 MiB stdout JSON olarak okunur: `pass`, `fail`,
  `cancel` (kaldı sayılır) ve `pending` sayılır, `skipping` ve bilinmeyen kova atlanır. Başka çıkış, zaman aşımı,
  `gh` yok ya da okunamayan çıktı `CI ?` yapar ve debug loga yalnız sınıf (`timeout`, `enoent`, `exit <k>`,
  `parse`) yazılır. Kontrol adları `cut(ad, 40)` ile çizilir (REQ-4, K510); sonuç yalnız `ci` atomunda (`$.state`),
  dosyaya, `$.store`'a, loga ve model bağlamına gitmez. Sonucu `pending` içerenden içermeyene geçen PR için,
  arada `CI ?` veren başarısız turlar olsa da, tek
  toast: `delix · T075 CI kaldı: test` ya da `delix · T075 CI geçti (3/3)`. Satır bilgi amaçlıdır; merge kararı
  GitHub'da kalır.

## 6. Görünümler

Pane başlığı `delix`; üstte beş sekme düğmesi (Pano · Bekleme · Kart · Ölçüm · Özet) ve proje adı + STATE `updated`.
Seçili görünüm ve kart `$.state`'te; sekme `hotkey` 1–5.

**(a) Pano.** Özet şeridi: kart sayısı, durum dağılımı (renkli yığılmış çubuk), toplam maliyet, toplam tur, açık
worktree. Wave grupları altında kart satırları: durum noktası + id + başlık + rol + tier + tur + maliyet + kapı
rozetleri (kilit = 🔐 Tier 3 açık kart, merge = merge'e hazır kart (`agents` kaydı varsa) ya da `in_review` + PR (kayıt yoksa), escalated, needs_context /
blocked rapordan). Bir satıra basmak kart ayrıntısını açar. Özet şeridinin hemen altında, Spec C bölümlerinden ve
wave gruplarından önce "Bekleyen kapılar" kutusu (yoksa "Bekleyen kapı yok; kapılar sohbette açılır."); `env_owner`
doluysa kutunun içinde ortak test ortamı kilidi. En altta, wave gruplarından sonra verifications özeti
("Doğrulamalar (kartsız)": ad · tarih · verdict · maliyet).

Spec C bölümleri (`views.tsx` `agentSections`), "Bekleyen kapılar" kutusundan sonra, wave gruplarından önce:
**Leads** (ana checkout ve lead worktree'leri: dal, spec başlığı, açık / bekleyen / hazır sayısı, STATE'in son
değişme zamanı `changed_at`, `stale`), **Ajanlar** (rol, worktree, dal, upstream, değişikliğin düştüğü yer,
commit'lenmemiş dosya sayısı; kartı olan satırda altında ikinci, soluk bir satırda kartı açan lead (`opened_by`) ve son
tur kayıtları (`last_round`)), **Seni bekliyor** (kart ya da doğrulama · neden; kartta `opened_by` ve `last_round`),
**Merge'e hazır** (kart · PR · incelenen SHA; `opened_by` ve `last_round`), **Git işleri** (tür · hedef; komut düz metin
ya da not; altında "Komutları sen çalıştırırsın; panel çalıştırmaz."). Başlıkta `son fetch: <zaman>` ya da `fetch yok`.
`last_round` girdisi `<rol> r<tur> @<sha7> <verdict> · by <lead dalı>` biçimindedir; doğrulama girdisinde `opened_by` ve
`last_round` yoktur (Spec C K290, K291).

Kapı kuralları (K254, K255; `parse.ts` `gatesOf`): `agents` kaydı olan kart Spec C REQ-3'ü izler (`tier 3 approval`
→ kilit, `ready to merge` → merge, `escalated`, rapordan `needs_context` / `blocked`); kaydı olmayan kart bugünkü
kuralı izler: Tier 3 ve açık durum → kilit (tier STATE'te ve kart dosyasında okunamıyorsa Tier 3 sayılır); `in_review` + PR → merge, ancak PR alanı `merge <sha>` ile başlıyorsa
merge kapısı yok (LLMPortal'ın kaydı; board.py bunu ayırmıyor); `escalated`; rapordan `needs_context` / `blocked`.
`accepted` = merge edildi (review skill §4): merge kapısı yok.

**(b) Bekleme.** Aktif koşu kartı: ikon, etiket, komutun kısaltılmışı, geçen süre (tabular), ilerleme çubuğu (beklenen
süre varsa), takım ve kontrol sayaçları (GEÇTİ yeşil, KALDI kırmızı), son 8 satır (mono). Altında çalışan inceleyici alt
ajanlar ve son biten 5 koşu (sonuç ikonu, süre, sayım). Koşu yoksa: "Bekleyen koşu yok" + izlenen desenlerin listesi.
Altında **Yerel kapılar** (Spec H): `.delix/card`'lı her worktree'nin kapısı, kart sırasıyla; sürüyorsa
başlangıçtan beri geçen süre. Bilgi amaçlıdır.
Altında **Diğer oturumlar** (Spec H REQ-7): aynı projedeki öteki oturumların süren Bash koşuları, `yer · etiket`,
süre, beklenen süre varsa çubuk, sayım varsa GEÇTİ/KALDI; en yeni girdi önce. Bilgi amaçlıdır.
Altında **GitHub CI** (Spec H REQ-3, yalnız `githubChecks` açıkken): kapsamdaki her kartın son CI sonucu, kart
sırasıyla: `T075 · CI geçti (3/3)`, `T075 · CI 2/3 · 1 sürüyor`, `T075 · CI kaldı: test` ya da `T075 · CI ?`.
Bilgi amaçlıdır; merge kararı GitHub'da.

**(c) Kart ayrıntısı.** Başlık, üst bilgiler (rol, tier, wave, durum, PR, maliyet, onay), Files listesi (Create/Modify/
Test etiketli), worktree ve rapor durumu + özeti, test sonucu (sayım + son satırlar), qa / security kararı (STATE'ten,
renkli rozet), tur geçmişi (her tur maddesi tek satır; altındaki bulgu maddeleri önem etiketiyle: High/Yüksek,
Medium/Orta, Low/Düşük, P0–P2), **Kayıt** bölümü (Spec C `agents` listesinin tamamı: `implementer · by <lead dalı> · <dal> · <oturum>`, inceleyici için `<rol> r<tur> @<sha7> <verdict> · by <lead dalı>`; boşsa "Kayıt yok."). Önceki / sonraki kart düğmeleri.

**(d) Ölçüm.** Kart başına dört seri: maliyet (USD), tur, süre (dk), kapı sayısı. Kart başına yatay çubuk; ölçülmeyen
değer taralı/soluk çubuk + "ölçülmedi". Üstte her seri için sparkline (kart sırasıyla) ve toplam/ortalama. Kapı sayısı
türetilir ve öyle etiketlenir: kart onayı 1 + Tier 3 ise 🔐 1 + merge 1. Altta verifications maliyetleri.

**Band (AbovePrompt).** Tek satır, öncelik sırasıyla (Spec H REQ-5): (1) koşu sürüyorsa etiket, süre, mini
çubuk, sayaç; (2) sürüyor durumunda yerel kapı varsa `T074 · yerel kapı 3:12` (başlangıç bilinmiyorsa
`T074 · yerel kapı sürüyor`), bu koşunun başlangıcı biliniyor ve kartın başlangıcı görülmüş
son geçen koşusu varsa mini çubuk, birden çoksa `+k`; kart worktree'sindeki
oturumda yalnız kendi kartı; (3) kart worktree'si olmayan oturumda aynı projedeki öteki oturumun süren koşusu
`T076 · run_all.sh 0:42` (en yeni girdinin ilk koşusu; beklenen süre varsa mini çubuk, kalan koşu sayısı `+k`;
Spec H REQ-7); (4) kalan CI `T075 · CI kaldı: test`; (5) süren CI `T075 · CI 2/3 · 1 sürüyor` (ikisi de yalnız
`githubChecks` açıkken, aynı sınıfta birden çoksa `+k`, Spec H REQ-3, REQ-5); (6) bekleyen kapı varsa "2 kapı
bekliyor: T011 kilit · T012 merge"; (7) yoksa band boş (`next(e)`).
Sağda "Panoyu aç" düğmesi. `hasSurvey` iken çekilir. delix projesi değilse ve koşu yoksa hiç görünmez.

**Komut:** `/delix-board [pano|bekleme|kart <Tnnn>|olcum]` paneli açar ve görünümü seçer.
**Açılış:** mod başlayınca (§8) delix projesi bulunursa pane bir kez açılır.
**Açılış yanıtı (I072, T096):** host `isPlaced: true` derse `delix panosu açıldı (<görünüm>).` (host pane'i
yerleştirdi; görünür olduğu doğrulanmaz), `false` derse `delix panosu açık ama bu yüzeyde çizilmedi: <reason>`,
açılışı reddederse `delix panosu açılamadı; nedeni debug log'da.` Üç açılış yolu (mod başlangıcı, komut, banddaki
Pano) aynı `openPane`'i kullanır. Pane render'ı hata atarsa tek satır metin çizilir; host hata atan pane'i `unload`
ile düşürür. Debug log satırları §8'de.

## 7. Yüzeyler ve görsel dil

- **masaüstü / vscode / mobile:** ikonlar ve grafikler `Svg` (Lucide tarzı 24px çizgi ikonlar, elle yazılmış path'ler:
  lock, git-merge, timer, check-circle, x-circle, alert-triangle, flask, users, file). Çubuk ve sparkline Svg.
  VS Code eklentisi Svg'yi görüntü olarak çizer (Claude Code eklenti tipleri, 2.1.346); pane'in VS Code'da nereye
  yerleştiği belgelenmemiş ve doğrulanmadı (I072).
- **terminal:** Svg yok; çubuk, yığılmış çubuk ve sparkline tek `Raster` (blok karakterler `█▏▎▍▌▋▊▉`, sparkline
  `▁▂▃▄▅▆▇█`, renkler hücre başına); ikonlar tek genişlikli Unicode geometrik işaretler (● ◐ ○ ✓ ✕ ▲ ◆), emoji değil.
- Ortak yapı (Box/Text/Button) iki yüzeyde aynı; yalnız `gfx` katmanı yüzeye göre çizer. Her görünüm iki yüzeyde de
  okunur: grafik çizilemese bile sayılar metin olarak yanında durur.
- **Palet (durum):** open gri `#8B949E`, in_progress mavi `#3B82F6`, in_review mor `#8B5CF6`, fixing amber `#F59E0B`,
  accepted yeşil `#22C55E`, rejected kırmızı `#EF4444`, escalated turuncu `#F97316`. Metinde tema anahtarları
  (`success`, `error`, `warning`, `merged`, `suggestion`, `inactive`, `subtle`) kullanılır, açık/koyu tema uyumlu;
  Svg ve Raster yukarıdaki orta tonlarda.
- Genişlik `e.props.bodyColumns`'a göre: < 60 sütunda rol/maliyet kolonları düşer.

## 8. Headless ve güvenlik

- Mod yalnız biri görebiliyorsa başlar: `session.start` `isInteractive: true` (REPL), başlangıçta
  `$.session.surfaces()` dolu ya da sonradan bir yüzey bağlanırsa (`session.attach`). Claude Desktop, Claude Code'u SDK
  ile çalıştırır; orada `isInteractive` false gelir, masaüstü yüzeyi sonradan bağlanır (0.1.1 düzeltmesi). Yüzeysiz
  `claude -p` hiçbir şey başlatmaz: zamanlayıcı yok, pane yok, `tool.call` hook'ları doğrudan `next(e)`. Böylece
  kullanıcı kapsamında kurulu olsa bile headless uygulayıcılara yük bindirmez (K3). `/delix-board` komutu her oturumda
  kaydedilir; UI çizmez. Masaüstünde kimsenin açmadığı oturumda (ör. lead'in başlattığı, kimsenin açmadığı kart
  oturumu) mod `session.attach`'e, yani oturum açılana dek başlamaz: koşu izlemez ve paylaşmaz, yerel kapı ve CI
  satırı çizmez, toast vermez; açılmadan önce başlayan koşu sonra da izlenmez (K568).
- Debug log (I072, T096; yalnız `{ to: 'debug' }`): her pane açılışı bir satır yazar:
  `delix-board: pane open isPlaced <true|false>`, `false` ise `reason <host metni>`, ardından `$.ui.panes()`'te kendi
  pane'inin shown, focused, placed alanları (çağrı başarısızsa `panes ?`); reddedilen açılış
  `delix-board: pane open rejected: <hata>`. Her açılıştan sonraki ilk Pane render'ı
  `delix-board: pane render surface <yüzey> placement <yer>`, hata atan render `delix-board: pane render failed: <hata>`
  yazar. Değişken alanlar `cut(…, 200)` ile kesilir (kontrol ve biçim karakterleri boşluk), satır en çok 300
  karakter; yalnız sabit önek, host alanları ve hata metni. `$.ui.log` hata atarsa satır düşer, açılış ve çizim sürer.
- Salt okunur: `$.fs.write` yok; `$.process.run` yalnız salt-okur yerel git (Spec C, K257, K262, K263, K275, K277,
  K284, K293, K294). Her çağrı `git --no-optional-locks -c core.fsmonitor=false` ile başlar ve 5 sn zaman aşımlıdır;
  depo çağrıları oturumun checkout'unda, worktree çağrıları o worktree'de (`cwd`) koşar. Açılışta bir kez
  `rev-parse --show-toplevel`. 20 sn'de bir: `rev-parse --git-common-dir`, `worktree list --porcelain -z`,
  `for-each-ref refs/heads refs/remotes --format=%(refname)%09%(objectname)%09%(upstream)%09%(upstream:track,nobracket)%09%(committerdate:unix)`,
  `--no-lazy-fetch --no-replace-objects cat-file blob refs/remotes/origin/HEAD:docs/delix/STATE.json`; sonra her
  worktree'de `--no-lazy-fetch status --porcelain`; `.delix/card`'ı hiçbir biçimde (dosya, bağlantı, dizin, okunamayan
  dosya) olmayan ve STATE'i commit'lenmemiş olmayan worktree'de
  `--no-lazy-fetch diff --no-ext-diff --quiet origin/<default>...HEAD -- docs/delix/STATE.json` ve, STATE dosyası varsa,
  `--no-lazy-fetch log -1 --no-show-signature --format=%ct -- docs/delix/STATE.json` (`<default>` = `delix.json`'daki
  `default_branch` Spec C REQ-4 dal kalıbına uyan bir metinse o, değilse `main`). N worktree için bakış başına en çok
  4 + 3N çağrı. Nesne okuyan dört çağrı (`cat-file`, `status`, `diff`, `log`) `--no-lazy-fetch` taşır: kısmi klonda
  eksik nesne uzak depodan çekilmez (K284). git < 2.44 bu bayrağı reddeder: bu çağrılar hata verir, alanlar `?` olur,
  hiçbir kart merge'e hazır olmaz ve o worktree'ler Git işleri komutu almaz (fail closed, K294).
  `refs/remotes/origin/HEAD` yoksa (`git init` + `remote add` ile kurulan depo) hiçbir kart merge'e hazır olmaz;
  `git remote set-head origin -a` onu kurar. `tool.call` hook'ları çağrıyı değiştirmez, reddetmez (gating hook yok).
  `git fetch` yok. `githubChecks` açık değilse `gh` de yok ve board ağa çıkmaz. Açıkken iki istisna var: 20 sn'lik
  bakışa ana checkout'ta beşinci depo çağrısı
  `config --no-includes --file <common_dir>/config --get remote.origin.url` eklenir (5 + 3N) ve §5'teki salt-okur
  `gh pr checks` koşar. Uzak dal bilgisi son fetch anının hâlidir.
- Okunan dosyalar proje içi; çıktı dosyası yolu yalnız Bash sonucundan gelir.
- `$.store` (eklentinin kullanıcı yapılandırma dizinindeki 0600 JSON dosyası, K526) yalnız `history-1`'i ve delix
  projesinde oturumun kendi `runs-1:<oturum kimliği>` anahtarını yazar (Spec H REQ-7). `runs-1:` girdisi etiket,
  sayı ve zamanların yanında projenin git common dir mutlak yolunu (`project`; o yoksa oturumun checkout'unun
  mutlak yolunu) ve kart kimliğini ya da klasör adını
  (`where`) taşır; komut metni, çıktı ve başka dosya yolu taşımaz. `history-1` ise bir `extraPatterns` koşusunu
  eşleşen komut metninin ilk 32 karakteriyle anahtarlar (önceki davranış, K524). Her oturum açılışta bir saatten
  eski `runs-1:` girdilerini siler; öteki oturumların girdisi güvenilmez JSON olarak alan alan denetlenir.

## 9. Kabul ölçütleri

1. `claude plugin validate plugins/delix-board` temiz; `tsc -p` temiz (VS Code'un içindeki TypeScript ile).
2. `claude plugin test plugins/delix-board`: fixture STATE (LLMPortal'dan kırpılmış, iki `waves` biçimi) ile
   (a) pano kartları ve kapıları, (b) bekleme: run_all çıktısı fixture'ından sayaçlar ve bitiş toast'ı, (c) kart
   ayrıntısı Files ve tur geçmişi, (d) ölçüm "ölçülmedi" ayrımı, boş durum, headless no-op; her biri `terminal` ve
   `desktop` yüzeyinde; (e) pane açılış yanıtı, debug log satırları, render yedeği ve `vscode` yüzeyinde dört görünüm
   ile band (I072, `tests/pane.test.tsx`).
3. LLMPortal'da gerçekten açıldı: masaüstü pane'de dört görünüm ekran görüntüsüyle; terminalde (`claude --plugin-dir`)
   en az pano metni okundu.
4. README'de kurulum (`claude plugin install delix-board@delix-local`) ve görsel.
5. `prj_Ekip`'te `claude/delix-board` dalında commit; delix `plugin.json` sürümü 0.2.1 kalır.

## 10. Mimari

```
plugins/delix-board/
  .claude-plugin/plugin.json      name delix-board, version 0.3.1, types ./types/index.d.ts, userConfig.extraPatterns
                                  ve userConfig.githubChecks (Spec H REQ-3)
  hooks/hooks.json                { "modules": ["./register.tsx"] }
  hooks/register.tsx              bağlama: session.start, session.attach, command, timers, tool.call,
                                  session.append, session.end, ui.render
  hooks/parse.ts                  saf ayrıştırıcılar (I/O yok): state, kart md, report, test-result, metrics, run çıktısı
  hooks/data.ts                   kök bulma, mtime önbelleği, $.fs/$.process okuma → Snapshot
  hooks/wait.ts                   desenler, koşu modeli, arka plan tail, bitiş, geçmiş
  hooks/views.tsx                 Pano, Bekleme, Kart, Ölçüm, Özet, Band, boş durum
  hooks/gate.ts                   saf (I/O yok): Stop kapısının komut listesi ve test-result.txt'ten
                                  yerel kapı durumu (Spec H)
  hooks/share.ts                  saf (I/O yok): öteki oturumlarla paylaşılan koşu girdisi, okuma ve temizlik
                                  kuralları (Spec H REQ-7)
  hooks/ci.ts                     saf (I/O yok): GitHub CI'ın depo kimliği, PR numarası, gh argv'si, sonucu ve metni
                                  (Spec H REQ-3, REQ-4)
  hooks/gfx.tsx                   palet, Icon, Bar, StackBar, Spark: Svg (masaüstü) / Raster + glif (terminal)
  types/index.d.ts                PluginState sözleşmesi: snapshot, runs, view, selected, now, gates, share,
                                  others, ci (snapshot, runs, gates, share, others ve ci Shaped)
  tests/fixtures.ts               STATE, kart, metrics, run_all çıktısı örnekleri (dize sabitleri)
  tests/*.test.tsx                kabul ölçütü 2
  tests/gate.test.ts              Spec H REQ-1, REQ-2, REQ-5 (yerel kapı)
  tests/share.test.ts             Spec H REQ-7, REQ-5 sınıf 3 (öteki oturumlar)
  tests/ci.test.ts                Spec H REQ-3, REQ-4, REQ-5 sınıf 4–5 (GitHub CI)
  tests/pane.test.tsx             I072: pane açılış tanısı ve yanıtı, render yedeği, vscode yüzeyi
  README.md                       kurulum, görünümler, ekran görüntüsü
```

Veri akışı: mod başlar (`session.start` ya da `session.attach`, §8) → kök bulunur → `every(4s)` `data.refresh` →
`update(snapshot)` → okuyan render'lar
yeniden çizilir. `tool.call(Bash|Agent)` → `wait.start/finish` → `update(runs)` + toast/status. Render hook'ları
yazmaz; yalnız `read`. Saf `parse.ts` ayrıca birim test edilir.

Paketleme: marketplace `delix-local`'e ikinci giriş `{ "name": "delix-board", "source": "./plugins/delix-board" }`.
delix girişi `./` olarak kalır; `plugins/` klasörü delix'in hooks/skills yollarına girmez.

## 11. Riskler ve açık noktalar

- Görev bildirimi metninin biçimi (görev kimliği, durum) sürüme göre değişebilir: yedek "sessiz" kuralı var; canlıda
  doğrulanacak.
- metrics.md serbest metin; ayrıştırma en iyi çaba, bulunamayan "ölçülmedi". İleride `/delixcrew:close` STATE'e süre ve kapı
  yazarsa (delix tarafı, ayrı iş) tek kaynak STATE olur.
- `board.py` `waves`'i yalnız liste biçiminde okuyor; nesne biçiminde (LLMPortal) dict anahtarları üzerinde dönüyor ve
  wave numarası kartın kendi `wave` alanından geliyor. delix-board iki biçimi de okur; board.py düzeltmesi ayrı iş.
- Mod API'si erken erişim; delix-board Claude Code 2.1.309'a göre yazılır.
