# STATUS: delixcrew güncel durum

**Son güncelleme:** 2026-12-27 · Sıradaki K numarası: K850

- **delixcrew:** 0.13.0 (2026-12-27; etiket ve GitHub Release merge'den sonra)
- **delix-board:** 0.3.1 (2026-12-25)

**Geçmiş:** §1–§47, K1–K843 ve eski `STATUS.md:<satır>` atıfları artık [STATUS-history.md](STATUS-history.md)'dedir;
satır numaraları aynıdır. Başka belgelerdeki `STATUS §n` (n ≤ 47) de orayı gösterir.

## Bu dosya nasıl yazılır

- En fazla 8.192 bayt; `tests/status_tests.sh` boyutu, delixcrew sürümünü ve K numarasını denetler.
- Süren işin bölümü burada yazılır; iş kapanınca `STATUS-history.md`'nin sonuna taşınır, açık kalanı "Açık iş"e tek
  satır iner. Geçmişteki satırlar değişmez, yalnız sona eklenir.
- Sıradaki bölüm §49; karar numarası yukarıdaki satırda. Numara almadan önce `git fetch` ile
  `origin/main`'e ve açık PR'lara bak.
- Repo public: düzeltilmemiş güvenlik bulgusunun özü buraya yazılmaz, yalnız "depo dışı notta" denir (K418).

## Süren iş

Son kapanan bölüm §47 (O8 ve O5, T116).

### 48. 0.13.0 sürümü (2026-12-27, T117 🔐, yan oturum)

| # | Adım | Durum |
|---|---|---|
| 48.1 | Kart T117 (boy S · Tier 3, dalga 75); 30 düzenleme karalama kopyasında denendi, architect ve security okudu | ✔ |
| 48.2 | Kapı 1: kart onayı, bakımcı 2026-12-27 | ✔ |
| 48.3 | Uygulama ve eval koşusu (bakımcı onayıyla, 2026-12-27): 6 case'in 6'sı geçti, 5,48 USD, 197 sn | ✔ |
| 48.4 | PR #188; inceleme tek tur: qa ACCEPT_WITH_NOTES (2 P2, düzeltildi), security 🔐 HUMAN_APPROVAL (yalnız korumalı yol) | ✔ |
| 48.5 | Kapı 2 (merge), etiket ve GitHub Release; her biri ayrı onay | ◻ |

- **K844** (bakımcı) `lead.py check` yan oturumu reddettiği için kayıtlar bu dalda yazılır; kayıtlı lead değişmedi.
- **K845** (bakımcı) Sürüm 0.13.0: T115 akışa bir adım, incelemeye bir denetim ekler (0.11.0 gibi).
- **K846** (bakımcı) Eval paketi bu sürümde bir kez, merge'den önce koşar; koşudan hemen önce ayrıca sorulur.
- **K847** (bakımcı, kapı 1 ile) Uygulayıcı oturumu yok; kart ve değişiklik tek PR'da.
- **K848** (lead, geri alınır) Yeni Known limits metni README ile birlikte kullanım sayfalarına da girer.
- **K849** (lead, geri alınır) `dispatch` düzeltmesi CHANGELOG'da ayrı madde; `.delix/commits.txt` dosya listelerine girmez.

## Açık iş

Parantez içi § numaraları geçmiş dosyasındadır. `STATE.json`'da açık kart T117; 85 kart `accepted`.

**Bakımcıda**
- T117: kapı 2 (PR #188), etiket ve GitHub Release onayları (§48).
- Claude dizinine başvuru, iki plugin ayrı ayrı (§36.3).
- VS Code'da gerçek pano koşusu ve M1 ölçümü (§31.7, §32.8).
- Güvenlik duyurusu taslakları (§20.5, §29) ve 0.9.0 sonrası bakımcı adımları (§28.5; doğrulanmadı).
- GitHub issue'ları: #100 triage bekliyor; #11 `deferred`, #12 `accepted`, #13 `needs-info`.

**Lead'de**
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
