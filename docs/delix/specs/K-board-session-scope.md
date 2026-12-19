# SPEC — Spec K: delix-board oturuma göre kapsam

> Size: **M** · Tier: 2 · Date: 2026-12-19 · Status: **approved (gate 1, 2026-12-19)** · rev 2 (rev 1: architect job A FIX P1×3 P2×4, hepsi `fix`,
> kaynakta doğrulandı ve işlendi, K759)
> Source: bakımcının isteği (2026-12-19, "delix-board panosu oturuma göre kapsam göstersin"; üç durum). Grill kararları
> K749–K750 (kullanıcı), lead kararları K751–K759. Satır numaraları main `2c8e0c1`'e göredir.

## 1. Goal
Pano bugün her oturumda tüm kartları açıyor; kart oturumu kendi kartını, yan oturum kendi dalını aramak zorunda kalıyor.
Pano, oturumun checkout'una göre üç kapsamdan birini seçsin: **kart** (yalnız kendi kartı), **lead** (bugünkü tam pano),
**yan** (kısa özet ve dalın verify kaydı). Başarı: her kapsamda açılış görünümü doğru, tam panoya geçiş tek tık.

## 2. Out of scope
- `scripts/board.py` ve `/delixcrew:status`: kapsam bir görünüm kuralı, `derive()` çıktısı değişmez; parity fixture'ı
  (`tests/fixtures/board_parity.json`) dokunulmaz (K754).
- Oturum kimliği (`$.session.id()` ile STATE `lead.session` karşılaştırması) kapsama girmez (K749).
- Band, CI turu ve toast kapsamı: bugünkü `selfCard` kuralı aynen kalır (views.tsx:741, ci.ts:57, wait.ts:152).
- Yan oturumda dalın HEAD'i ile verify kaydının `sha`'sını karşılaştırma ("kayıttan sonra commit var").
- Sürüm artışı, CHANGELOG ve `plugins/delix-board/.claude-plugin/**` (korunan yol): ayrı sürüm kartı (K747 deseni).

## 3. Requirements
### Requirement: REQ-1 Kapsam
Snapshot SHALL `scope: 'card' | 'lead' | 'side'` taşır, `readSnapshot` içinde şu sırayla: `selfCard !== null` ise
`card`; oturum checkout'u (`top`) `derive().leads[].path` içindeyse (ana checkout ve R9'un lead saydığı worktree'ler)
`lead`; değilse `side`. Delix olmayan klasörde (`emptySnapshot`) `lead`.
#### Scenario: kart worktree'si
- WHEN oturum checkout'unda `.delix/card` (T104) var
- THEN `scope === 'card'`, `selfCard === 'T104'`
#### Scenario: ana checkout
- WHEN oturum ana checkout'ta, `.delix/card` yok
- THEN `scope === 'lead'`
#### Scenario: kartsız worktree
- WHEN oturum `.delix/card` taşımayan, lead sayılmayan bir worktree'de (ör. `claude/x` dalı)
- THEN `scope === 'side'`
#### Scenario: Desktop lead'inin taze worktree'si (K749'un kabul edilen sonucu)
- WHEN lead oturumu kendi worktree'sinde, STATE henüz değişmemiş ve dal origin'den ayrılmamış (R9 lead saymaz)
- THEN `scope === 'side'`, açılış `ozet`; Pano sekmesi tek tık. Ters yönde STATE'i commit'siz değiştiren yan oturum
  `lead` olur; `git worktree list` başarısızsa `leads` boştur ve ana checkout da `side` olur. Üçü de K749'un sonucu,
  kural değişmez (K759).

### Requirement: REQ-2 Açılış görünümü
Pano ilk etkinleştiğinde (`activate`; `session.start` ya da `session.attach`, hangisi önce gelirse; `rt.isActive`
sonrakini atlar) ve `/delix-board` argümansız çalıştığında (yalnız boş `e.args`) SHALL kapsamın varsayılan
görünümünü seçer: `card` → `kart` ve `selected = selfCard`; `lead` → `pano`; `side` → `ozet`.
4 sn'lik `refresh` görünümü değiştirmez (K752). `/delix-board <görünüm> [Tnnn]` bugünkü gibi o görünümü açar;
bilinmeyen ya da yalnız kart argümanı (`/delix-board T104`) bugünkü gibi görünümü değiştirmez. `defaultView(null)` →
`{ view: 'pano', selected: null }`.
#### Scenario: kart oturumu açılışı
- WHEN kart oturumu başlar
- THEN pane `kart` görünümünde ve T104'ü gösterir; Pano sekmesi seçilince tüm kartlar görünür ve sonraki refresh görünümü
  geri çevirmez
#### Scenario: argümansız komut
- WHEN yan oturumda kullanıcı Pano sekmesindeyken `/delix-board` çalıştırır
- THEN görünüm `ozet` olur; yanıt metni seçilen görünümün adını verir

