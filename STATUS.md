# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-26 · Sıradaki K numarası: K810

- **delixcrew:** 0.11.1 (2026-12-26, etiket ve GitHub Release yayında)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§41, K1–K808 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 41) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Bölümler §42'den, kararlar K809'dan sürer. Numara almadan önce `git fetch` ile `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

### §42. Kısa STATUS.md (2026-12-26, kartsız, bakımcı isteği)

**Hedef:** lead'in her işte okuduğu sayfa kısa ve güncel olsun
([rapor](docs/research/reports/2026-12-26-context-mode-dersleri.md), O1).

| # | Adım | Durum |
|---|---|---|
| 42.1 | Eski dosya bayt bayt aynı içerikle `STATUS-history.md`; bu sayfa; `tests/status_tests.sh`; README ve site kaynakları | ✔ |
| 42.2 | Doğrulama, PR ve merge (merge bakımcıda) | ◐ |

- **K809** (bakımcı, geri alınır) Geçmiş bölümlere ayrılmaz ve kökte durur, çünkü spec, kart ve betikler satır numarası
  ve § ile atıf veriyor. Plugin'in genel kuralı değişmedi; bu düzen yalnız bu repoda.

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart yok (80 kart `accepted`).

**Bakımcıda**
- Raporun kalan kabul önerileri O2, O4, O5, O8: hangisi kart ya da intake öğesi olur (§41.6).
- Claude dizinine başvuru, iki plugin ayrı ayrı (§36.3).
- VS Code'da gerçek pano koşusu ve M1 ölçümü (§31.7, §32.8).
- Güvenlik duyurusu taslakları (§20.5, §29) ve 0.9.0 sonrası bakımcı adımları (§28.5; doğrulanmadı).
- GitHub issue'ları: #100 triage bekliyor; #11 `deferred`, #12 `accepted`, #13 `needs-info`.

**Lead'de**
- Spec L kapanışı, `/delixcrew:close` (§34.12); metrik kaydı yok.
- Intake, kabul edilmiş ama işe bağlanmamış: I035, I041. Karar bekleyen: I060, I061. Kalan `needs-info` ve `defer`
  öğeleri `docs/delix/intake.json`'da.
- Spec L'den kalan intake notları (§34.11b): atıf hatası duruyor (`skills/intake/SKILL.md`), diğerleri doğrulanmadı.
- #158 incelemesinden iki düşük not; biri raporda, biri depo dışı notta (§37).

**Canlı denenmedi**
- Panonun 0.3.1 hali ve Stop gate'in ortak süre bütçesi (§37, §38).
- Gerçek bir kartta uygulayıcının `app.md`'ye saatleri yazması (§40.7).

**Belge ve test notları**
- README ve kullanım sayfaları, skill'in kendisini değiştiren kartın da denendiğini yazmıyor (§39).
- `tests/verify_app_tests.sh`, yolunda `verify-app` geçen ve `scripts/__pycache__` bulunan worktree'de yanlış kırmızı
  verir (§40).

**Doğrulanmadı** (geçmişte açık yazıyor, kapanışı bulunamadı): §7.5, §7.6, §8.7, §9.7 ve §7–§13'teki eski "Açık iş"
listeleri.

## Açık riskler

- [Orta] Harness bileşenleri model nesline bağlı varsayım taşır; "bir bileşeni çıkar" turu her pilotta
  tekrarlanır (K32).
- [Orta] Paralel oturumlar aynı dosyaya, özellikle STATE ve STATUS'a yazabilir; yazmadan önce `git fetch` (§29).
- [Orta] Yüklü makinede tam test kümesi Stop gate'in 540 sn sınırını aşabilir (I085, §29).
- [Orta] Masaüstünde sıradaki dalga kapı 2'den sonra kendiliğinden açılmıyor (I061).
- [Orta] Ayrı mihenk oturumunun salt okunurluğu yalnız plan moduna dayanır (§34).
- [Düşük] Alt ajana giden içerik prompt injection taşıyabilir; inceleyici roller salt okunur kalır.
