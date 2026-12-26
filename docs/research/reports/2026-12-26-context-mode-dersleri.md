# context-mode incelemesi: delixcrew için dersler

- **Tarih:** 2026-12-26 · **Durum:** araştırma raporu; architect'in bulgularıyla düzeltildi (§11); öneriler karar
  değildir
- **İncelenen:** [mksglu/context-mode](https://github.com/mksglu/context-mode), commit `8733ce4b` (2026-12-26), sürüm 2.2.25
- **Bizim taban:** delixcrew 0.11.1, main `376e3c9`
- **Yöntem:** repo geçici klasöre klonlandı ve yalnız okundu; kodu çalıştırılmadı. README, mimari kararlar, hook ve politika
  kaynağı, test, ölçüm, CI, sürüm ve issue akışı tarandı. Derlenmiş paketler, medya ve ham ölçüm dosyaları satır satır
  okunmadı. Aşağıdaki `dosya` adları, aksi yazılmadıkça context-mode reposuna aittir.
- **Etiketler:** [ölçüldü] bu incelemede ölçüldü · [okundu] kaynakta görüldü · [onların ölçümü] tekrarlanmadı

## 1. Sonuç

1. **En değerli yanı ürünü değil, mühendislik disiplini.** Architect'in kabul ettiği beş iş: kısa durum
   sayfası (O1), paralel test (O2), kırmızı testin ayrı commit'i (O4), sürümde eval satırı (O5), salt-okur `gh api`
   çağrısına izin (O8). Yanına CI'da gerçek gitleaks ekleniyor (§11).
2. **context-mode'u delixcrew'un parçası yapmayalım.** Bayt tasarrufu gerçek, oturum maliyeti kazancı kanıtlı değil;
   hook'ları bizim kapıların baktığı araç çağrılarını değiştiriyor.
3. **Fikir alınır, kod alınmaz.** Lisans Elastic License 2.0; bizim repo MIT.

## 2. context-mode nedir

11 kodlama ajanı için yerel plugin. Büyük araç çıktısını bağlama sokmaz: tam çıktıyı yerel SQLite dizinine yazar, ajana
ilgili parçayı ve kalana giden yolu verir. Compaction'dan sonra 2.048 baytlık bir durum bloğunu geri koyar.

| Gösterge | Değer |
|---|---|
| Yıldız / fork | 44.574 / 2.931 (2026-12-26) |
| Commit | 5.306 toplam; son 30 günde 526 |
| Aralık 2026 sürümü (`next` hariç) | 21 |
| Katkı modeli | PR kapalı, yalnız issue; değişikliği tek bakımcı yazar |
| Test | 34 birim test dosyası, 2.624 test adı (`docs/architecture/TEST-LAYOUT.md`) |

## 3. Tasarruf iddiası: başlık ile kendi ölçümü aynı şeyi söylemiyor

README başlığı "%99,4 daha az çıktı baytı" der. Bu, 10 KB üstü 36 satırın medyanıdır ve yalnız **araç çıktısını** ölçer.
Aynı reponun canlı A/B koşusu **oturum tokenını** ölçer (`bench/live/results/ab-final3.json`, 2026-10-21, Sonnet 5.5,
düşük effort, görev başına 3 koşu) [onların ölçümü]:

| Görev grubu | Plugin'siz, medyan token | v2 ile | Fark | Liste fiyatı, toplam |
|---|---:|---:|---:|---|
| Küçük (15 oturum/kol) | 36.183 | 38.203 | +%5,6 | 0,313 → 0,346 USD |
| Büyük çıktılı (12 oturum/kol) | 56.624 | 57.948 | +%2,3 | 0,612 → 0,346 USD |

- Araç çıktısı büyük görevlerde 4.608 bayttan 565 bayta iniyor; oturum tokenı inmiyor.
- Büyük görevlerde dolar maliyeti düşük çıkmış; ama önceki koşular küçük ve sonuçlar oynak. Kendi değerlendirmeleri de
  "sonuçlanmadı" diyor (`bench/evidence/comparison/README.md`).
- Bu ölçüm 2.0 öncesi bir derlemeye ait; 2.2.25 için canlı A/B bulunamadı.
- Plugin'in sabit yükü oturum başına yaklaşık 2.000 token.
- 5.101 yerel değiştirmede, tam `Read` çıktılarının %44'ü sonradan bütünüyle yeniden okunmuş; Bash'te oran %0,03
  (`docs/architecture/adr/0027-replace-policy.md`).

**Ders:** ara ölçü (bayt) iyileşirken asıl ölçü (görev maliyeti) yerinde sayabilir.

## 4. Alınacaklar

### O1. STATUS.md kısa bir durum sayfası olsun, geçmiş arşive gitsin

- **Onlarda:** durum bloğu 2.048 bayt; uzun satır kesilmez, tam kayda giden işaretçi olur
  (`docs/architecture/adr/0009-compaction-and-memory.md`).
- **Bizde:** `STATUS.md` 276.061 bayt, 2.101 satır [ölçüldü]. `start` skill'i her işte onu okutuyor. Başındaki özet
  2026-12-02 tarihli ve sürümü 0.8.0 gösteriyor; gerçek sürüm 0.11.1.
- **Sonuç:** lead ilk sayfada eski bilgiyi okuyor ya da çok token harcıyor.
- **Öneri:** en fazla 8 KB'lık güncel sayfa (sürüm, açık iş, sıradaki K numarası, açık risk). Bugünkü dosya, içeriği hiç
  değişmeden `STATUS-history.md` olur; bölümlere ayrılmaz, çünkü başka belgeler `STATUS.md:<satır>` diye atıf veriyor.
  Bir test boyutu ve sürümün `plugin.json` ile aynı olduğunu denetler.
- **Boy:** S (bu repo) · M (plugin kuralı olarak)

### O2. Test kümesi sınırlı paralel koşsun

- **Onlarda:** test dosyaları paralel; en uzun dosya bilinen sınır (`docs/architecture/TEST-LAYOUT.md`).
- **Bizde:** 38 dosya sırayla koşuyor. CI'da yaklaşık 4 dk 34 sn. Stop gate'in toplam süresi 540 sn ve `I085` yük
  altında bu sınırın aşıldığını yazıyor.
- **Ölçüm:** Mac'te, main'in temiz kopyasında 6 paralel işle 38/38 yeşil, 136 sn, yük ortalaması 12,6 [ölçüldü, 1 koşu].
  Aynı makinenin kayıtlı sıralı süreleri 392, 422, 464 ve yüksüz 477–561 sn (`STATUS.md:1652`, `:1876`, `:1857`). 464 sn'ye
  göre yaklaşık 3,4 kat hızlı; koşular farklı günlerde ve farklı dosya sayısıyla yapıldı.
- **Risk:** zamanlama testleri yük altında kırılabilir (`I050`, `I086`). Karardan önce en az 5 paralel koşu gerekir.
- **Boy:** S, ama `.github` korumalı yol: Tier 3. `delix.json`'daki test komutunu uygulayıcı hiç yazamaz; o adım lead'in.
  Komut değişince bakımcı Stop gate onayını kendi terminalinde yeniler.

### O3. CI'ya macOS ve Python 3.9 eklensin

- **Onlarda:** 3 işletim sistemi × 2 Node sürümü (`.github/workflows/ci.yml`).
- **Bizde:** yalnız Ubuntu ve Python 3.12.3. README "3.9 ile denendi" diyor, bunu sürekli denetleyen bir iş yok.
- **Ölçüm:** 6 test dosyası Mac'te 3.9.6 ve 3.13.13 ile yeşil [ölçüldü]; kalan 32 dosya bu
  incelemede koşulmadı. Tam takım iki sürümle de daha önce elle koşulmuş (`STATUS.md:984`, `:1224`).
- **Öneri:** Ubuntu'daki işe ek olarak bir macOS + Python 3.9 işi.
- **Boy:** S, Tier 3 (`.github/**`)

### O4. Kırmızı test ayrı commit olsun

- **Onlarda:** son 30 günde en az 66 test commit'i başlığında "red for" diyerek önce başarısız testi ekliyor; düzeltme ayrı commit'te.
- **Bizde:** uygulayıcı kırmızı çıktıyı not ediyor, ama `qa` bunu commit geçmişinden doğrulayamıyor.
- **Öneri:** kart başına önce `T<nnn>: test …`, sonra uygulama commit'i. Lead gerekirse ilk commit'te testi koşup kırmızıyı
  görür. Squash merge main'i temiz tutar; ayrım PR'da kalır.
- **Boy:** S (`implement`, `qa`, kart şablonu)

### O5. Davranış eval'leri neyi kapsadığını bilsin, atlanınca görünsün

- **Onlarda:** her canlı vaka `covers` ile dosya yolu taşır; yalnız değişen yolların vakaları koşar
  (`e2e/live/run.mjs:45`). Sürüm skill'i üst üste 3 atlamada durur.
- **Bizde:** 6 eval var, ücretli olduğu için yerel. Son üç sürüm kartında (T109–T111) eval sözcüğü hiç geçmiyor
  [ölçüldü]; yerel sonuç klasörünün son değişikliği 2026-11-03. Skill metni değişince hangi eval'in gerektiği yazılı
  değil.
- **Öneri:** her eval'e `covers`; sürüm kartına zorunlu tek satır: "eval: koştu (…) / atlandı, neden, üst üste n".
- **Onların hatası:** sayaç yalnız metinde, koşucu atlamada başarı kodu döndürüyor. Bizde satırı betik denetlemeli.
- **Boy:** S

## 5. Uyarlanacaklar

### O6. Salt-okunur `doctor`

- **Onlarda:** tek tablo: `Check · Status · Detail · Fix`; her FAIL satırı düzeltme komutunu verir.
- **Bizde değeri:** hangi hook kopyasının çalıştığı (K371), kurulu sürüm, Python, `gitleaks` ve `gh` sürümü, Stop gate
  onayı, `delix.json` ve `STATE.json` geçerliliği, kayıtlı lead bugün ayrı ayrı elle bakılıyor.
- **Sınır:** hiçbir şeyi düzeltmez, yalnız komutu gösterir; proje adı ve yolu geri bildirime taşımaz.
- **Boy:** M

### O7. Kapılar için sabit tohumlu fuzz testi

- **Onlarda:** ajan başına varsayılan 500 rastgele girdi, 8 sabit tohum, adlandırılmış eski hatalar
  (`tests/prd10-hook-fuzz.test.mjs`).
- **Bizde:** `tests/` içinde kapılara rastgele girdi veren bir test bulunamadı; tohumlu üreticiler yalnız sahte token üretiyor.
- **Öneri:** iki değişmez: (1) kapı her girdide süresinde geçerli karar verir; (2) reddedilen komut, anlamı aynı kalan
  yazım değişikliğinde de reddedilir. İkincisi onlarda yok; ama README'de yazılı bilinen sınırlarda (K220, K389, K390)
  kırmızı verir, bu yüzden o sınırlar testin dışında tutulmalı.
- **Boy:** M

### O8. Salt-okur `gh api` çağrısı reddedilmesin

- **Onlarda:** red, ajanın aynen yapabileceği çağrıyı verir (`src/core/policy/decide.ts:114`). Bizde push mesajlarının çoğu
  bunu yapıyor; geri bildirim kuralınınki yapmıyor. Asıl kusur ise mesajda değil, kuralın koşulunda.
- **Bugünkü olay:** başka bir reponun issue'larını yalnız **okuyan** bir `gh api` çağrısı "geri bildirimi yalnız kullanıcı
  gönderir" diye reddedildi. Kural, komutta "delixcrew" geçmesine ya da oturumun remote'una bakıyor; okuma ile yazmayı
  ayırmıyor (bizim `bash_gate.py:54-63`). README ise yalnız yazan çağrıları sayıyor.
- **Öneri:** çağrı yalnız yazma biçiminde reddedilsin. `I013`'ten ayrı bir intake öğesi olur.
- **Boy:** S, Tier 3 (`bash_gate.py`)

### O9. Ölçüm kaydı kalıbı

- **Onlarda:** kural koşudan önce yazılır; sonuçta sürüm, commit, örnek sayısı, yayılım ve "bu ölçüm neyi göstermez" bulunur
  (`bench/RESULTS.md`).
- **Bizde:** STATUS §30 (K668–K670) kuralı önceden yazdı, kol başına koşu sayısını ve sınırları verdi. Eksik olan ortak
  şablon.
- **Öneri:** ücretli karşılaştırmalara dört satır: önceden yazılan kural · n ve yayılım · sürüm ve commit · neyi göstermez.
- **Boy:** S

### O10. Sayılabilir belge iddiaları koda bağlansın

- **Onlarda:** README'deki sayıların bir kısmı test içinde ölçüm dosyasından okunur (`tests/0014-repo-hygiene.test.mjs`).
- **Bizde:** 95 intake öğesinin 25'inin başlığı belge, site ya da spec metniyle ilgili [ölçüldü, başlık taraması].
- **Öneri:** yalnız sayılabilir olanlar: skill, rol, hook ve betik listesi README EN/TR ve sitede aynı mı. Düzyazı davranış
  iddiaları için test yazılmaz.
- **Boy:** S

## 6. Önce ölçülecek

**O11. Compaction sonrası kart bloğu.** Uzun kart ya da lead oturumunda kart yolu, izinli dosyalar, son kırmızı komut ve açık
bulguları geri koyan bir hook. Onların kanıtı karışık: basit kümede beş kolun hepsi 7/10; zor kümede plugin'siz %72,2,
plugin'le %100 [onların ölçümü]. Bizde bu bilgi zaten diskte (`.delix/card`, `report.md`, `STATE.json`). Bir lead
oturumunda iki compaction kayıtlı (`STATUS.md:1330`), kart oturumları için sayım yok. Önce son kart oturumlarında compaction sayılmalı ve ardından kural ihlali olup olmadığına bakılmalı. Olay yoksa yapılmaz.

## 7. Alınmayacaklar

| Ne | Neden |
|---|---|
| context-mode'u bağımlılık ya da önerilen eklenti yapmak | Oturum maliyeti kazancı kanıtlı değil; hook'ları büyük Read ve WebFetch'i reddedip kendi aracına yönlendiriyor, büyük Bash çıktısını değiştiriyor; "sandbox" güvenlik sınırı değil, kendileri de böyle yazıyor |
| Yerel arama dizini ve olay günlüğü | Durumumuz zaten düz dosyada ve git'te; ikinci bir gerçek kaynağı olur, günlükte sır temizliği bulunamadı |
| Issue botu ve `fixed-on-main` etiketi | Repomuzdaki 12 issue'nun hepsi bakımcının; talep yok |
| PR'sız, doğrudan main akışı | İkinci insan kapımız PR merge |
| "Çalışma zamanında hiç regex yok" kuralı | Bizde süre testi var; toptan yeniden yazım gerekçesiz |
| 11 ajan desteği | Kapsam dışı |

## 8. Bizde zaten daha sıkı olanlar

- GitHub action'ları commit SHA ile sabit; onlarda `@v4` gibi etiketle, kilit dosyası da yok.
- Kapı çökünce karar tutarlı: reddet. Onlarda bozuk ayrıştırmada kural eşleşmiyorsa izin var.
- Yazan ile inceleyen ayrı; iki insan kapısı var.

## 9. Onların hatalarından uyarılar

- README "hook hatasında her zaman izin verilir" diyor; kod kabuk, arama ve web çağrısını reddediyor
  (`src/core/hooks/fallback.ts:201`).
- Sürüm skill'i artık olmayan dalı ve test aracını anlatıyor (`.claude/skills/release/SKILL.md`).
- Hook hedefi 40 ms, ölçüm 41 ms; bunu "FAIL" diye yazmışlar. Bizim ölçümümüz: `bash_gate` 54 ms, `write_gate` 46 ms,
  boş Python 22 ms (medyan, 40 koşu) [ölçüldü]. Hızlandırma işi gerekmiyor.

## 10. Önerilen sıra

- **Hazırlık (lead):** 5 paralel test koşusu · O8 için yeni intake öğesi · `I085`'e süre kanıtı.
- **Dalga 1 (paralel):** O1 · O2 ve CI'da gitleaks (Tier 3) · O4.
- **Ara adım:** lead `delix.json`'daki test komutunu değiştirir, bakımcı yeni komutu kendi terminalinde onaylar.
- **Dalga 2:** O8 (Tier 3); README'ler O1 ile ortak olduğu için sıralı.
- **Dalga 3:** sürüm kartı ve O5.
- **Bekleyen:** O3, O6, O7, O9, O10. **Önce ölçüm:** O11.

## 11. Architect değerlendirmesi

`delixcrew:architect`, 2026-12-26, salt okunur, tek tur. Raporun ilk hâline hüküm: **FIX**. Lead kilit
bulguları kaynağında kontrol edip yukarıya işledi; düzeltilmiş hâl ikinci kez okutulmadı. Tablo kısaltılmıştır.

| # | Karar | Boy | Tier | Gerekçe |
|---|---|---|---|---|
| O1 | accept | S | 1 | Başlık 0.8.0'da kalmış; dosya Read aracının 256 KB sınırını aşıyor |
| O2 | accept, önce 5 yeşil paralel koşu | S | 3 | Sıralı koşu 540 sn sınırına yakın; I085'i kapatır, I050 ve I086'ya dokunur |
| O3 | defer | S | 3 | Tam takım Mac'te iki Python sürümüyle elle koşuluyor; CI'nın asıl boşluğu gitleaks |
| O4 | accept | S | 2 | Uygulayıcıya kırmızı çıktıyı not etmesi söyleniyor, ama rapor şablonunda yeri yok |
| O5 | accept, daraltılmış | S | 2 | CHANGELOG'da sürüm başına tek satır yeter; `covers` seçicisi erken |
| O6 | defer | M | 2 | Yeni komut yüzeyi, ayrı spec ister |
| O7 | defer, O2'den sonra | M | 2 | İkinci değişmez yazılı sınırlarla çelişiyor |
| O8 | accept | S | 3 | Okuma çağrısı da reddediliyor |
| O9 | defer | S | 1 | Kalıp §30'da zaten uygulanmış |
| O10 | defer | S | 1 | Yanlış bir sayılabilir liste örneği gösterilmedi |
| O11 | needs-info | M | 2 | Kart oturumlarında compaction sayımı yok |

**İlk hâlin kaçırdığı iki ders**

1. **Atlanan test görünür olmalı.** Onlar bir araç kurulamazsa işi düşürüyor (`.github/workflows/ci.yml:102`). Bizim CI'da
   gitleaks kurulu değil: son main koşusunun günlüğünde iki yerde "real gitleaks: skipped, not on PATH" yazıyor ve iş
   yeşil [ölçüldü]. Öneri: gitleaks'i sabit sürüm ve SHA-256 ile kurmak, CI'da yoksa kırmızı vermek.
2. **CI'nın hiç koşmadığı test kümesi.** delix-board'un TypeScript testleri ne test komutunda ne CI'da
   (`STATUS.md:1768`). Önce `claude plugin test` komutunun CI'da girişsiz ve ücretsiz çalıştığı denenmeli [doğrulanmadı].
