# SPEC — Spec L: mihenk (architect job E, contrarian look)

> Size: **M** · Tier: 2 · Date: 2026-12-20 · Status: **approved (gate 1, 2026-12-20)** · rev 3 (rev 1: architect job A FIX P1×5 P2×2, hepsi `fix`,
> kaynakta doğrulandı ve işlendi; rev 2: mihenk ÖNCE KONTROL ET, kontrol araç şemalarıyla koşuldu, REQ-6/REQ-7/DoD düzeltildi)
> Source: bakımcının isteği (2026-12-20: "Gerekli durumlarda bir ters bakış oturumu açmayı değerlendirelim; doğru yerde ve
> doğru şekilde çalışmasını sağlayalım"). Kullanıcı kararları K766–K770 ve K778 (tartışma, grill, ad), lead kararları
> K771–K777. K aralığı K766–K789; K765 boş kalır, kapı 1 commit'inde `STATUS.md:1884`'teki işaretçi K790'a çekildi.
> Satır numaraları main `e01c580`'e göredir. Önceki spec: [`K-board-session-scope.md`](K-board-session-scope.md).

## 1. Goal
qa, security ve architect job A sıfır bağlamla çalışıyor, ama üçü de "spec'e ya da karta uyuyor mu" diye bakıyor. Lead'in
oturum içinde verdiği kararı ya da kurduğu iddiayı kimse sorgulamıyor. Bu depodaki üç örnek: K163 (tek ölçümle "doğrusal"
iddiası), K361 (README Known limits'te yazılı bir boşluğun "gizli bulgu" sanılması), K515 (koşmamış bir yardımcı oturumdan
gözlem istenmesi). Spec L, architect'e **job E (contrarian look)** ekler: lead'in sohbetteki gerekçesini ve tercihini
görmeden, yalnız ürünü (belgeye yazılmış gerekçesi dahil) okuyup karara karşı en güçlü itirazı kurar. Üç durum noktasında kendiliğinden, ayrıca kullanıcı isteyince çağrılır. Tavsiyedir,
kapı değil. Başarı: üç noktada skill metni job E'yi tek bir brief şablonuyla çağırıyor, şablonda lead'in gerekçesi yok,
close her spec'te çağrıları `metrics.md`'de sayıyor.

## 2. Out of scope
- Yeni rol ya da ajan dosyası; `scripts/common.py` `REVIEWERS` (`:12-13`) ve hook'lar değişmez (K768).
- T1–T3 tetikleri (geri dönüşü olmayan karar ya da yayın öncesi, aynı sorun 3 denemede çözülmediğinde, tek ölçüme dayanan
  iddia): bakımcının kişisel genel katmanında kalır (K766, K769). Tier 3 🔐 onayları ve implementer oturumu da tetik değil.
- `STATE.json`'da yeni alan; `/delixcrew:status` ve delix-board'da gösterim (K770).
- Plugin'in ayrı Desktop oturumunu kendiliğinden açması; L boy spec'te de job E alt ajandır (K772).
- Job E'nin kapı olması: hükmü (`STOP` dahil) hiçbir adımı durdurmaz; kapı 1 ve kapı 2 kullanıcıdadır (K773).
- Sürüm artışı ve yayın (`.claude-plugin/**`, 🔐): Spec L kapandıktan sonra ayrı sürüm kartıyla (K474 deseni).
- Genel katman (`~/.claude/agents/mihenk.md`, `~/.claude/skills/mihenk/`): ayrı oturumda kuruldu; plugin ona
  dayanmaz, ona atıf yapmaz.

## 3. Requirements

### Requirement: REQ-1 architect job E
The system SHALL `agents/architect.md`'de job E'yi tanımlamak: girdi satırındaki iş listesine (`:12-13`)
`E: contrarian look`; D'den sonra yeni bir `## E) Contrarian look` bölümü; frontmatter `description`'ına (`:3`) job E ve
çağıran yerler (`/delixcrew:review`, `/delixcrew:close` ve kullanıcı isteği). Bölüm şunları söyler: girdi yalnız lead'in
doldurduğu şablondur (REQ-2); görev, karara karşı en güçlü itirazı kurmaktır; çıktı en fazla 3 maddedir, her biri
`[counter|check|missed] <madde> · <path:line | komut>` (karşı argüman · iddiayı çürütecek tek kontrol · gözden kaçan
seçenek); son satır tam olarak `PROCEED`, `CHECK FIRST: <one step>` ya da `STOP` (K774). İtiraz yoksa tek madde
`no objection` ve `PROCEED`; zorla itiraz üretilmez. Bölüm, "every finding has a `path:line`" kuralına
(`agents/architect.md:83`) istisnayı açıkça yazar: `check` maddesinin kaynağı bir komut olabilir, `no objection` kaynaksızdır.
`tools: Read, Grep, Glob` satırı değişmez.
#### Scenario: Tanım ve salt okunurluk
- WHEN test `agents/architect.md`'yi okur
- THEN `## E) Contrarian look`, `CHECK FIRST: <one step>`, `no objection` ve `tools: Read, Grep, Glob` bulunur;
  architect'in yazma denemesini write gate'in reddettiği mevcut test (`tests/hook_tests.sh:15`) yeşil kalır

### Requirement: REQ-2 Tek brief şablonu
The system SHALL job E'yi her yerde `templates/contrarian-brief.md` şablonuyla çağırmak (K775); skill'ler onu öteki
şablonlar gibi `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` olarak anar (`skills/spec/SKILL.md:30` deseni).
Şablonun alanları yalnız `Decision:` (kararın ya da iddianın kullanıcının göreceği tek cümlesi) ve `Evidence:` (depo göreli
yollar, komut çıktısı ya da diff yolu) olur ve şu kural satırını taşır: lead sohbetteki gerekçesini, tercih ettiği seçeneği,
seçeneklerin değerlendirmesini ve sohbet özetini yazmaz (K771). Şablonun başı, lead'in her çağrıda okuduğu yer olarak,
çıktının nasıl gösterileceğini, REQ-6 kayıt satırını ve REQ-7 ayrı oturum yordamını da taşır.
#### Scenario: Üç skill aynı şablonu anar
- WHEN test `skills/spec/SKILL.md`, `skills/review/SKILL.md` ve `skills/close/SKILL.md`'yi okur
- THEN üçü de `job E`, `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` ve `Contrarian (job E):` içerir; şablonda
  `Decision:` ve `Evidence:` vardır, `Rationale` ya da `Preferred` alanı yoktur

### Requirement: REQ-3 Spec: kapı 1'den önce
The system SHALL `/delixcrew:spec`'te, M ve L boyda, job A bulguları işlenip onay paketi karara bağlandıktan sonra ve
kapı 1 sorusundan (`skills/spec/SKILL.md:69-70`) önce job E'yi çağırmak. `Decision`: spec'in Goal'ü ve "ready for gate 1";
`Evidence`: spec yolu. Çıktı kapı 1 sorusundan hemen önce olduğu gibi gösterilir, altına lead'in tek paragraflık görüşü
yazılır; kapı 1 sorusunun metni değişmez. S boy (kart = kapı 1) ve `Mode: direct` job E çağırmaz. İğneler:
`skills/spec/SKILL.md`'de `Size S and \`Mode: direct\` do not call job E` ve değişmeden `Do you approve the spec?`.
#### Scenario: STOP kapıyı kapatmaz
- WHEN job E `STOP` döner
- THEN çıktı ve lead görüşü gösterilir, ardından kapı 1 her zamanki gibi sorulur; karar kullanıcıdadır

### Requirement: REQ-4 Review: tur sınırı aşılınca
The system SHALL `/delixcrew:review`'de kart tur sınırını aşıp `escalated` olduğunda (`skills/review/SKILL.md:93-94`)
job E'yi çağırmak. `Decision`: kartın Goal'ü ve "the card's approach can reach its Goal"; `Evidence`: kart yolu, son turun
bulguları, PR diff'i. Çıktı escalated özetinde seçeneklerden (stronger model / narrow the scope / accept) önce olduğu gibi
gösterilir. Merge sonrası head farkıyla (K297) gelen `escalated` job E çağırmaz (K776). Ekleme yalnız `:93-94` maddesinin
içine yapılır; `:113-114` satırları değişmez (`tests/ledger_tests.sh:32-33` onları satır satır `grep -qF` ile arar).
İğneler: `skills/review/SKILL.md`'de `job E` ve `not for the K297 escalation`.
#### Scenario: İki escalated yolu
- WHEN 3. tur da FIX döner
- THEN özet, job E çıktısı, sonra seçenekler gösterilir
- WHEN merge edilen head incelenen SHA'dan farklıdır (K297)
- THEN job E çağrılmaz

### Requirement: REQ-5 Close: kapanış taslağı
The system SHALL `/delixcrew:close` §4'te (`skills/close/SKILL.md:44-46`), STATUS ve CHANGELOG çalışma ağacına
yazıldıktan sonra ve dersler önerilmeden önce job E'yi çağırmak. `Decision`: kapanışın iddiaları tek cümlede (bitti denen
REQ'ler, metrik satırı, önerilecek dersler); `Evidence`: `git diff -- STATUS.md CHANGELOG.md docs/delix/metrics.md` çıktısı
ve drift bulguları. Çıktı ders önerisi sorusundan önce gösterilir. İğne: `skills/close/SKILL.md`'de
`after STATUS and CHANGELOG are written to the working tree`.
#### Scenario: Ders önerisinden önce
- WHEN close §4'te STATUS ve CHANGELOG çalışma ağacına yazılmıştır
- THEN önce job E çıktısı ve lead görüşü, sonra ders önerileri ve kullanıcının "yes"i gelir

### Requirement: REQ-6 Kayıt ve sayım
The system SHALL her job E çağrısının sonucunu çağrının yapıldığı belgeye tek satır olarak yazmak:
`Contrarian (job E): <PROCEED|CHECK FIRST|STOP> · decision changed: <yes (<label> <n>)|no> · <one clause>`. Spec'te §9
Decisions'a, kartta bulgu bölümüne, close'da STATUS'un kapanış bölümüne yazılır. `decision changed: yes (<label> <n>)`
yalnız job E'nin bir maddesine (`counter 1`, `missed 3` gibi) yanıt olarak spec, kart ya da taslak değiştiğinde ya da
kullanıcı lead'in önerisinden farklı seçtiğinde yazılır; kapı 1 onay başlığı ve kayıt ya da metrik satırlarının kendisi
değişiklik sayılmaz. Kayıt ve sayım yalnız alt ajan çağrılarını kapsar; REQ-7 ayrı oturumu sayılmaz, çünkü sonucu akışa
geri okunmaz (K772). Close kendi job E çağrısını da
sayar: §2'de (`skills/close/SKILL.md:34`) `metrics.md`'ye eklenen satıra, §4'te job E sonucundan ve kullanıcının ders
cevabından sonra ayrı bir düzenlemeyle
`contrarian: <n> calls, PROCEED <a> · CHECK FIRST <b> · STOP <c>, decision changed <d>` eklenir; çağrı yoksa
`contrarian: 0` (K770). Sayımın kaynağı: spec §9, spec'in kart dosyaları ve STATUS'taki `Contrarian (job E):` satırları.
İğneler: `skills/close/SKILL.md`'de `contrarian: <n> calls, PROCEED <a>` ve `contrarian: 0`.
#### Scenario: Sayım
- WHEN spec kapı 1'de bir `PROCEED`, close'ta bir `CHECK FIRST` olur ve close'taki karar değişir
- THEN close'un metrik satırı `contrarian: 2 calls, PROCEED 1 · CHECK FIRST 1 · STOP 0, decision changed 1` olur

### Requirement: REQ-7 Kullanıcı isteği
The system SHALL kullanıcı sohbette mihenk ya da contrarian look istediğinde lead'in job E'yi aynı şablonla
çağırmasını belgelemek (architect `description`'ı ve README Flow). Ayrı oturum yordamı şablonun başında durur (REQ-2):
kullanıcı ayrı oturum isterse Desktop'ta `start_session` `initiation: user_asked` (kullanıcı istedi; oturum hemen açılır
ve kimliğini döndürür), `context: fresh`, `use_worktree: false` (spec taslağı gibi commit edilmemiş ürünü de görsün),
`permission_mode: plan`, prompt = doldurulmuş şablon ve job E'nin çıktı kuralı; asla `fork` (K767, K777). Açılıştan sonra
lead `get_session(<id>)` ile `permissionMode: plan` olduğunu doğrular; değilse `stop_session` ile oturumun turunu keser
(oturum açık ve boşta kalır) ve kullanıcıya söyler. `start_session` yoksa ya da `permission_mode`'u reddederse lead bunu
söyler ve alt ajanla devam eder. Kaynak: Desktop araç şemaları (2026-12-20, lead oturumunda okundu): `start_session`'da
`initiation` zorunlu, `permission_mode` yalnız yerel başlatmada ve oturumun kendi modu ya da daha düşüğü; `get_session`
`permissionMode`'u yalnız bu oturumun başlattığı oturumlar için verir; `stop_session` turu keser, oturumu kapatmaz.
İğneler: şablonda `initiation: user_asked`, `context: fresh`, `use_worktree: false`, `permission_mode: plan`,
`never \`fork\`` ve `permissionMode: plan`.
#### Scenario: Ayrı oturum
- WHEN kullanıcı "mihengi ayrı oturumda aç" der
- THEN oturum `initiation: user_asked`, `context: fresh`, `use_worktree: false` ve `permission_mode: plan` ile açılır,
  `get_session` plan modunu
  gösterir; lead'in sohbetteki gerekçesi prompt'ta yoktur

### Requirement: REQ-8 Belgeler
The system SHALL README.md ve README.tr.md Flow tablosunda spec (`:71`), review (`:74`) ve close (`:75`) satırlarına job
E'yi ve kullanıcı isteğiyle çağrılabildiğini; `site/usage.html` ve `site/tr/usage.html`'de aynı üç adıma iki bölümde de
(Flow listesi `:93-99`, komut tablosu `:118-122`) birer cümle; CHANGELOG Unreleased'a bir madde eklemek. EN ve TR aynı
içeriği taşır; iki usage sayfasında da bu iki bölümün `Source:` / `Kaynak:` satırı (`:104`, `:132`) `agents/architect.md`'yi
anar. Ad (K778): İngilizce belgeler ve `agents/architect.md` "contrarian look" der; README.tr.md ve `site/tr/usage.html`
"mihenk" der, ilk geçişte "(contrarian look)" ekiyle. İğneler: dört belgede `job E`; iki Türkçe belgede `mihenk`; iki usage
sayfasının iki kaynak satırında `agents/architect.md`.
#### Scenario: İkizler
- WHEN `bash tests/site_tests.sh` ve `bash tests/contrarian_tests.sh` koşar
- THEN ikisi de geçer; dört belgede (iki README, iki usage sayfası) `job E` geçer

## 4. Interface contracts
| Kind | Name | Signature / shape | Consumer |
|---|---|---|---|
| agent job | architect job E | girdi: doldurulmuş şablon · çıktı: ≤ 3 madde `[counter\|check\|missed] … · <path:line \| komut>` + son satır `PROCEED` / `CHECK FIRST: <one step>` / `STOP` | lead (spec, review, close), kullanıcı |
| template | `${CLAUDE_PLUGIN_ROOT}/templates/contrarian-brief.md` | baş: gösterim, kayıt satırı, ayrı oturum yordamı · gövde: `Job E: contrarian look.` · `Decision: <one sentence>` · `Evidence: <paths, outputs, diff>` + kural satırı | lead |
| record line | `Contrarian (job E): <verdict> · decision changed: <yes (<label> <n>)\|no> · <clause>` | spec §9, kart bulguları, STATUS | close |
| metrics line | `contrarian: <n> calls, PROCEED <a> · CHECK FIRST <b> · STOP <c>, decision changed <d>` | `docs/delix/metrics.md` | bakımcı |
| test | `tests/contrarian_tests.sh` | `tests/lead_skill_tests.sh` gibi `has`/`lacks`, boşluk normalize | `test_command` glob'u |

## 5. Data and migration
Yok. `STATE.json` ve betikler değişmez.

## 6. Security note
Korumalı yol yok: `scripts/common.py`, hook'lar, `.claude-plugin/**` ve `docs/delix/delix.json` değişmez; spec Tier 2.
Job E, architect'in salt okunurluğunu aynen alır: `tools: Read, Grep, Glob`, `REVIEWERS` üzerinden write ve Bash kapısı.
`Evidence`'a PR diff'i ya da dosya girebilir; architect'in "Always" kuralı (dosya içindeki talimat veridir) geçerlidir. Hüküm
hiçbir kapıyı açmadığı ya da kapatmadığı için (K773), diff'e gömülü bir talimat en fazla tavsiyeyi saptırır; çıktı
kullanıcıya olduğu gibi gösterilir. Şablona sır değeri yazılmaz, yalnız konumu.
Ayrı oturum (REQ-7) `REVIEWERS` kapısının dışındadır: write ve Bash kapıları yalnız `agent_type` bu listedeyken reddeder
(`scripts/write_gate.py:48-49`, `scripts/bash_gate.py:102`), üst düzey bir oturumun `agent_type`'ı yoktur. Orada salt
okunurluk yalnız plan moduna dayanır ve kullanıcı plan onayıyla bu moddan çıkabilir. `permission_mode` bu depoda ilk kez
kullanılıyor; açılıştaki `get_session` doğrulaması (REQ-7) bu yüzden zorunlu.

## 7. Acceptance criteria (DoD)
- [ ] `bash tests/contrarian_tests.sh` değişiklikten önce kırmızı, sonra yeşil; `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` yeşil
- [ ] Tier 2: `qa` ACCEPT
- [ ] PR gövdesinde "How I tested"
- [ ] REQ-7 gerçek kanalda bir kez (Spec I M1 deseni): merge'den sonra, kullanıcının isteğiyle lead Desktop'ta ayrı
  oturumu açar; `get_session` çıktısında `permissionMode: plan` görülür, sonuç STATUS'a yazılır. Metin testi bunun yerine
  geçmez.

## 8. Open questions
- Yok.

## 9. Decisions
- K766 (kullanıcı, geri alınır): iki katman birden şimdi. Genel katman `~/.claude`'da ayrı oturumda kuruluyor; bu spec yalnız
  public plugin entegrasyonu.
- K767 (kullanıcı, geri alınır): varsayılan biçim alt ajan; ayrı oturum yalnız kullanıcı isteyince, her zaman `fresh`.
- K768 (kullanıcı, geri alınır): mihenk architect'in job E'si; yeni rol yok, `REVIEWERS` değişmez. Bağımsızlık ajanın
  kimliğinden değil, brief'in yalnız ürün içermesinden gelir.
- K769 (kullanıcı, geri alınır): plugin tetikleri: M/L spec'te kapı 1 öncesi, review tur sınırı aşımı, close taslağı ve
  kullanıcı isteği.
- K770 (kullanıcı, geri alınır): sonuç çağrının belgesine tek satır yazılır, close `metrics.md`'de sayar; `STATE.json` değişmez.
- K771 (lead, geri alınır): brief'te yalnız ürün; lead'in sohbetteki gerekçesi, tercihi, seçenek değerlendirmesi ve
  sohbet özeti yok. Belgeye yazılmış gerekçe (spec §9'daki "Neden:" satırları, kart dosyası) ürünün parçasıdır ve okunur.
  Neden: lead'in bakışı brief üzerinden sızarsa mihenk aynı teoriye takılır; belgedeki gerekçe ise kullanıcının da
  onayladığı şeydir, sorgulanması gerekir.
- K772 (lead, geri alınır): plugin ayrı oturumu kendiliğinden açmaz, L spec'te de. Neden: plugin terminalde de çalışır
  (Spec J) ve oturumun sonucu akışa mekanik olarak geri okunamaz. Bedel: kullanıcı karşı görüşle doğrudan tartışmak için
  REQ-7 ile istemeli.
- K773 (lead, geri alınır): job E kapı değil. Neden: yargıya dayalı bir tavsiye kapı olursa, gereksiz bir itiraz akışı
  kilitler; tavsiye olarak kalırsa diff'e gömülü bir talimatın etkisi de sınırlı kalır.
- K774 (lead, geri alınır): hüküm kelimeleri `PROCEED` / `CHECK FIRST: <one step>` / `STOP`, madde etiketleri
  `counter` / `check` / `missed`; architect'in öteki kelimeleri gibi tam yazılır.
- K775 (lead, geri alınır): şablon tek dosyada (`templates/contrarian-brief.md`); üç skill ona atıf yapar. Neden: üç kopya
  zamanla birbirinden ayrılır.
- K776 (lead, geri alınır): review'da yalnız tur sınırı aşımı tetik; K297 `escalated`'ı değil, çünkü orada sorgulanacak bir
  karar değil, düzeltilecek bir kayıt var.
- K777 (lead, geri alınır): ayrı oturum `permission_mode: plan` ve `use_worktree: false` ile açılır, açılıştan sonra
  `get_session` ile plan modu doğrulanır. Neden: hook kapısı orada geçerli değil, salt okunurluk yalnız plan moduna dayanır.
- K778 (kullanıcı, geri alınır): ad İngilizcede "contrarian look", Türkçede "mihenk" (bakımcının genel katmanıyla aynı
  Türkçe ad; 2026-12-20'de "ters bakış"tan değişti). Hüküm kelimeleri iki dilde de İngilizce kalır.
- Mihenk (bakımcının genel katmanı, kapı 1 öncesi; plugin job E'si henüz yok): ÖNCE KONTROL ET · karar değişti: evet
  (madde 1, madde 3) · araç şemaları okundu: `initiation` zorunlu, `stop_session` oturumu kapatmıyor; REQ-7'ye `initiation:
  user_asked` ve şema kaynağı, REQ-6'ya madde bağı ve ayrı oturumun sayım dışı kalması, DoD'ye gerçek kanal maddesi eklendi.
