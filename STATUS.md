# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-27 · Sıradaki K numarası: K869

- **delixcrew:** 0.13.2 (2026-12-27; etiket `v0.13.2`, GitHub Release)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§50, K1–K868 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 50) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Sıradaki bölüm §51; karar numarası yukarıdaki satırda. Numara almadan önce `git fetch` ile
  `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

Son kapanan bölüm §50 (0.13.2 sürümü, T120, T121 ve T122).

Süren iş yok.

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart yok; 91 kart `accepted`.

**Bakımcıda**
- Kurulu delixcrew kopyasını 0.13.2'ye güncellemek (ana checkout, `/mac-change`; §50).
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
- Bash yazma kuralının yeni okumaları gerçek bir kart oturumunda (§50).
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