### Requirement: REQ-3 Kart görünümünde CI satırı
`kart` görünümü SHALL kartın CI satırını gösterir: `ctx.ci[id]` varsa pano'daki satırla aynı `ciText` ve renk; yoksa satır
çıkmaz. (Durum, tur, PR, son rapor ve test bugün zaten bu görünümde.)
#### Scenario
- WHEN T104'ün CI cevabı `ctx.ci` içinde
- THEN kart görünümünde `ciText('T104', checks)` metni bulunur

### Requirement: REQ-4 Özet görünümü
Yeni `ozet` görünümü (sekme etiketi `Özet`, sekmelerin sonunda, kısayol `5`; her kapsamda görünür) SHALL şunları
gösterir: canlı STATE'in lead satırı (`leads.find(l => l.source) ?? leads[0]`: yol ve dal); arşivli olmayan kartlardan
`in_progress`, `in_review`, `fixing` sayıları ve kapı bekleyen kart sayısı
`cards.filter(c => !c.isArchived && c.gates.length > 0).length`; oturum dalının son verify kaydı: `verifications`
içinde `input === branch` ya da `name === branch` olan **son** kayıt (karar, tarih, `report` yolu); eşleşme yoksa
`Bu dal için verify kaydı yok: <dal>`; `branch === null` ise (detached HEAD ya da git dışı) `Dal yok (detached)`.
#### Scenario: kayıtlı dal
- WHEN yan oturumun dalı `claude/github-pages` ve STATE'te bu `input`'lu üç kayıt var
- THEN özet son kaydın kararını (`ACCEPT 🔐` vb.), tarihini ve rapor yolunu gösterir
#### Scenario: kayıtsız dal
- WHEN dal hiçbir kayıtla eşleşmez
- THEN `Bu dal için verify kaydı yok: <dal>` görünür; Pano, Kart, Ölçüm sekmeleri yerinde
#### Scenario: dal yok
- WHEN oturum checkout'u detached HEAD'de
- THEN `Dal yok (detached)` görünür
#### Scenario: sayılar
- WHEN fixture'da arşivli olmayan kartların durumları ve kapıları belli
- THEN özetteki dört sayı formülle hesaplananla aynı (test beklenen sayıları fixtures.ts'ten yazar)

## 4. Interface contracts
| Kind | Name | Signature / shape | Consumer |
|---|---|---|---|
| type | `Snapshot.scope` | `'card' \| 'lead' \| 'side'` | register.tsx, views.tsx |
| type | `Snapshot.branch` | `string \| null`: `trees` içinde `path === top` olanın `branch`'ı; `''` (detached) ya da bulunamazsa null | views.tsx `ozet` |
| type | `Verification.input`, `Verification.report` | `string \| null`; `parseState` STATE'in `input` ve `report` alanlarından okur (parse.ts:145-155) | views.tsx `ozet` |
| type | `View` | `'pano' \| 'bekleme' \| 'kart' \| 'olcum' \| 'ozet'` | register.tsx `ARG_VIEWS` (`ozet`, `özet`) |
| function | `defaultView(snap: Snapshot \| null): { view: View; selected: string \| null }` | saf; REQ-2 tablosu | register.tsx `activate`, `command.run` |
| atom | `snapshot` | şekil değişir: `shape: 'snapshot-7'` → `'snapshot-8'` | register.tsx |

Dosyalar: `plugins/delix-board/hooks/{data.ts,parse.ts,views.tsx,register.tsx}`, `types/index.d.ts`, `tests/board.test.tsx`
(ya da yeni `tests/scope.test.tsx`), `tests/fixtures.ts`, `README.md` (görünüm tablosu, satır 54 civarı), `docs/spec/delix-board.md` (sekme sayısı ve kısayollar, satır 149–150, 302).
Design system: yeni bileşen yok; mevcut `gfx.tsx` kiti (`k.icon`, `sectionHead`, renk sabitleri) kullanılır.

## 5. Data and migration
Dosya biçimi değişmez; STATE, kart ve verify kaydı salt okunur. Atom şekli `snapshot-8` olur (eski önbellek okunmaz).

## 6. Security note
Korunan yol yok (Tier 2). Pane salt okur, komut çalıştırmaz; yeni bir dosya ya da süreç okuması eklenmez (dal adı zaten
`worktrees()` çıktısında). Özette gösterilen dal adı ve rapor yolu `cut()` ile kesilir.

## 7. Acceptance criteria (DoD)
- [ ] Her REQ senaryosu için harness testi (`claude-code/testing`, mevcut `world()`/`fixtures.ts` deseni); üç kapsamın
      her biri için en az bir pane mount testi (açılış görünümü ve içerik). Doğrulama: `claude plugin test
      plugins/delix-board` (TS harness; `test_command` ve `board_tests.sh` bunu koşmaz), `bash tests/board_tests.sh`
      ve `test_command` → hepsi geçer.
- [ ] `qa` ACCEPT (Tier 2).
- [ ] Üç kapsamda gerçek pane ekran görüntüsü (lead adımı, merge sorusundan önce; dal sürümü `--plugin-dir` ile yüklenir;
      yolu PR'da) (K756).
- [ ] PR gövdesinde "How I tested"; merge bakımcıda.

## 8. Open questions
- Yok.

## 9. Decisions
- **K749** (kullanıcı, geri alınır) Lead ile yan oturum ayrımı checkout'a göre: ana checkout ve `derive()`'ın lead
  saydığı worktree'ler (R9) tam pano; oturum kimliği kullanılmaz. Neden: VS Code ve terminalde lead kaydı yok
  (`Lead check: skipped`), Desktop `local_…` kimliğinin `$.session.id()` ile eşleştiği doğrulanmadı.
- **K750** (kullanıcı, geri alınır) Yan oturum açılışta yeni `Özet` sekmesini görür; tüm sekmeler yerinde, tam pano tek
  tık. Kart oturumundaki "tüm pano" geçişi de aynı desen: mevcut Pano sekmesi.
- **K751** (lead, geri alınır) Kapsam `readSnapshot`'ta bir kez hesaplanır, görünümler yalnız okur (AX: tek yer).
- **K752** (lead, geri alınır) Varsayılan görünüm yalnız etkinleşmede ve argümansız komutta uygulanır; refresh kullanıcının
  sekme seçimini ezmez.
- **K753** (lead, geri alınır) Kart görünümünün Önceki/Sonraki düğmeleri kart oturumunda da kalır; "yalnız o kart"
  açılış görünümüdür, kilit değil.
- **K754** (lead, geri alınır) `board.py` değişmez: "aynı kurallar" notu (board.py:311, data.ts `derive`) `derive()`
  çıktısı içindir; kapsam yalnız pane'in görünüm seçimi. `/delixcrew:status` lead aracıdır, tam tablo kalır.
- **K755** (lead, geri alınır) Verify eşleşmesi `input === branch || name === branch`, son kayıt kazanır; STATE'te dal
  alanı yok, `input` dal ya da `PR #n` taşıyor (8 kaydın 4'ü dal).
- **K756** (lead, geri alınır) Ekran görüntüsü lead'in işi: kart birleşmeden önce dal sürümü yerel olarak yüklenip üç
  checkout'ta (ana, kart worktree'si, kartsız worktree) çekilir; harness render'ı kanıt sayılmaz.
- **K757** (lead, geri alınır) Tek kart (T104, frontend, Tier 2): dosyalar tek eklentide ve birbirine bağlı; paralel kart
  çakışır.
- **K758** (lead, geri alınır) Argümansız `/delix-board` yanıtı bugün görünüm ne olursa olsun "(Pano)" diyor
  (register.tsx:238); REQ-2 ile seçilen görünümün adı yazılır.
- **K759** (lead, geri alınır) Architect job A rev 1'in yedi `fix` bulgusu işlendi: `Verification.input/report` ve
  parse.ts sözleşmede; Desktop lead'inin taze worktree'sinde `side` K749'un kabul edilen sonucu olarak senaryoda (kuralı
  `top === root` ile genişletmek işe yaramaz: `chooseRoot` eşitlikte oturumun kendi checkout'unu seçer, her kartsız
  worktree lead olurdu); kapı sayısı formülü, lead satırı `source`, detached dal, argüman kuralı, ilk etkinleşme.
- **K760** (lead, geri alınır) Architect job B'nin beş `fix` bulgusu işlendi: TS harness komutu DoD'da; REQ-2 açılış
  görünümünü değiştirdiği için `board.test.tsx`'teki üç mevcut test (250–260, 262–268, 885–893) mount'tan sonra birer
  `tab-pano` basışı alır (kartta açıkça listeli, başka mevcut test değişmez); `docs/spec/delix-board.md` dosya
  listesinde; `selected` yalnız null değilse yazılır; boş `leads` için `Lead satırı yok`. Lead prototipi yapılmaz:
  kart M boy ve kod kartı, temel sayıyı (N) uygulayıcı 1. adımda kaydeder.
- **K761** (lead, geri alınır) T104 tur 0'da `NEEDS_CONTEXT`: `board.test.tsx`'te `gitWorld(PARITY.raw)` kullanan üç test
  daha (694, 803, 942) Özet'le açılıyor. Neden ölçüldü: parity raw `source`'u elle `lead-c` veriyor, canlı görünüm
  `chooseRoot` ile daha yeni commit'li `lead-b`'yi seçiyor; lead-c'yi lead yapan `by` kaydı yalnız kendi STATE'inde,
  canlıda `side` (K749'un sonucu, ürün hatası değil). Bu üç teste de birer `tab-pano` basışı (K760 ile aynı); kart
  numstat beklentisi `6 0`.
- **K762** (kullanıcı, 2026-12-19, geri alınır) Sürüm kartı T105 delix-board'u 0.2.2'den **0.3.0**'a taşır (minor):
  T104 bir görünüm (Özet, `/delix-board ozet|özet`) ve yeni saklanan şekil (`snapshot-8`) ekledi; T099 D1 kuralı ve
  Spec H'nin 0.2.0'ı. Kök delixcrew 0.9.1 kalır; etiket ve Release yok.
