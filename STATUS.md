# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-26 · Sıradaki K numarası: K827

- **delixcrew:** 0.12.0 (2026-12-26; etiket ve GitHub Release bu PR'ın merge'ünden sonra)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§42, §44, §46, K1–K809 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 42, 44, 46) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Sıradaki bölüm §47; karar numarası yukarıdaki satırda. Numara almadan önce `git fetch` ile
  `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

Son kapanan bölüm §44 (paralel test takımı, T114).

### 43. Uygulayıcı kapılarında bir boşluk (2026-12-26, T112 🔐, yan oturum)

| # | Adım | Durum |
|---|---|---|
| 43.1 | Kart T112 (boy S · Tier 3, dalga 71); architect FIX, security 🔐 HUMAN_APPROVAL, iki tur inceleme prototipte işlendi, eski sürüm ölçümü yapıldı; kapı 1: bakımcı 2026-12-26 | ✔ |
| 43.2 | T112 uygulaması; commit'ten sonra push edilmeden durur | ◻ |
| 43.3 | T113 (belge ve sürüm kartı) hazırlanır; iki PR, merge ve sürüm aynı gün | ◻ |

- **K810** (bakımcı) Boşluk ayrı bir Tier 3 kartla kapatılır; ayrıntı düzeltme çıkana dek yalnız depo dışı notta (K418).
- **K811** (bakımcı) T112, T113 hazır olana dek push edilmez; güvenlik duyurusu sürümden sonra.

### 45. Başarısız test ayrı ve ilk commit (2026-12-26, T115, yan oturum; raporun O4 maddesi)

| # | Adım | Durum |
|---|---|---|
| 45.1 | Kart T115 (boy S · Tier 2, dalga 73); architect FIX, 7 bulgu işlendi, prototip yeşil; kapı 1: bakımcı 2026-12-26 | ✔ |
| 45.2 | Kartın çapaları ve özetleri T113'lü main'e (`1354a09`) göre tazelendi (2026-12-26); 0.12.0 kuruldu, sırada uygulayıcı oturumu | ◐ |
| 45.3 | İnceleme ve kapı 2; README, site ve CHANGELOG satırları sonraki sürüm kartıyla (metinler kartta) | ◻ |

- **K820** (bakımcı) Başarısız testi olan kartta test ilk commit'tir; kuralı hook değil inceleme denetler.
- **K821** (bakımcı) Yalnız sıra yanlışsa P2; test değişiklik olmadan da geçiyorsa düzeltme turu açılır.
- **K822** (bakımcı) Lead kırmızıyı yalnız şüphede ve yalnız o turun testleri için, taban arşivinde görür.
- **K823** (bakımcı) Belge ve site satırları sürüm kartıyla gider; site yayımlanmamış kuralı anlatmaz.
- **K824** (bakımcı) T115, T113'ten sonra uygulanır; güvenlik düzeltmesini bekletmez.

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart: T112 (§43), T115 (§45); 81 kart `accepted`.

**Bakımcıda**
- Raporun kalan kabul önerileri O5, O8: hangisi kart ya da intake öğesi olur (§41.6).
- Claude dizinine başvuru, iki plugin ayrı ayrı (§36.3).
- VS Code'da gerçek pano koşusu ve M1 ölçümü (§31.7, §32.8).
- Güvenlik duyurusu taslakları (§20.5, §29) ve 0.9.0 sonrası bakımcı adımları (§28.5; doğrulanmadı).
- GitHub issue'ları: #100 triage bekliyor; #11 `deferred`, #12 `accepted`, #13 `needs-info`.

**Lead'de**
- T113'ten sonra: Spec L incelemelerinden kalan security notları için tek Tier 3 kart; ayrıntı depo dışı notta (K826).
- Intake, kabul edilmiş ama işe bağlanmamış: I035, I041, I099. Karar bekleyen: I060, I061. Kalan `needs-info` ve `defer`
  öğeleri `docs/delix/intake.json`'da.
- #158 incelemesinden iki düşük not; biri raporda, biri depo dışı notta (§37).

**Canlı denenmedi**
- Gerçek bir kartın Stop gate'i yeni paralel komutla; ilk kart T114'ten sonra dallanan olur (§44).
- Job E'nin kapı 1 öncesi ve tur sınırı çağrıları yalnız metin testinde; ilk gerçek çağrı kendi yarısını kapatır (§46).
- Claude dizini portalının kendi doğrulaması ve davranış eval'leri; başvurudan önce koşulmadı (§36).
- Panonun 0.3.1 hali ve Stop gate'in ortak süre bütçesi (§37, §38).
- Gerçek bir kartta uygulayıcının `app.md`'ye saatleri yazması (§40.7).

**Belge ve test notları**
- delix-board'un TypeScript testleri (`claude plugin test plugins/delix-board`) ne test komutunda ne CI'da (§33);
  CI'da girişsiz çalıştığı doğrulanmadı.
- README ve kullanım sayfaları, skill'in kendisini değiştiren kartın da denendiğini yazmıyor (§39).
- `tests/verify_app_tests.sh`, yolunda `verify-app` geçen ve `scripts/__pycache__` bulunan worktree'de yanlış kırmızı
  verir (§40).

**Doğrulanmadı** (geçmişte açık yazıyor, kapanışı bulunamadı): §7.5, §7.6, §8.7, §9.7 ve §7–§13'teki eski "Açık iş"
listeleri.

## Açık riskler

- [Orta] Harness bileşenleri model nesline bağlı varsayım taşır; "bir bileşeni çıkar" turu her pilotta
  tekrarlanır (K32).
- [Orta] Paralel oturumlar aynı dosyaya, özellikle STATE ve STATUS'a yazabilir; yazmadan önce `git fetch` (§29).
- [Düşük] Paralel test takımı yüklü makinede 250–381 sn sürüyor, sınır 540 sn; sakin makine ölçülmedi (§44).
- [Orta] Stop gate, raporun başında bir soru durumunun adı geçince koşmadan geçebiliyor (I094 `defer`, §33).
- [Orta] Masaüstünde sıradaki dalga kapı 2'den sonra kendiliğinden açılmıyor (I061).
- [Orta] Ayrı mihenk oturumunun salt okunurluğu yalnız plan moduna dayanır (§34).
- [Düşük] Alt ajana giden içerik prompt injection taşıyabilir; inceleyici roller salt okunur kalır.
