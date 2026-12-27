# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-27 · Sıradaki K numarası: K844

- **delixcrew:** 0.12.0 (2026-12-26; etiket `v0.12.0` `1354a09`'da, GitHub Release aynı gün)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§46, K1–K838 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 46) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Sıradaki bölüm §48; karar numarası yukarıdaki satırda. Numara almadan önce `git fetch` ile
  `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

### 47. Raporun son iki önerisi, O8 ve O5 (2026-12-27, T116 🔐, yan oturum)

| # | Adım | Durum |
|---|---|---|
| 47.1 | Kart T116 (boy S · Tier 3, dalga 74) ve intake I100; architect ve security okudu, bulgular prototipte işlendi | ✔ |
| 47.2 | Kapı 1: kart onayı, bakımcı 2026-12-27; I100 kararı bekliyor | ✔ |
| 47.3 | Uygulama, inceleme, kapı 2 | ◐ |

- **K839** (bakımcı) `lead.py check` yan oturumu reddettiği için kayıtlar bakımcının onayıyla bu dalda yazıldı; kayıtlı
  lead değişmedi.
- **K840** (bakımcı) O8 ve O5 tek kart ve tek PR olur.
- **K841** (lead, geri alınır) O8 izin listesidir: yalnız tek ve düz bir okuma çağrısı geçer, her başka biçim reddedilir.
- **K842** (lead, geri alınır) Eval satırı 0.12.0'dan sonraki sürümlerde zorunlu; sayaç 1'den başlar, üst sınır yok.
- **K843** (bakımcı) T116 uygulayıcı oturumu olmadan bu oturumda, kart ve değişiklik tek PR'da (T113 gibi).

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart T116; 84 kart `accepted`.

**Bakımcıda**
- I100 kararı ve T116 için kapı 2 (§47).
- Claude dizinine başvuru, iki plugin ayrı ayrı (§36.3).
- VS Code'da gerçek pano koşusu ve M1 ölçümü (§31.7, §32.8).
- Güvenlik duyurusu taslakları (§20.5, §29) ve 0.9.0 sonrası bakımcı adımları (§28.5; doğrulanmadı).
- GitHub issue'ları: #100 triage bekliyor; #11 `deferred`, #12 `accepted`, #13 `needs-info`.

**Lead'de**
- Sonraki sürüm kartı: T115'in README, site ve CHANGELOG satırları (metinler `docs/delix/tasks/T115-red-commit.md`'de,
  §45); T116 birleşirse onunkiler ve ilk `Evals:` satırı (§47).
- Sırada: Spec L incelemelerinden kalan security notları için tek Tier 3 kart; ayrıntı depo dışı notta (K826).
- Intake, kabul edilmiş ama işe bağlanmamış: I035, I041, I099. Karar bekleyen: I060, I061. Kalan `needs-info` ve `defer`
  öğeleri `docs/delix/intake.json`'da.
- T112 incelemesinden bir Low, depo dışı notta (K418); karar bekliyor (§43). Intake'e
  bakımcının kararından sonra yazılır (intake skill'i, `add` 2).
- #158 incelemesinden iki düşük not; biri raporda, biri depo dışı notta (§37).

**Canlı denenmedi**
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
