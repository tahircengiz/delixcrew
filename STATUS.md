# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-27 · Sıradaki K numarası: K869

- **delixcrew:** 0.13.2 (2026-12-27; etiket ve GitHub Release merge'den sonra)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§49, K1–K855 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 49) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Sıradaki bölüm §51; karar numarası yukarıdaki satırda. Numara almadan önce `git fetch` ile
  `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

Son kapanan bölüm §49 (0.13.1 sürümü, T118 ve T119).

### 50. T120 ve T121 kartları (2026-12-27, I035, I041, I099, yan oturum)

| # | Adım | Durum |
|---|---|---|
| 50.1 | Üç intake öğesi yeniden üretildi; T120 (boy S · Tier 1) ve T121 🔐 (boy S · Tier 3), dalga 78, prototipte denendi | ✔ |
| 50.2 | Architect FIX ve security 🔐 HUMAN_APPROVAL, bulgular işlendi; kapı 1: bakımcı 2026-12-27 | ✔ |
| 50.3 | T120 uygulandı; qa ACCEPT, kapı 2: bakımcı 2026-12-27 (#195) | ✔ |
| 50.4 | T121 uygulandı, yerelde; tur 1: qa ACCEPT_WITH_NOTES, security 🔐 HUMAN_APPROVAL | ✔ |
| 50.5 | Sürüm kartı T122 🔐 (boy S · Tier 3, dalga 79); architect ve security okudu; kapı 1: bakımcı 2026-12-27 | ✔ |
| 50.6 | T121 ve T122 tek PR'da; push, merge, etiket ve Release aynı oturuşta, her biri ayrı onayla | ◻ |

- **K856** T121, T118 ve T119 birleştikten sonra başlar (birleşti; kart `d21650b` üzerinde tazelendi).
- **K857** T120 ile T121 ayrı kart kalır; katmanları ve riskleri farklı.
- **K858** T121 eski okumayı değiştirmez, yalnız okuma ekler; önce reddedilen komut reddedilmeye devam eder.
- **K859** Skill'lerde satır numaralı atfı genel olarak yasaklayan bir denetim T120'nin kapsamında değil.
- **K860** T121'in son metni lead'in yerel dalında; buradaki kopyadan başlanmaz (K418).
- **K861** T121, sürüm kartı hazır olana dek push edilmez (K853 gibi).
- **K865** (bakımcı) Sürüm 0.13.2: yeni komut, anahtar ya da adım yok. K862–K864 kullanılmadı.
- **K866** (bakımcı) Ücretli eval'ler bu sürümde koşmaz.
- **K867** (bakımcı) T121 ve T122 tek PR'da; `lead.py check` yan oturumu reddettiği için kayıtlar bu dalda yazılır.
- **K868** (bakımcı) Bu sürüm için güvenlik duyurusu yok; gerekçe kartta.

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart: T121, T122 (§50); 89 kart `accepted`.

**Bakımcıda**
- Claude dizinine başvuru, iki plugin ayrı ayrı (§36.3).
- VS Code'da gerçek pano koşusu ve M1 ölçümü (§31.7, §32.8).
- Güvenlik duyurusu taslakları (§20.5, §29) ve 0.9.0 sonrası bakımcı adımları (§28.5; doğrulanmadı).
- GitHub issue'ları: #100 triage bekliyor; #11 `deferred`, #12 `accepted`, #13 `needs-info`.

**Lead'de**
- T121 incelemesinden bir Low, depo dışı notta (K418); karar bekliyor (§50).
- Intake'te karar bekleyen: I060, I061. Kalan `needs-info` ve `defer`
  öğeleri `docs/delix/intake.json`'da.
- #158 incelemesinden iki düşük not; biri raporda, biri depo dışı notta (§37).

**Canlı denenmedi**
- security rolünün yeni Bash kuralı tam bir incelemede; gerçek alt ajanda dört komutla denendi, 2026-12-27 (§49).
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
