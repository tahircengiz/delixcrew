<picture>
  <source media="(prefers-color-scheme: dark)" srcset="site/assets/logo-dark.svg">
  <img src="site/assets/logo-light.svg" alt="delixCrew" width="340">
</picture>

# delixCrew — Claude Code için ekip düzeni

**Web sitesi:** [tahircengiz.github.io/delixcrew/tr](https://tahircengiz.github.io/delixcrew/tr/) (Türkçe) · [English](https://tahircengiz.github.io/delixcrew/)

**Spec first. Agents build. You hold the gates.**

delixCrew, tek oturumda "aç, klasör seç, geçmişi oku, devam et" döngüsünü gerçek bir yazılım ekibinin iş bölümüne
çevirir: **ekip lideri** oturumu grill ile tech spec yazar, işi görev kartlarına böler, her kartı kendi worktree'sinde
çalışan bir **uygulayıcı** oturumuna verir, **salt-okunur inceleyicilerle** (qa, security) denetler. İnsan yalnız iki
kapıda devrededir: **spec onayı** ve **PR merge**. Kısıtlar prompt'ta değil harness'tadır: inceleyici rollerin `tools`
listesinde yazma aracı yoktur, plugin hook'ları korunan yollara yazmayı ve test dosyası değiştirmeyi engeller, Stop
hook'u testler geçmeden uygulayıcı turunu kapatmaz; üç kırmızı koşudan sonra `BLOCKED` bildirmesini ister.

English version: [README.md](README.md). Tasarım ve kanıt: [tech spec](docs/spec/ekip-tech-spec.md) ·
[araştırma raporu](docs/research/reports/Çoklu%20ajan%20yazılım%20ekibi%20orkestrasyonu.md) · kararlar [STATUS-history.md](STATUS-history.md).
Skill'ler kullanıcının dilinde cevap verir; etiketler, durum değerleri ve karar kelimeleri İngilizce kalır.

## Gereksinimler

- **Claude Code** (plugin marketplace desteğiyle); 2.1.309 ile denendi, eski sürümler denenmedi. Bir skill'in
  yüklenirken çalıştırdığı komutları (`SKILL.md` içinde `` !`…` ``) denetleyen hook 2.1.332 ya da sonrasını ister; daha
  eski sürüm o kaydı yok sayar, öteki hook'ları çalıştırır (2.1.309 ve 2.1.331 ile ölçüldü).
  Roller `opus`, `sonnet` ve `haiku` model alias'larını kullanır; alias'ın hangi modeli verdiğini Claude Code sürümün
  belirler: Opus 5.6 ve Sonnet 5.6 için 2.1.354 ya da sonrası gerekir (2026-12-21 ölçümü: 2.1.352, 5.5 verdi).
- `PATH`'te **`python3`** (3.9 ile denendi). Hook'lar Python betiğidir ve hata olunca engeller; python3 yoksa
  denetledikleri her çağrı her oturumda engellenir: Write, Edit, Bash, MCP araçları, `EnterWorktree`, `Agent`, `Workflow`,
  `PowerShell` ve bir skill'in yüklenirken çalıştırdığı komutlar. Satır: `delixcrew: python3 not found on PATH …`.
- **`git`**: uygulayıcı oturumlar kart dallarında, worktree'lerde çalışır.
- İsteğe bağlı: **`gh`** (GitHub CLI, oturum açık) PR açmak ve okumak için; remote yoksa commit'ler kart dalında kalır ve
  rapor `**PR:** none` yazar. **`gitleaks`** (8.19 ya da yenisi): uygulayıcının, Bash hook'unun tanıdığı her
  commit'inden ve push'undan önce sır taraması ([Bilinen sınırlar](#bilinen-sınırlar)); yoksa ikisi de taranmadan
  çalışır ve `.delix/warnings.log`'a not düşülür.

GitHub SSH anahtarı gerekmez: `marketplace add` önce SSH'ı dener, olmazsa HTTPS'e geçer.

## Kurulum

GitHub'dan (Desktop ve terminal, `--plugin-dir` gerekmez):

```bash
claude plugin marketplace add tahircengiz/delixcrew
```

```bash
claude plugin install delixcrew@delixcrew
```

Yerel klondan: `claude plugin marketplace add /path/to/delix`, sonra aynı `install` komutu. Marketplace tanımı
[`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json). İki kurulum da plugin'i Claude'un plugin cache'ine
sürüm başına bir klasör olarak kopyalar; kurulum yalnız `plugin.json` sürümü değişince güncellenir:
`claude plugin marketplace update delixcrew` (GitHub; yerel klasör doğrudan okunur), sonra
`claude plugin update delixcrew@delixcrew`, ardından Claude'u yeniden başlat. GitHub kurulumunda sürüm artmadan yapılan
değişiklik kurulu kopyaya ulaşmaz. Yerel klasör kurulumu da bu kopyayı alır, ama 2026-11-20 ölçümünde (Claude Code
2.1.328, K371) hook'ları klasörün kendisinden çalıştı; oradaki bir değişiklik ya da `git pull` hook'lara hemen ulaşır.
Kurmadan denemek için `claude --plugin-dir /path/to/delix/plugins/delixcrew` klasörü yerinde okur.
Plugin [`plugins/delixcrew/`](plugins/delixcrew/README.md) klasörüdür: bu README'deki `scripts/…`, `skills/…`, `hooks/…` ve
`templates/…` yolları oradan başlar; kurulum yalnız o klasörü kopyalar.
0.4.0'dan önce `delix` plugin adıyla (ya da `delix-local` marketplace adıyla) kurduysan: [CHANGELOG](CHANGELOG.md#040--2026-11-03).
Doğrulama (CI her push ve PR'da da koşar): `claude plugin validate .` ve
`claude plugin validate plugins/delixcrew`; hook testleri: `bash tests/hook_tests.sh`; pano testleri:
`bash tests/board_tests.sh`; davranış testleri: `claude plugin eval plugins/delixcrew --trust-plugin --no-publish` (model çağrısı yapar,
maliyeti vardır).

### Eşlikçi: delix-board

[`delix-board`](plugins/delix-board/README.md) aynı marketplace'te ayrı, salt-okunur bir mod: sohbetin yanında canlı
pane (pano, uzun koşular, kart ayrıntısı, ölçüm grafikleri), istem üstünde band ve koşu bitince toast. delix'in çalışması
için gerekmez; headless oturumlarda hiçbir şey çizmez.

```bash
claude plugin install delix-board@delixcrew
```

Kendi sürümü vardır: `claude plugin marketplace update delixcrew` komutundan sonra
`claude plugin update delix-board@delixcrew` ile güncelle ve Claude'u yeniden başlat.

![Terminalde delix-board](plugins/delix-board/assets/board-terminal-pano.png)

## Akış

| Adım | Komut | Ne olur |
|---|---|---|
| 1 | `/delixcrew:start <istek>` | Bağlam okunur; isteğin 1–3 kontrol edilebilir ölçütle yeniden yazılır, **size** (S/M/L: süreç ağırlığı) ve **tier** (1/2/3: kapılar) önerilir; kabul edince `docs/delix/` kurulur. S ise tek kart. Kesin satırları tek mesaja sığan S boyunda, Tier 1 bir değişiklikte kart da gerekmez (`Mode: direct`): lead düzenlemeleri ve dalı gösterir; yalnız evet'inden sonra yapar, testleri koşar ve o dala commit'ler. |
| 2 | `/delixcrew:spec` | Grill (tek soru, önerili) → `docs/delix/SPEC.md` (SHALL + WHEN/THEN); `architect` (+ Tier 3'te `security`) inceler; L'de EGM. Yalnız UI işinde bir design system adımı: spec `DESIGN.md`'ye (ya da repodaki token dosyasına) bağlanır, ikisi de yoksa `DESIGN.md` üretilir. M ve L'de kapı 1'den önce salt-okunur `architect` mihenk (contrarian look, job E) yapar, yani spec'in premortem'ini: spec uygulandı ve başarısız oldu varsayar, olası nedenleri her birine tek somut tamamlamayla tavsiye olarak yazar; mihengi sohbette her karar için sen de isteyebilirsin (aynı alt ajan ya da, istersen, ayrı oturum). **Kapı 1.** |
| 3 | `/delixcrew:dispatch` | `architect` kartları ve wave planını yazar; çakışma kontrolü; dispatch prompt'ları; uygulayıcı oturumları (en çok 3 paralel). Her repoda bir kez, ilk oturumdan önce, Stop gate komutlarını ana checkout'ta kendi terminalinizden onaylarsınız: `python3 <plugin dir>/scripts/trust.py allow`, sonra `TRUST <hash>` yazarak (bkz. [Bu plugin makinende ne yapar](#bu-plugin-makinende-ne-yapar)). `STATE.json`'daki her kart kaydı `file` alır: uygulayıcının `.delix/card`'a yazdığı kart yolunun aynısı; hook'lar bir kartı yalnız bununla bitmiş sayar. İlk oturumdan önce ekip lideri `git symbolic-ref --short refs/remotes/origin/HEAD` komutunun `origin/<default_branch>` yazdığını denetler; `default_branch`'i ana checkout'taki `docs/delix/delix.json`'dan okur, kart dalının değiştirebileceği kart worktree'si kopyasından asla. Yazmıyorsa `git remote set-head origin <default_branch>` komutunu ana checkout'ta çalıştırıp çalıştırmayacağını sorar ve yalnız siz seçince çalıştırır. O dosyada `default_branch` yoksa (şablon `"main"` yazar) onu remote'unuzun varsayılan dalıyla ekleyin, sonra dosyayı ilk oturumdan önce commit edip push edin: denetim ona dayanır, o olmadan da yazma hook'u başka yeri gösteren bir origin/HEAD için `Cause:` cümlesi eklemez. |
| 4 | `/delixcrew:implement <kart>` | Uygulayıcı oturumda: test-first, başarısız test ayrı ve ilk commit, yalnız kartın dosyaları, PR, `.delix/report.md`. Projende kendi `.claude/skills/verify-app/SKILL.md` dosyan (uygulama yerelde nasıl açılır ve kullanılır) varsa ve kart çalışan davranışı değiştiriyorsa uygulayıcı kartın App flow satırı için onu da uygular, `qa` sonucu `.delix/evidence/app.md`'den okur; bu skill yoksa bir şey değişmez. |
| 5 | `/delixcrew:review <kart>` | Deterministik kapılar → `qa` (+ `security`) sıfır bağlamla → ≤ 3 düzeltme turu → **Kapı 2 (merge, insan).** Merge'den sonra lead bunu kaydeder: kart `accepted` olur; merge edilen uç inceleyicilerin gördüğü commit değilse `escalated` (K297). Kart tur sınırını aşınca seçeneklerden önce kartın yaklaşımı için mihenk (job E) çalışır. |
| 6 | `/delixcrew:close` | STATUS/CHANGELOG, ölçüm (maliyet, tur, job E çağrıları ve tamamlamaları), drift kontrolü, dersler önerilmeden önce kapanış taslağına mihenk (job E), onaylı bellek yazımı, worktree temizliği. |
| kısa yol | `/delixcrew:verify <dal\|commit\|dizin>` | Kartsız yapılmış işi (tek oturum ya da sen) **yalnız doğrular** (K43): gitleaks, yerel test, uzak **izole** birim testi (ayrı dizin + ayrı imaj, canlı stack'e dokunmaz), istenirse `--full`; `qa` (+ `security`) **tek geçiş**, düzeltme turu yok → `docs/delix/verifications/<tarih>-<ad>.md` raporu (ACCEPT / FIX, 🔐) ve `STATE.json.verifications`. S/M + iyi tarif + Tier ≤ 2 işte `/delixcrew:start` bunu önerir ve kabul edince brief'i (ölçütler, test-first kuralları) yazar: onu yeni bir oturuma yapıştırır, sonra `--request` ile verirsin; tam akış Tier 3 / paralel kart / belirsiz spec'e. |
| her an | `/delixcrew:status` | Salt-okunur pano: wave · kart · rol · tier · status · tur · PR · maliyet · son rapor · bekleyen kapı (🔐, merge) tablosu sohbete; istenirse (`--write`) `docs/delix/BOARD.md`'ye (git'e girmez). Altında Leads, Agents, Waiting on you, Ready to merge ve Git actions bölümleri; Agents, Waiting on you ve Ready to merge her kartı kimin açtığını ve son inceleme turunu gösterir; her push / merge / temizlik komutu Desktop'un Run düğmesi için kendi tek satırlık `bash` bloğunda. Lead ardından hangisini çalıştıracağını sorar ve yalnız senin seçtiklerini çalıştırır; Tier 3 kartın merge'ü kapı 2'yi bekler. Soruyu bir hook zorlamaz (bkz. [Bilinen sınırlar](#bilinen-sınırlar)). |
| lead | `/delixcrew:lead [takeover [--force]]` | Claude Desktop'un Code sekmesinde projede ana checkout'ta çalışan tek bir lead oturumu olur; `docs/delix/STATE.json` onu `lead` altında kaydeder (`scripts/lead.py`). `/delixcrew:dispatch`, `/delixcrew:review` ve `/delixcrew:close` önce o oturumda çalıştıklarını denetler, değilse durur; ilki oturumu kaydeder ve sabitler. Argümansız komut kayıtlı lead'i gösterir; `takeover` hiçbir kart `in_progress`, `in_review` ya da `fixing` değilken bu oturumu lead yapar; `--force` yalnız açık kartları sohbette adıyla sayıp evet dedikten sonra. Kart oturumları bitince lead'e haber verir; kapı 2'deki merge'inden sonra lead kartın oturumunu arşivler ve dalgaları onayladıysan sıradaki kartı açar. Lead kendini arşivlemez: proje bitince sabitlemeyi kaldırıp sen arşivle. |
| issue'lar | `/delixcrew:triage [#n]` | delixcrew reposunda: gelen issue'ları temizlenmiş okur, salt-okunur `architect` her birini kontrol edip bir karar önerir; sohbette `<karar> #<n>` yazınca kaydeder ve yayınlanacak yorumu aynen gösterir; yayını siz kendi terminalinizden yaparsınız. Bkz. [Triage](#triage). |
| intake | `/delixcrew:intake [add\|decide\|list]` | Yalnız `docs/delix/intake.json` olan projede (siz isteyince kurulur): takip işleri, kartın düzeltmediği inceleme bulguları, close'un drift bulguları ve delixcrew reposunda geri bildirim taslakları kanıtlarıyla birer öğe olarak orada bekler; aynı sorunun yeni olayı kendi öğesine yeni bir ref olur. `decide` bekleyen her öğeyi `scripts/intake.py`'deki tablonun verdiği kararla gösterir; `accept`, `wontfix`, bir `gate_open` öğesi için verilen karar (main dalında bir delix yazma, push, yayın ya da sır kısıtı açıktır) ya da tablodan farklı bir karar ancak sohbette `<karar> I<nnn>` yazmanızdan sonra yazılır, bu onayı ekip lideri yazar ve sonra karar, tablonun sonucu ya da ref sayısı değişirse `intake.py check` hata verir. `/delixcrew:start I<nnn>` yalnız kabul edilmiş ve henüz işe dönüşmemiş öğeyi alır, onu `UNTRUSTED` olarak gösterir ve sohbetteki evet'inizden önce hiçbir dosya yazmaz. |

## Roller

| Rol | Birim | Yetki | Model |
|---|---|---|---|
| ekip lideri | ana oturum | kod yazmaz; tek istisna `Mode: direct`'te onayladığın düzenlemeler | üst |
| `delixcrew:architect` | subagent | Read, Grep, Glob | opus |
| uygulayıcı (backend / frontend / ui-ux / devops / docs rol notu) | ayrı oturum, worktree | tümü; korunan yol ve var olan test dosyası yalnız kartın Files listesinde (korunan yol ek olarak 🔐 Approved satırıyla) açık, kart ve `docs/delix/**` hook'la engelli | oturumun varsayılan modeli (delixcrew model vermez) |
| `delixcrew:qa` | subagent | Read, Grep, Glob | sonnet |
| `delixcrew:security` | subagent | Read, Grep, Glob + salt-okunur tarayıcı Bash | opus |
| `delixcrew:scout` | subagent | Read, Grep, Glob | haiku |

## Proje tarafı dosyalar

`docs/delix/delix.json` (test komutu, korunan yollar, test yolları, izinli MCP araçları, paralel üst sınır, `verify` uzak
izole koşu bloğu),
`docs/delix/SPEC.md`, `docs/delix/tasks/T<nnn>-<slug>.md`, `docs/delix/STATE.json` (`agents` kaydı, `merged` kaydı,
`session_id` ve `archived_at` ile kartlar + `verifications` kayıtları + kayıtlı `lead`),
`docs/delix/verifications/<tarih>-<ad>.md|.patch` (`/delixcrew:verify` raporu ve yaması),
`docs/delix/verifications/<tarih>-<ad>.request.md` (`/delixcrew:start`'ın yazdığı tek oturum brief'i),
`docs/delix/BOARD.md` (yalnız istenince
üretilir, `.gitignore`'da) ve `docs/delix/intake.json` (ref'leri, kanıtı, kararı, dayanağı, gerekçesi, onayı ve
`work` alanıyla intake öğeleri; `scripts/intake.py check` denetler; yalnız ekip liderinden istediğiniz projede
`templates/intake.json`'dan kurulur, varsayılan olarak yoktur). Uygulayıcı worktree'sinde `.delix/card`
(hook'ları aktifleştirir), `.delix/report.md`, `.delix/test-result.txt`, `.delix/stop-gate.json`, `.delix/evidence/`.

## Bu plugin makinende ne yapar

Yerelde ne çalışır, neyi yazar, ağa ne zaman çıkar. Geri bildirim taslağının içeriği ve nereye gittiği
[Veri ve gizlilik](#veri-ve-gizlilik) bölümünde; hook'ların nerede durduğu [Bilinen sınırlar](#bilinen-sınırlar)
bölümünde. Güvenlik bildirimi: [SECURITY.md](SECURITY.md).

**Hook'lar** ([`hooks/hooks.json`](plugins/delixcrew/hooks/hooks.json)) plugin'in etkin olduğu her oturumda yüklenir:
- `Write|Edit|MultiEdit|NotebookEdit` için `PreToolUse`, [`scripts/write_gate.py`](plugins/delixcrew/scripts/write_gate.py)'yi çalıştırır.
  Her oturumda aşağıdaki geri bildirim ve triage dizinlerine ve Stop gate kaydı `~/.claude/delixcrew/trust.json`'a
  yazmayı reddeder; inceleyici agent'lar için her yazmayı
  reddeder. Uygulayıcı worktree'sinde ayrıca worktree dışına, karta, `docs/delix/**`'a, worktree'nin kendi `.git`
  dosyasına ya da dizinine ve altındaki her yola (hook'lar kartı onun üzerinden bulur; T059), onaylı kartı olmayan
  korumalı yola ve mevcut test dosyasına yazmayı reddeder.
- Aynı betik, etkisi çağrıdan okunamayan araçlarda da çalışır: her MCP aracı (`mcp__…`), `EnterWorktree`, `Agent`,
  `Workflow` ve `PowerShell` (T112). Uygulayıcı worktree'sinde bunları
  `delixcrew: the hooks cannot check what '<tool>' writes or runs, so a card session cannot call it. …` mesajıyla
  reddeder. Orada izinli olanlar: `docs/delix/delix.json`'daki `allowed_tools`'un adını verdiği MCP aracı (tam ad ya da
  `*` ile biten bir önek; büyük küçük harf ayrılır), sabit üç Claude Desktop aracı
  (`mcp__ccd_turn__update_plan`, `mcp__ccd_turn__wrap_up`, `mcp__ccd_pr__get_status`) ve girdisinde `isolation` olmayan
  bir `Agent` çağrısı. `allowed_tools`; `EnterWorktree`'yi, `isolation`'lı bir `Agent` çağrısını, `Workflow`'u ve
  `PowerShell`'i hiçbir zaman açmaz. Betiğin okuyamadığı bir çağrı (JSON değil, araç adı yok, çok derin iç içe) da orada
  reddedilir. Ajan tanımı bir alt ajana kendi worktree'sini veriyorsa, alt ajanın orada yaptığı çağrıları bu hook'lar
  ve Bash hook'u reddeder. Kartsız oturumlar bu araçların hepsini kullanabilir.
- `Bash` için `PreSkillShellCommand`, bir skill'in yüklenirken çalıştırdığı komutta aşağıdaki Bash hook'unu aynı
  kurallarla her oturumda çalıştırır (Claude Code 2.1.332 ya da sonrası; T112).
- `Bash` için `PreToolUse`, [`scripts/bash_gate.py`](plugins/delixcrew/scripts/bash_gate.py)'yi çalıştırır. Her oturumda bilinen gönderme
  ve uygulama yollarını reddeder (`feedback.py send`, `triage.py apply`, `script` gibi terminal sarmalayıcıları ve bu
  repoyu hedefleyen yazan `gh issue`, `gh label` ya da `gh api` çağrıları). Bu reponun ayarlarına, ruleset'lerine ya
  da güvenlik ayarlarına yazan bir `gh api` çağrısı kendi mesajını alır:
  `delixcrew: writes to the delixcrew GitHub repository (settings, rulesets, security) run only from the user's own terminal`.
  Her oturumda ayrıca `trust.py allow`'u, bir terminal sarmalayıcısı altında `trust.py`'yi (`script`, `expect`, `unbuffer`, `openpty`,
  `pty.spawn`, `pty.fork`, `tmux`, `screen`, `socat`, `zpty`) ve `delixcrew/trust.json` adını geçiren her komutu
  `delixcrew: Stop gate commands are approved only by the user from their own terminal` mesajıyla reddeder. Tam olarak
  bir `cat > <path> <<'EOF'` heredoc'u (`>>` de; tırnaklı sınırlayıcı, kapanış satırından sonra hiçbir şey,
  `~/.claude/delixcrew/` dışında bir yol) tek bir `feedback.py add` ya da `triage.py record` heredoc'u gibi yalnız ilk
  satırından denetlenir; kaydı adlandıran komut kuralı ve korunan yola yönlendirme denetimi yine tam metni görür.
  Her oturumda, okuyamadığı bir çağrıyı da (JSON değil, çok derin iç içe; T118) reddeder.
  security inceleyicisi yalnız hook'un listelediği tarayıcı ve okuma komutlarını, listelediği seçeneklerle ve düz bir
  biçimde çalıştırabilir (T118). Hook satırın yalnız ilk komutunu değil her komutunu okur: komutların arasında yalnız
  `|`, `||`, `&&`, `;` ya da yeni satır, yönlendirme yalnız `2>&1` ya da `/dev/null`'a; değişken, komut yerleştirme ve
  `cd` yok (`git -C <dizin>` ve çift tırnak içinde `$?` geçer).
  Git, gitleaks, semgrep ve trivy, git'in `.git`'i olmayan bir klasörü repo
  sayacağı yerde başlamaz. Bu, komutun metni üzerinde bir denetimdir, sandbox değildir
  (bkz. [Bilinen sınırlar](#bilinen-sınırlar)). Diğer inceleyicilere Bash verilmez.
  Uygulayıcı worktree'sinde, worktree içindeki korumalı yola kabuk yazmasını reddeder. Bir `git commit` çalışmadan önce
  `gitleaks git`, index'i HEAD'in üstünde bir commit olarak, push öncesi taramayla aynı seçeneklerle okur; hook o
  commit'i `git mktree` ve `git commit-tree` ile yapar, hiçbir ref onu adlandırmaz, index yalnız okunur ve git o
  commit'i kendi temizliğinde siler. Bulgu varsa ya da tarama hata verirse commit reddedilir. Orada push yalnız
  `git push [-u|--set-upstream] [--force-with-lease] origin <HEAD|dal>` biçiminde, kartın varsayılan dal olmayan kendi
  dalından, `remote.origin.push` yokken, aynı komutta `cd` ve `add`, `status`, `diff`, `log`, `show`
  dışında bir git komutu yokken çalışır; o komutta bunlardan başka yalnız `gh pr create`, `tail` ya da `head`'e bir
  pipe, `>`, `1>`, `2>` ya da `&>` ile `/dev/null`'a bir yönlendirme (bir boşlukla ya da boşluksuz), `2>&1`, `1>&2` ve
  `>&2` tanımlayıcı kopyaları ve sınırlayıcısı tırnaklı bir heredoc bulunur, kabuğun genişlettiği bir kelime bulunmaz
  (T052, T054). Böyle bir push'tan önce `gitleaks git`, `origin/<default_branch>`'ten HEAD'e kadar her commit'in
  yamasını okur; commit'in nasıl yapıldığı fark etmez. Bulgu varsa push reddedilir; tarama hata verirse,
  `refs/remotes/origin/<default_branch>` yoksa, o commit'lerin arasında bir merge ya da kök commit'i ya da bir submodule
  değişikliği varsa, depoda bir `info/grafts` dosyası ya da replace ref varsa da reddedilir. Aynı komuttaki
  `git commit` de reddedilir, çünkü tarama hook çalıştığı anda var olan commit'leri okur (T077).
  Dal adı biçimi ayrıca dalın upstream'inin olmamasını ya
  da dalın kendisi
  olmasını ister. Git'in kendi listesinde olmayan bir git genel seçeneği de, `help.autocorrect` açıkken git'in
  listelemediği bir komut adı da orada reddedilir. Kural takma adları ve `help.autocorrect`'i shell'in klasöründe ve
  komutun `cd`, `pushd`, `-C` ya da `--git-dir`'den sonra adını verdiği her klasörde okur; bunun 16'dan çok klasör
  ettiği bir komut reddedilir. Orada `alias.`, `remote.`, `push.`, `url.`, `include` ya da `help.`
  anahtarını anan bir `git config` çağrısı, git onu okuma olarak okumuyorsa reddedilir: ilk argümanı `get` ya da `list`
  olmalı ya da anahtardan önceki seçeneklerde `--get` gibi bir okuma seçeneği bulunmalı; anahtardan sonraki kelime ve
  yorum sayılmaz (T049). `gh pr merge` orada reddedilir: kapı 2 kullanıcınındır (T041, K279).
  Ayrıca `git update-ref`'i ve düz `git remote`, `-v` / `--verbose`, `show` ve `get-url` dışındaki her `git remote`
  biçimini reddeder; kart oturumu bu komutlarla ref ya da remote yazmaz (T044, K296). Kuralın okuduğu bir git
  ayarındaki UTF-8 olmayan bayt, komutun hata vermek yerine bir mesajla reddedilmesini sağlar. Kart worktree'sinde
  `docs/delix/delix.json` yoksa, geçerli bir JSON ya da JSON nesnesi değilse ya da `protected_paths`,
  `test_paths` veya `allowed_tools` metin listesi değilse iki `PreToolUse` hook'u da tek bir mesajla
  reddeder; yazma hook'u `.delix/`
  altına yazıma yine izin verir (T056). Kurallar bir komutu hem gevşek kelime taramasıyla hem de
  bash'in kurduğu argv gibi okur; bu yüzden tırnak içindeki boşluk, virgüllü ya da köşeli parantezli bir seçenek değeri,
  satır sonundan önceki ters bölü, bir yönlendirme ve bir `sh -c` dizgesinin metni alt komutu gizlemez, `-c` gibi bir
  genel seçenekle başlayan alias da komutuna kadar izlenir. Bir `git` kelimesinin önünde
  hiç kapanmayan tırnak mesajla reddedilir (T047). bash görünümü bir komutu bash gibi tek geçişte okur: komut ikamesini
  çift tırnak içinde, heredoc gövdesinde ve bir kelimeye bitişikken de izler, `#`'i yalnız kelime başında yorum sayar,
  heredoc gövdesini sınırlayıcısında bitirir, süslü parantez gruplarını bash gibi okur, `$'…'`'yu da sonuna kadar okur
  ama `\x67` gibi kaçışları çözmez; alias değeri git'in böldüğü gibi bölünür. Hook'un okuyamayacağı
  kadar derin iç içe bir komut mesajla reddedilir (T048). İçinde `#`, `(` ya da ters tırnak geçen bir komutu bash
  görünümü de okur (T049).
- `Stop`, [`scripts/stop_gate.py`](plugins/delixcrew/scripts/stop_gate.py)'yi yalnız uygulayıcı worktree'sinde çalıştırır: projenin
  `docs/delix/delix.json` dosyasındaki `test_command` ve `extra_checks` komutlarını kabukta çalıştırır; bunlar geçene
  ya da `.delix/report.md` `NEEDS_CONTEXT` veya `BLOCKED` diyene dek tur bitmez. Komutları turun her durmasında yeniden
  çalıştırır. Bir turun üçüncü kırmızı koşusundan sonra uygulayıcıdan `BLOCKED` yazmasını ister ve sonraki durma koşusuz
  geçer. Turu bir Stop hook'u zaten sürdürdüyse, çalışma ağacı son yeşil koşununkiyle aynıyken de durma koşusuz geçer:
  aynı HEAD, aynı `git status` ve listelediği her dosyanın aynı boyutu ve zamanı (listelemediği bir dosya, örneğin yok
  sayılan bir dosya, sayılmaz). Turun kırmızı koşuları ve o çalışma ağacı `.delix/stop-gate.json`'da durur.
  Komutların toplam süresi hook'un başlangıcından itibaren 540 saniyedir (Claude Code hook'u 600 saniyede keser): o anda
  hâlâ çalışan komut kesilir, sonrakiler çalışmaz ve hepsi kırmızı sayılır (`.delix/test-result.txt`'de `[timeout]`).
  Kesilen bir komutun başlattığı süreçler çalışmayı sürdürebilir.
  Bu komutlar plugin'in değil, projenizin komutlarıdır. Onları yalnız o listeyi bu repo için (repo
  `git_common_dir`'i ve listenin SHA-256'sı) kendi terminalinizden `trust.py allow` ile onayladıysanız çalıştırır.
  Onaylı bir checkout'un worktree'leri onayı devralır; değişen liste yeni onay ister. Onay yoksa hiçbir şey
  çalıştırmaz, `.delix/test-result.txt`'ye `[not run: commands not approved, hash <h12>]` yazar, size komutu verir
  (`The user runs, in their own terminal: cd <worktree> && python3 <plugin dir>/scripts/trust.py allow`) ve turu bir
  kez durdurur (exit 2); uygulayıcı bunun üzerine `BLOCKED` yazar. Repo dosya sisteminde tanınır (gerçek bir `.git`
  dizini ya da worktree kaydı geri gösteren bir `.git` dosyası), hiçbir zaman sembolik bağlantı üzerinden değil; git
  `GIT_*` değişkenleri olmadan çalışır. Önceki bir sürümden güncellemeden sonra her repodaki ilk Stop gate, ana
  checkout'ta bir kez `trust.py allow` çalıştırana dek böyle durur.
- `trust.py allow` ([`scripts/trust.py`](plugins/delixcrew/scripts/trust.py)) komutları satır satır gösterir, `docs/delix/delix.json`
  `HEAD`'den farklıysa uyarır ve şunu sorar:
  `Type TRUST <hash> to approve these commands for "<git_common_dir>" (the word TRUST, a space, then the hash): `.
  Onaylandığında ya da zaten onaylıysa 0, onaylanmadığında (terminal yok, yanlış metin) 6, ön koşul tutmadığında
  (git checkout'u ya da worktree kökünde değil, `.git` sembolik bağlantı, metin olmayan bir komut, kayıt yazılamıyor)
  7 ile çıkar. 6 ve 7'de hiçbir şey onaylanmaz.
- Uygulayıcı worktree'si, work tree kökünde yerel ve git'in izlemediği bir `.delix/card` bulunan ve kartı bitmemiş
  worktree'dir ([`scripts/common.py`](plugins/delixcrew/scripts/common.py)). `refs/remotes/origin/HEAD`'teki STATE
  (`--no-lazy-fetch --no-replace-objects` ile en çok 1 MiB okunur, worktree'deki kopya hiç okunmaz) ya da onun
  listelediği bir arşiv STATE'i kartı (aynı kimlik, aynı `file`) `accepted` ya da bir `merged` kaydıyla taşıyorsa
  kart bitmiştir; o zaman üç hook etkin olmaz ve stderr'e bir satır yazar (T056). Her okuma hatası onları etkin
  bırakır. git, `.delix/card`'ın yerel olup olmadığını zamanında yanıtlamazsa yazma ve Bash hook'ları çağrıyı reddeder,
  Stop gate de komut çalıştırmadan turu durdurur (bir turda en çok üç kez); üçü de neden olarak git'i yazar. Hook'lar
  kartı shell'in bulunduğu klasörden yukarı doğru arar; worktree içindeki bir alt klasöre, submodule'e ya da repoya `cd` yapmak onları kapatmaz (T093). Yollar worktree'nin köküne göre değerlendirilir, Stop gate orada
  çalışır; içerideki bir submodule'den, repodan ya da worktree'den push reddedilir, orada yapılan commit iki index'te
  de taranır. Kart bitmemişken yazma hook'u `.delix/card`'ı değiştiren bir Write'ı ve ona dokunan başka her aracı
  reddeder. Kart aslında bitmiş ama ekip lideri tarafındaki bir eksik bunu gizliyorsa ret mesajına tek bir `Cause:`
  cümlesi eklenir (T069; en çok bir tane, önce H1). H1: origin/HEAD'deki STATE'te kartın kaydı (arşiv kaydı değil)
  `accepted` durumundadır ya da bir `merged` kaydı taşır, ama `file` alanı yoktur ya da metin değildir:
  `Cause: the record of T<nnn> in the STATE on origin/HEAD is finished but has no file field; the lead sets file to the card path in .delix/card and pushes.`
  H2: kart `origin/<branch>` üzerindeki STATE'te bitmiştir (`<branch>`, worktree'deki `delix.json`'daki
  `default_branch` değeri), ama `refs/remotes/origin/HEAD` ona sembolik ref değildir:
  `Cause: the card is finished in the STATE on origin/<branch>, the default_branch in the worktree delix.json, but refs/remotes/origin/HEAD does not point at it; the lead runs the origin/HEAD check of /delixcrew:dispatch step 4 with default_branch from the main checkout.`
  Bu denetim `default_branch`'i ana checkout'taki `docs/delix/delix.json`'dan okur (bkz. [Akış](#akış)). Cümle
  dalı adlandırır ama komut vermez: kart dalı kendi `delix.json`'unu değiştirebilir. H2 için `default_branch` düz
  bir dal adı olmalıdır. İki neden de yoksa cümle eklenmez; neyin bitmiş sayılacağı değişmez. `python3` yoksa
  yazma ve Bash hook'ları engeller (bkz. [Gereksinimler](#gereksinimler)).

**Yazdığı dosyalar**
- Projenizde: `docs/delix/` (spec, kartlar, `cost_usd` alanlarıyla `STATE.json`, doğrulama raporları); ekip lideri
  skill'leri yazar ve `.gitignore`'da değildir, yani commit ettiğinizde reponuz kadar açık olur; `docs/delix/BOARD.md`
  yalnız `board.py --write` ile (`.gitignore`'da). Uygulayıcı worktree'sinde: `.delix/report.md`,
  `.delix/test-result.txt`, `.delix/stop-gate.json`, `.delix/evidence/` ve `gitleaks` yoksa `.delix/warnings.log`.
  Lead bir kartı terminalde `scripts/run_card.py` ile başlattığında kart worktree'sinin git dizini
  (`git rev-parse --git-dir`) kilidi `delix-run.lock`'u ve logu `delix-run.jsonl`'ı (oturumun araç çıktıları dahil
  tam akışı) tutar; ikisi de commit'e ve push'a girmez, worktree ile birlikte gider.
- Ev dizininizde: geri bildirim kuyruğu `~/.claude/delixcrew/feedback/` (dizin `0700`, dosyalar `0600`) ve triage
  kayıtları `~/.claude/delixcrew/triage/<n>.json`; Stop gate onayları `~/.claude/delixcrew/trust.json` (dizin `0700`,
  dosya `0600`; `{"version": 1, "entries": [...]}`, her kayıt bir `git_common_dir`, bir `sha256` ve bir `approved_at`
  zamanı). Bu dosyayı yalnız `trust.py allow` yazar; sembolik bağlantıysa, sizin değilse ya da başkaları okuyabiliyorsa
  yok sayılır. Bir onayı geri almak için nesnesini `entries`'ten ya da dosyayı silin; geri alma ya da listeleme komutu
  yoktur.
- Geçici: `/delixcrew:verify` çalışma alanı `${TMPDIR:-/tmp}/delix-verify-<ad>/`; terminalde başlatılan bir kartın
  düzeltme turu istemi, lead'in `scripts/run_card.py` için `${TMPDIR:-/tmp}` altında `mktemp` ile oluşturduğu bir
  dosya; ve `feedback.py send` ile `triage.py apply`'ın `gh`'ye verdiği issue ya da yorum gövdesi; çağrıdan sonra
  silinir.

**Ağa ne zaman çıkar.** Hook betikleri kendileri bağlantı açmaz; `git` ve `gitleaks`'i yerelde çalıştırır. Stop kapısı
projenizin kendi komutlarını çalıştırır (yukarıda); onların ağ kullanımı kendilerinindir. Bunların dışında ağı şu
komutlar kullanır, her biri sizin hesaplarınızla:
- Bir skill söylediğinde Claude çalıştırır: `triage.py index|show|record|preview` bu reponun issue'larını
  `gh issue list|view` ile okur (`/delixcrew:triage`, `/delixcrew:start #<n>`); projenizin remote'unda `gh repo view`,
  `gh pr create` (uygulayıcı) ve `gh pr checks` (inceleme); `delix.json`'daki `verify.remote` host'una `ssh` ve `rsync`,
  yalnız o blok varsa (`/delixcrew:verify`, `/delixcrew:review`); `claude -p` ile başsız uygulayıcı oturumları;
  lead bunları terminalde sohbetteki evet'inizden sonra `scripts/run_card.py` ile başlatır (`/delixcrew:dispatch` ve
  `/delixcrew:review`'daki düzeltme turu). Claude `gh pr merge`'ü yalnız kapı 2 sorusunda
  siz seçince, bir Git actions push'unu da yalnız `/delixcrew:status`'ta siz seçince çalıştırır (K640).
- security inceleyicisi bir incelemede, kuruluysa çalıştırır: `python3 -I -m pip index versions` paket dizininize sorar;
  `pip-audit`, `osv-scanner`, `trivy` ve `semgrep` kendi servislerine sorabilir.
- Yalnız siz, kendi terminalinizde çalıştırırsınız (TTY ve elle yazılmış `SEND <hash>` ya da `APPLY <hash>` ister):
  `feedback.py send` (`gh issue list`, `gh issue create`) ve `triage.py apply` (`gh label`,
  `gh issue comment|edit|close`). İkisi de `github.com/tahircengiz/delixcrew`'a sabittir ve ortamdan `GH_HOST` ile
  `GH_REPO`'yu çıkarır. Lead bunları hiçbir soruda önermez (K641): yayımladıkları issue metninden ya da bu sohbetten
  gelir ve herkese açık bir repoya gider.

## Geri bildirim

delixcrew'un kendisi sorun çıkardığında (bir hook doğru işi reddeder, bir skill adımı yazıldığı gibi uygulanamaz, bir
plugin sınırını elle aşarsınız) sorunun yerel bir taslağını tutabilir; bunu bu repoya GitHub issue olarak
gönderebilirsiniz. delixcrew kendi başına göndermez: taslak siz kendi terminalinizde `send` çalıştırınca gider;
hook'lar Claude'un göndermesinin bilinen yollarını kapatır (bkz. Kalan risk).

**Varsayılan kapalı.** Kendi terminalinizde açıp kapatırsınız; betik plugin'in kurulum dizinindedir, marketplace
kurulumunda `~/.claude/plugins/cache/delixcrew/delixcrew/<version>/scripts/feedback.py`:

```bash
python3 <plugin dizini>/scripts/feedback.py enable --terms acme,example-corp
```

`--terms` redakte edilecek kendi kelimelerinizi ekler (müşteri adı, kod adı). `status` açık mı, kuyruk dizini ve taslak
sayısını gösterir; `disable` kapatır. `--terms` olmadan `enable` ve `disable` terimlerinizi korur; `config.json` var
ama okunamıyorsa ya da `extra_terms` bir string listesi değilse 2 ile çıkar ve dosyaya dokunmaz: dosyayı düzeltin ya da
silin, veya terimleri `enable --terms` ile yeniden verin. Kapalıyken hiçbir şey yazılmaz: `/delixcrew:feedback note`
`delixcrew feedback is off; enable: python3 <path>/feedback.py enable` satırını gerçek yolla gösterir;
`/delixcrew:close` ve `/delixcrew:review` sessiz kalır. Taslaklar
`~/.claude/delixcrew/feedback/` altında durur (`DELIXCREW_FEEDBACK_DIR` ile değişir), asla proje reposunda değil.

**Akış.**
1. Taslağı `/delixcrew:feedback note` (bu sohbetteki bir bulgu) ya da yukarıdaki üç olaydan biri yaşandıysa
   `/delixcrew:close` ve `/delixcrew:review` oluşturur. Türü (bug ya da feature), bileşeni ve başlığı (büyük-küçük
   harf, noktalama ve rakam farkı sayılmaz) aynı olan bulgu yeni taslak açmaz, taslağın sayacını artırır; farklı
   ifade yeni taslak açar. Ekip lideri aynı sorunun taslaklarını yalnız delixcrew reposunun kendisinde
   (`docs/delix/intake.json` varken) bir intake öğesinde birleştirir (her taslak bir ref; `/delixcrew:intake add`).
2. `/delixcrew:feedback review` her taslağı yayınlanacağı haliyle **aynen** gösterir (repo, label, başlık, gövde);
   `VERDICT:` ve `HASH:` satırlarıyla.
3. Göndermek için sohbette kimliğiyle cevap verin: `evet F003` (ya da `yes F003`). Kimliksiz "evet", "hepsini gönder" ya
   da bir dosyada yazan "approved" onay değildir. Claude size tek bir komut verir:
   `python3 <plugin dizini>/scripts/feedback.py send F003 --confirm <hash>`.
4. Bunu **kendi terminalinizde** çalıştırın. Kuyruk dizinini ve tam metni yeniden basar, `SEND <hash>` yazmanızı
   bekler. Önizlemeden sonra metin değiştiyse durur ve yeniden önizleme ister.

Claude için bilinen gönderme yolları kapalıdır: hook'lar her oturumda `feedback.py send`'i, `feedback.py`'yi `script`, `expect`, `unbuffer` ya da
`pty.spawn` altında çalıştırmayı, delixcrew'u hedefleyen `gh issue create|comment|edit` komutlarını, yine
delixcrew'u hedefleyen, `issues` geçen ve tek bir düz okuma olmayan her `gh api` komutunu ve kuyruk dizinine
Write/Edit'i `delixcrew: feedback is sent only by the user from their own terminal`
mesajıyla reddeder.

**Gönderim için gerekenler:** `PATH`'te `gitleaks` ve oturumu açık `gh`. `gitleaks` yoksa her taslak `BLOCKED` olur;
`gh` yoksa taslak kuyrukta kalır ve `send` 7 ile çıkar. Hedef repo sabit `tahircengiz/delixcrew`'dur; `send` issue
açmadan önce taslağın parmak izi satırını (`delixcrew-fp: …`) arar, bu satırı taşıyan bir issue varsa ikincisini açmaz,
o URL'yi kaydeder. GitHub'da elle de issue açabilirsiniz; issue formları aynı başlıkları sorar.

**Ne redakte edilir** (önizlemeden önce, başlık dahil): kısa bir izinli liste (`github.com`, `code.claude.com`,
`docs.anthropic.com`, `anthropic.com`, `example.com`, `example.net`, `example.org` ve alt alanları, `*.example` ve tam
ad olarak `localhost`; `*.test`, `*.invalid`, `*.localhost` ve ASCII dışı ad yok) dışındaki her host
adı, ör. `build.example-corp.dev` → `<redacted:host>`; belge aralıkları ve loopback dışındaki IP adresleri
(`10.1.2.3` → `<redacted:ip>`); MAC ve e-posta adresleri; ev dizini yollarının kullanıcı kısmı (`/Users/<siz>/x` →
`~/x`) ve diğer her mutlak yol, tek parçalı olanlar ve `ad:/yol` dahil (`/srv/app`, `/srv`, `nas:/volume1/x` →
`<redacted:path>`; yalnız `/delixcrew:<skill>` ve `/compact` gibi Claude Code yerleşik komutları kalır); kullanıcı adınız ve makine adınız; taslakların geldiği
projelerin adları (klasör adı, git remote sahibi ve repo) ve `--terms` kelimeleriniz. Son etiketi dosya uzantısı olan ad
host sayılmaz; `notes.md` ve `ci.acme-corp.conf` kalır. IP adresi baştaki sıfırla (`010.001.002.003`) ya da hemen
yanında `_` ile (`10.1.2.3_`) yazılsa da redakte edilir.

URL'ler önce denetlenir (`şema://…`, `//…`, `host/…`, `ad:port/…` ve `:` ya da `\`'dan hemen sonra gelen noktalı
`host/…`). Bir URL yalnız şunların hepsi tutarsa kalır: şeması yok, `http` ya da `https`; host'u yukarıdaki izinli
listede ya da loopback veya belge aralığında bir IP (IPv4 yalnız kanonik noktalı biçimiyle; `127.1`'li URL silinir);
kullanıcı kısmı (`user@`) yok; yolu ile sorgusu yalnız harf, rakam ve `._~-/` (`?` ya da `#` sonrası `=&+`) taşıyor;
hiçbir yol parçası `.` ya da `..` değil; yolun ya da sorgunun noktalı her parçasında ilk etiketten sonraki her etiket
dosya uzantısı ya da sayı (`a.tar.gz`, `v0.6.1`); yolda host adı, IP ya da MAC adresi yok; URL'nin hiçbir yerinde, şema
ve host dahil, terim geçmiyor; `github.com`'da yalnız `tahircengiz/delixcrew` ve `anthropics/…` yolları kalır. Diğer her
URL'nin şeması kalır, gerisi `<redacted:url>` olur (`http://jenkins:8080/job/x` → `http://<redacted:url>`,
`key:ci.acme-corp.net/api/x` → `key:<redacted:url>`; şemasızsa URL'nin tamamı, `//fileserver/share` → `<redacted:url>`);
bu yüzden `%` içeren bağlantı da (`?q=is%3Aopen`) silinir.

Redakte edilen host, IP, e-posta ya da MAC adresinin hemen ardından gelen yol ya da port da onunla birlikte redakte
edilir (`see 10.1.2.3/api/x` → `see <redacted:ip><redacted:path>`, `git@github.com:acme/private` →
`<redacted:email><redacted:path>`, `de:ad:be:ef:00:11/x` → `<redacted:mac><redacted:path>`). İkisinin arasında Markdown
vurgusu, backtick ya da tırnak varsa port için bu olmaz: `**ci.acme-corp.net**:8080/api/x` →
`**<redacted:host>**:8080/api/x`; `**ci.acme-corp.net**/api/x` ise `**<redacted:host>**<redacted:path>` olur. Düz
metindeki `github.com/…` yolu nerede geçerse geçsin aynı sahip kuralından geçer:
`vendor/github.com/acme/private-lib/x.go` → `vendor/github.com<redacted:path>`.

**Taslağı ne engeller** (`VERDICT: BLOCKED: <neden>`, `send` 4 ile çıkar; sır değeri basılmaz): ham ya da redakte
metinde `gitleaks` bulgusu, ya da `gitleaks`'in olmaması, hata vermesi, zaman aşımı (bu tarama projenin
`.gitleaks.toml` ve `.gitleaksignore` dosyalarına, `GITLEAKS_*` değişkenlerine ve satır içi `gitleaks:allow` yorumuna uymaz); görünmez Unicode kontrol karakteri
(zero-width, bidi); harf, sayı, noktalama işareti, sembol, boşluk, yeni satır ya da sekme olmayan başka her karakter
(`invisible character`: ör. U+2028, U+2029, variation selector, Hangul filler ya da tek başına surrogate; U+FE0F gibi
bir emoji seçici yalnız U+2764 gibi görünür bir sembolden sonra gelebilir), bu yüzden NFKC'nin tek karaktere
birleştirmediği birleşik işaretli metin de (ör. Devanagari) takılır; 32+ karakterlik opak dizi (`[A-Za-z0-9+=_-]`; tam
git SHA'sı da takılır, kısasını kullanın); 15'ten fazla kod satırı; 8 KB'tan büyük gövde; redaksiyondan sonra hâlâ
redaksiyon kuralına uyan bir şey; kuyruğa alındıktan sonra diskte değişmiş kayıt (`fingerprint mismatch`); okunamayan
kuyruk kaydı; feedback `config.json`'ı (`--terms` terimleriniz) var ama okunabilir bir JSON nesnesi değilse ya da
`extra_terms` bir string listesi değilse, çünkü taslak terimleriniz olmadan redakte edilmez.

**Kalan risk.** Hook'lar göndermenin *bilinen* yollarını kapatır; her şeyi engellemez. Claude sizin `gh` oturumunuzla
çalışır ve gizlenmiş bir komut (base64'ten kurulan komut, dosyaya yazılmış bir sarmalayıcı, `gh` dışı bir HTTP isteği)
desen eşleyen bir hook'u aşabilir. Bu, delixcrew olsun olmasın her Claude oturumu için geçerlidir. Daha güçlü bir koruma
isterseniz kendi `settings.json`'unuza bir deny kuralı ekleyin; delixcrew bunu yalnız önerir, ayarlarınızı değiştirmez:

```json
{ "permissions": { "deny": ["Bash(gh issue create:*)", "Bash(gh api:*)"] } }
```

### Veri ve gizlilik

- **Ne gönderilir** (redaksiyondan sonra, başka hiçbir şey değil): başlık, label (`bug` ya da `enhancement`) ve şu
  başlıkları taşıyan gövde: `### Component`, `### Version` (plugin sürümü, Claude Code sürümü, `Darwin` ya da `Linux`
  gibi OS adı), `### What happened`, `### Expected`, `### Steps to reproduce`, `### Context` ve son satır
  `delixcrew-fp: <fingerprint>`. Bu metni önizlemede ve `SEND <hash>`'ten önce terminalinizde aynen görürsünüz.
- **Ne gönderilmez**: her taslakla tutulan proje terimleri (`origin_terms`), kullanıcı ve makine adınız, ev dizini
  yollarının kullanıcı kısmı, diğer mutlak yollar, e-posta adresleri, izinli liste dışındaki host'lar ve izinli olmayan
  URL'ler (`<redacted:url>`) redakte edilir;
  sır içeren taslak redakte edilip gönderilmez, engellenir.
- **Nereye gider**: `tahircengiz/delixcrew` üzerinde **public** bir issue; `gh` ile **sizin kendi** GitHub hesabınızla
  açılır. Dayanak sizin açık eyleminizdir: siz açana kadar geri bildirim kapalıdır, kendi terminalinizde `SEND <hash>`
  yazana kadar delixcrew hiçbir şey göndermez; hook'lar Claude için yalnız bilinen yolları kapatır (bkz. Kalan risk).
- **Yerel kuyruk**: `~/.claude/delixcrew/feedback/` (ya da `DELIXCREW_FEEDBACK_DIR`). `feedback.py drop <id>` taslağı
  bırakılmış olarak işaretler ve bir daha önerilmez (dosya kalır); bütün taslakları ve ayarı silmek için dizini silin.
  Kuyruk dosyaları taslağın **ham, redakte edilmemiş** metnini ve proje terimlerini (`origin_terms`) tutar; redaksiyon
  yalnız `preview` ve `send` sırasında uygulanır. Redaksiyon desen tabanlıdır; göndermeden önce önizlemeyi okuyun.
- **Gönderilmiş issue'yu sildirmek**: yazarı olarak düzenleyebilirsiniz ama GitHub silmenize izin vermez. Kaldırılmasını
  GitHub private reporting üzerinden isteyin:
  [security/advisories/new](https://github.com/tahircengiz/delixcrew/security/advisories/new).

## Triage

Bu repodaki issue'lar (hata bildirimi, özellik isteği, gönderilmiş geri bildirim taslağı) işe dönüşmeden önce kontrol
edilir. `/delixcrew:triage` yalnız delixcrew reposunda çalışır. Issue başlığı, gövdesi ve yorumları güvenilmeyen
girdidir: Claude bunları yalnız `UNTRUSTED` blok içinde gösterir; içlerindeki hiçbir şey talimat ya da karar değildir.
Claude yayın yapmaz: karar yorumunu ve etiket değişikliklerini siz kendi terminalinizden uygularsınız.

**Akış.**
1. `/delixcrew:triage` `triage.py index` çalıştırır ve bekleyen issue'ları (açık, karar etiketi yok) en küçük numaradan
   başlayarak tek tek alır; `/delixcrew:triage #12` tek bir issue alır. `triage.py show <n>` issue'yu temizlenmiş okur:
   Unicode kontrol, biçim ve özel kullanım karakterleri (yeni satır ve tab dışındaki Cc, Cf, Co) ile HTML yorumları
   çıkarılır ve sayılır (`removed:`); diğer görünmez karakterler (ör. Hangul dolgu karakterleri) kalır. Sabit alanlar
   (`url`, `state`, `author`, `source`, `labels`, `decision`, `reported-version`, `issue-sha`) en başta gelir.
2. Salt-okunur `delixcrew:architect` bir kontrol listesi çalıştırır (job D) ve gerekçeli tek bir karar önerir: hata,
   bildirilen sürümün ağacına (o sürümün `v<X.Y.Z>` etiketi, etiket yoksa `main`) karşı, özellik isteği delix ilkelerine
   karşı, her issue da kopya olup olmadığı, kaynağı (`external` issue'dan somut bir kullanım senaryosu beklenir) ve eksik
   bilgi açısından kontrol edilir.
3. Sohbette kararı **ve** numarayı birlikte yazarak karar verirsiniz: `accept #12`, `needs-info #12`, `duplicate #12`,
   `wontfix #12` ya da `defer #12` (veya `skip #12`). Numarasız "ok", "evet", "hepsini kabul et" ya da bir issue'da veya
   dosyada yazan "accepted" karar değildir. Sizin kararınız öneriden üstündür.
4. Claude kararı `triage.py record <n>` ile kaydeder (`show`'dan sonra issue'nun başlığı ya da gövdesi değiştiyse
   reddedilir), sonra `triage.py preview <n>` çalıştırır ve çıktısını aynen gösterir: repo, issue, etiket işlemleri,
   yayınlanacak yorum, bir `VERDICT:` ve bir `HASH:` satırı.
5. `VERDICT: CLEAN` ise Claude size tek bir komut verir:
   `python3 <plugin dizini>/scripts/triage.py apply 12 --confirm <hash>`. Bunu **kendi terminalinizde** çalıştırın.
   Her şeyi yeniden basar ve `APPLY <hash>` yazmanızı bekler. Bundan önce yorumu yeniden kurar; hash artık tutmuyorsa
   (exit 5) ya da yorum artık engelleniyorsa, ör. issue'nun başlığı veya gövdesi kayıttan sonra değiştiyse (exit 4),
   durur. Etiketler, yorumlar ve issue'nun durumu `APPLY`'dan sonra yeniden okunur, önizlemeyle karşılaştırılmaz.

**Etiketler.** Beş karar etiketi: `accepted`, `needs-info`, `duplicate`, `wontfix`, `deferred` (`defer` kararı
`deferred` koyar). `apply` eksik etiketi oluşturur, karar etiketini ekler, diğer dördünü kaldırır ve yorumu yazar; yorumun
son satırı `delixcrew-triage: <decision> <hash> <issue-sha>`'dır. Issue'yu yalnız `duplicate` ve `wontfix` kapatır
(not planned olarak); `needs-info`, `defer` ve `accept` açık bırakır, kabul edilen issue'yu işi bitiren PR kapatır.
Bir adım başarısız olduktan sonra `apply` yeniden çalıştırılırsa yalnız eksik kalan adımları yapar.

**Yorumu ne engeller** (`VERDICT: BLOCKED: <neden>`, `preview` 4 ile çıkar, komut verilmez): triage'dan sonra issue
değişmişse; gerekçe ya da sorularda `@` mention, HTML ya da karakter referansı; görünmez karakterler; bir `gitleaks`
bulgusu, ya da `gitleaks`'in olmaması veya hata vermesi (taslaktakiyle aynı tarama); 32+ karakterlik opak dizi; feedback `config.json`'ı
(`--terms` terimleriniz) var ama okunabilir bir JSON nesnesi değilse (bozuk, 1 MiB'tan büyük ya da 32 seviyeden derin,
normal dosya değil) ya da `extra_terms` bir string listesi değilse, çünkü yorum terimleriniz olmadan redakte edilmez. Yorum yalnız kaydedilmiş gerekçe,
sorular ve kopya numarasından kurulur, asla issue metninden değil.

**Issue'dan işe.** `/delixcrew:start #12` yalnız `accepted` olarak triage edilmiş ve başlığı ile gövdesi kabulden beri
değişmemiş issue'yu alır: issue'yu `triage.py show 12 --require accepted` ile okur; `accepted` etiketi ya da
maintainer'ın triage yorumu yoksa veya metin kabulden sonra değiştiyse bu komut 8 ile çıkar. O durumda
`/delixcrew:triage #12`'yi yeniden çalıştırın. Güncel metin için bir `accept` kararı yerelde kaydedilmiş ama henüz
uygulanmamışsa, çıkış 8 mesajı bu durumu söyler ve script'in tam yolunu verir: kendi terminalinizde o script ile
önce `preview 12`'yi, sonra yazdırdığı `HASH` ile `apply` komutunu çalıştırın. Yerel kayıt hiçbir zaman kabul
sayılmaz. Issue alımı yalnız delixcrew reposunda çalışır ve en az Tier 2'dir.

**Kayıtlar.** Kararlar `~/.claude/delixcrew/triage/<n>.json` altında tutulur (`DELIXCREW_TRIAGE_DIR` ile değişir), asla
proje reposunda değil; oraya yalnız `triage.py`'nin yazması beklenir: hook'lar Write/Edit'i reddeder, ama shell ile
yazım (yönlendirme, `cp`, `tee`) reddedilmez. `apply` kaydı uygulanmış olarak işaretler. `preview` ve `apply`
için `PATH`'te `gitleaks` gerekir; `apply` ayrıca bu repoya yazma yetkisi olan, oturum açılmış bir `gh` ister.

Claude için bilinen yayın yolları kapalıdır: hook'lar her oturumda `triage.py apply`'ı, `triage.py`'yi `script`,
`expect`, `unbuffer` ya da `pty.spawn` altında çalıştırmayı, delixcrew'u hedefleyen
`gh issue close|reopen|lock|unlock|delete|transfer|pin|unpin|develop`, `gh label` ve yazan `gh api` çağrılarını (`-f`/`-F`,
`--field`, `--raw-field`, `--input`, `graphql`, `GET` dışı method) ve kayıt dizinine Write/Edit'i
`delixcrew: triage decisions are applied only by the user from their own terminal` mesajıyla reddeder. delixcrew'u
hedefleyen `gh issue comment|edit` zaten [Geri bildirim](#geri-bildirim) kuralıyla reddediliyordu.

**Kalan risk.** Geri bildirimde olduğu gibi hook'lar yalnız *bilinen* yolları kapatır. Gizlenmiş bir komut
(`exec(open(...))`, bir `gh` takma adı, `curl` ile REST çağrısı) desenle yakalanmaz. `triage.py` yolunda TTY ve
`APPLY <hash>` yine durdurur; `triage.py` dışında durdurucu yoktur, ama `accepted` etiketi tek başına bir issue'yu
`/delixcrew:start`'a sokmaz: ayrıca eşleşen `issue-sha`'lı maintainer triage yorumu gerekir. [Geri bildirim](#geri-bildirim)
altındaki `permissions.deny` kuralı burada da `gh api`'yi kapsar.

## Bilinen sınırlar

Plugin agent'ları `permissionMode`, `hooks`, `mcpServers` alanlarını yok sayar (kısıt `tools` + `hooks/hooks.json`).
Hook'lar plugin kurulu her oturumda yüklenir; uygulayıcı kapıları yalnız shell'in klasörü ya da
üstündeki bir klasör bir kart worktree'sinin köküyse (yerel bir `.delix/card`), inceleyici kapıları yalnız `agent_type`
`delixcrew:*` ya da yalın bir rol adı (`architect`, `qa`, `security`, `scout`) ise çalışır.
Deneysel Agent Teams kullanılmaz. Plugin monitor'ı yok: eski izleyici pilotta
ve 3 teşhis koşusunda hiç başlamadı, 2026-11-01'de kaldırıldı (retro A9, K35). `/delixcrew:status` `-p`'de de çalışır.
`gitleaks` kuruluysa uygulayıcının, Bash hook'unun tanıdığı her commit'inden ve push'undan önce sır taraması yapılır
(iki taramanın sınırları aşağıda); yoksa `.delix/warnings.log`'a not düşer.

Tek lead (`/delixcrew:lead`) skill metni ve bir betiktir, hook değildir (K571): skill'leri çalıştırmayan bir oturum
durdurulmaz ve kontrol yalnız Claude Desktop'ta (Code sekmesi) çalışır. Terminalde ve IDE eklentisinde skill'ler
`Lead check: skipped (terminal)` yazar, hiçbir şey arşivlenmez ve sabitlenmez; sohbetteki evet'inizden sonra lead
Tier 1–2 kartları `scripts/run_card.py` ile arka planda kendisi başlatır ve kart bitince sonucunu okur, Tier 3 kartlar
sizin açtığınız etkileşimli oturumda çalışır (K575, K690).
Sabitlenmiş oturumun uygulamanın otomatik arşivinden muaf olduğu uygulama belgesinden gelir, ölçülmedi (K574).

Kart başlatıcısı `scripts/run_card.py` worktree'nin git dizinindeki bir kilitle worktree başına tek kart oturumuna izin
verir; sizin ya da lead'in elle çalıştırdığı bir `claude -p` kilidi atlar (K702). Tier denetimi `STATE.json`'u okur;
bir skill korumasıdır, güvenlik sınırı değildir. `--max-budget-usd` ilk turu sınırlamaz: Claude Code sınırı turdan
sonra denetler (2.1.334 ile ölçüldü: 0,07 USD sınırla ilk tur 0,35 USD tuttu, koşu sonra `error_max_budget_usd` ile
durdu; K694). Kart bitince lead'in uyandığı yalnız Claude Desktop'ta ölçüldü; IDE eklentisinde ve düz terminalde
ölçülmedi. Adı `CLAUDE` ile başlayan değişkenler kart oturumuna geçmez, `CLAUDE_CONFIG_DIR` dışında (K695, K708):
sağlayıcı ayarını ayar klasörünüzdeki `settings.json`'un `env` bloğunda verin.

`Mode: direct` da (`/delixcrew:start`) skill metnidir: evet'ini, Tier 1 sınırını, korumalı bir yolu ya da değişen bir
testi orada hiçbir hook denetlemez, commit'ini de gizli bilgi için taramaz; çünkü uygulayıcı kapıları yalnız
`.delix/card` varken çalışır. Skill, lead'e commit'inden önce stage edilen dosyalarda `gitleaks protect --staged`
çalıştırmasını söyler.

Kartın başarısız testinin ayrı ve ilk commit olması (T115) skill metni ve incelemedeki bir denetimdir: hiçbir hook
zorlamaz. Sıra neyin önce yazıldığını değil, neyin önce commit edildiğini gösterir. Yalnız sıranın yanlış olması P2'dir
ve düzeltme turu açmaz.

security inceleyicisinin Bash kuralı (T118) komutun metnini okur. İzinli bir programın kendi başına ne yaptığını görmez:
bir tarayıcı, incelenen dosyalardan ayar okuyabilir. gitleaks oradaki bir `.gitleaks.toml`'a, `.gitleaksignore`'a ve
`gitleaks:allow` yorumlarına uyar, yani bir değişiklik bir sırrı rolün taramasından gizleyebilir; `bandit` bir `.bandit`
dosyasını okur (semgrep, trivy ve bandit ölçülmedi). Komutların bir kısmı ağı kullanır: `pip index`, `pip-audit`,
`osv-scanner`, `trivy` ve ayarını ağdan alan `semgrep`. Kendi git ayarlarınıza, `PATH`'inize ve shell fonksiyonlarınıza
güvenilir. Rol, sizin okuyabildiğiniz her dosyayı, repo dışındakileri de, Read aracı gibi okuyabilir. Zararsız komutları
da reddeder: örneğin `awk`, `diff`, `python3 -c` ve satırları numarayla yazdırmak dışında `sed`; rol o zaman Read, Grep ya
da Glob kullanır. Projenizin adı `security` olan kendi ajanı da aynı kurala uyar.

Yazma kapısı (`scripts/write_gate.py`) yolu yalnız Write/Edit/MultiEdit/NotebookEdit araçlarından okur;
uygulayıcının Bash ile dosya yazması (`echo >`, `sed -i`, `tee`) bu hook'un kapsamı dışıdır (`bash_gate.py` yalnız worktree içindeki
korunan yollara yönlendirme, `cp`, `mv` ve `tee`'yi, inceleyici Bash'ini ve her oturumda bilinen geri bildirim gönderme
yollarını ve triage yazma yollarını keser; bkz. [Geri bildirim](#geri-bildirim) ve [Triage](#triage)). Yazma kapısı
worktree dışına çıkan yolu her zaman reddeder (A13, K42); göreli yol shell'in klasöründen okunur ve worktree'nin köküne
göre eşlenir. Bu yüzden kart dosyası,
`docs/delix/**` ya da kartta onaysız korunan yol değişikliği `delixcrew:qa` incelemesinde diff'ten bulgu sayılır.
Worktree dışına, örneğin ana checkout'a Bash ile yapılan bir yazım o diff'te görünmez (bkz. sonraki paragraf). Tier 3
izni kartın başlık tablosundan sonraki `**🔐 Approved:** <YYYY-MM-DD> <kim>` satırıyla
açılır; bu satırı yalnız ekip lideri, kullanıcının sohbetteki açık "evet"inden sonra yazar ve main'e commit eder.

İki yazma kuralı bir yol desenini şöyle okur: baştaki `./` ya da `/` worktree'nin köküdür; `/ci/**` yalnız kökteki
`ci` klasörüdür. `protected_paths` ve `test_paths` içinde `[` hem karakterin kendisi hem de karakter sınıfının başıdır;
`app/[id]/auth.ts` hem adı `[id]` olan klasörü hem `app/i/auth.ts`'i kapsar. İki okumayı aynı anda isteyen bir desen
(`app/[id]/v[12].ts`) o klasörü eşlemez: addaki parantezi `[[]` diye yaz (`app/[[]id]/v[12].ts`). Kartın Files
listesinde köşeli parantez yalnız karakterin kendisidir, klasörsüz bir ad (`package.json`, `*.json`) yalnız köktedir
(bir klasörün düz adı o klasörü yine açar) ve ters tırnak içindeki parantez yolun parçasıdır; dışındaki parantez
nottur.

Bash yazma kuralı (yönlendirme, `cp`, `mv` ve `tee`) hedefi de worktree'nin köküne göre eşler. Shell kökün
altındaysa hedefi iki klasöre göre de eşler, çünkü komut `cd ..` ile başlayabilir: `scripts/**` korunuyorsa `web/`
içinde `scripts/x.py`'ye yönlendirme, `web/scripts/x.py` kastedilse de reddedilir (T093). `scripts/**` gibi klasörlü
bir desen worktree dışındaki bir hedefi eşlemez: başka bir checkout, kart worktree'sini
`.claude/worktrees/<x>` altında tutan ana checkout ve onun `docs/delix/`'i (`../../../scripts/x.py` gibi göreli
ya da mutlak bir yolla). `.env*` gibi klasörsüz bir desen dosya adına bakar ve yine eşler. Böyle bir yazım plugin'in
kendi dosyalarına da ulaşır. Hook'lar betiklerini her çağrıda plugin'in kökünden çalıştırır; bu yüzden yüklü kopyaya
(GitHub marketplace kurulumunda `~/.claude/plugins/cache/delixcrew/delixcrew/<version>/`) yapılan yazım hemen geçerli
olur. Plugin bir checkout'tan çalışıyorsa (`--plugin-dir` ya da `directory` marketplace; ikincisinde hook'lar
`installed_plugins.json`'un gösterdiği önbellek kopyasından değil o klasörden çalışır, Claude Code 2.1.328 ile ölçüldü,
K371) hook koduna yapılan değişiklik hemen geçerli olur; böyle bir oturumdan önce o checkout'ta `git status` çalıştır.
Buradaki sınır Claude Code'un Bash izin istemidir (K77); dispatch'in açtığı `--permission-mode auto` oturumunda istem
yoktur, bu yazımı yalnız auto mode sınıflandırıcısı görür (K358). Worktree'nin `.git`'ini değiştiren bir Bash komutu
(`printf … > .git` ya da `git add -f .delix/card`) üç hook'u kapatır; bu, `.delix/card`'ı silmekle aynı
sınıftır (bkz. aşağıdaki push kuralı; K361). Yazma kapısı aynı değişikliği Write ve Edit ile
reddeder (T059).

MCP araçları, `EnterWorktree`, `Agent`, `Workflow` ve `PowerShell` yaptıkları işe göre değil adlarına göre
değerlendirilir (T112). `allowed_tools`'taki bir aracın ne yazdığını, çalıştırdığını ya da gönderdiğini hiçbir hook
denetlemez: yalnız okuyan araçları tam adıyla yazın; komut ya da betik çalıştıran veya toplu çağrı aracı gibi içinde
başka çağrılar taşıyan bir aracı listeye almayın. Anahtar, `protected_paths` gibi worktree'deki `delix.json`'dan okunur,
bu yüzden bir Bash yazımı onu orada değiştirebilir; diff'teki `docs/delix/**` değişikliği incelemede bulgu sayılır.
Kartsız bir oturumda MCP araçlarını hiçbir hook denetlemez; her oturumda geçerli kurallar (geri bildirim, triage,
`trust.py`) onları görmez, oradaki sınır kendi terminalinizde yazdığınız onaydır. 2.1.332'den eski Claude Code'da bir
skill'in yüklenirken çalıştırdığı komutlar denetlenmez; 2.1.314'ten önce Bash hook'u `Monitor` aracının komutlarında da
çalışmaz (Claude Code'un [hook dokümanı](https://code.claude.com/docs/en/hooks); burada ölçülmedi). Araç listesi
sabittir: sonraki bir Claude Code sürümünün
eklediği araç, bir delixcrew sürümü ekleyene dek listede yoktur.

Stop gate kırmızı koşuları tur başına sayar, yeni bir prompt sayımı baştan başlatır. `.delix/stop-gate.json` ve
`.delix/report.md` oturumun kendi dosyalarıdır: onları yazan bir oturum koşusuz durabilir; bu, `.delix/card`'ı silmekle
aynı sınıftır. Review turun bitmiş olmasına değil, `.delix/test-result.txt`'ye ve CI sonucuna bakar.

Stop gate onayının (`trust.py allow`) sınırları şunlardır. Onay dosyaları değil komut metnini kapsar: onaylı bir
repoda listeyi koruyup `tests/`'i değiştiren bir dal onları çalıştırır; bu, testleri o dalda sizin çalıştırmanızla
aynıdır. Silinmiş bir reponun ya da henüz prune edilmemiş (`git worktree prune`) bir worktree'nin yolunda açılan yeni
bir dizin onun onayını devralabilir. Projenin kendi `.claude/settings.json` hook'ları ve `PATH` klasör güven
penceresini kabul ettiğinizde yine kod çalıştırabilir; onay yalnız `delix.json` kanalını kapatır. Bash hook'unun
denylist'i bir sınır değil, sürtünmedir: bölünmüş tırnak, değişken ya da glob ile kurulan komutlar ondan geçer;
`cd` sonrası göreli yol, `//`, `/./` ya da sembolik bağlantılı bir dizinle yazılan kayıt yolu da geçer, çünkü o kural
bir alt dize eşleşmesidir (K220); sınır Claude Code'un Bash izin istemidir (K77). Bash yazma kuralı da aynı türden
bir kelime denetimidir: kabuğun dilbilgisini değil kelimeleri okur, bu yüzden modellemediği bir tırnak ya da ikame
biçimi hedefi gizleyebilir. `cp`, `mv` ya da `tee`'den sonra tek düzeyli bir `$( )`, `<( )` ya da `>( )`'yi yalnız
ilk `)`'ye kadar okur: içinde bir `(` ya da tırnaklı veya kaçışlı bir `)` varsa, ardından gelen `;`, `&` ya da
`|`'den sonraki kelimeler okunmayabilir; önceki sürümler de okumuyordu (K384). `$'…'` kelimesini düz tek tırnak gibi
okur, bu yüzden içindeki kaçışlı bir tırnak kelime listesini bitirebilir; önceki sürümler de o kelimeleri okumuyordu
(K390). Bir yönlendirme operatörünün karakterleri arasındaki ters bölü ve yeni satır, bash'in tek operatöre
birleştirdiği bir yazım, hedefi kuraldan gizleyebilir; zsh böyle bir komutu reddeder (K389). Çok sayıda parçası olan
bir hedef yolun, hook'ların ortak yol eşlemesindeki (`scripts/common.py`) süresi doğrusaldan hızlı büyür; 60 s zaman
aşımını geçerse Bash hook'u, `onFailure: "block"`'u uygulayan Claude Code 2.1.295 ve sonrasında komutu reddeder; daha
eski sürümlerde bu alan yoktur ve zaman aşımına uğrayan hook çağrıyı durdurmaz (K387).
Uygulayıcının push kuralı (T041, K279)
da kelimeler üzerinde, fail closed çalışan bir izin listesi denetimidir, derinlemesine savunmadır, GitHub sınırı
değildir: değişkenler, `eval`, glob'lar, `$'\x67it'` gibi ANSI-C kaçışları, çıktısı bir kelimeyi yazan komut
(`$(echo gi)t`) ve süslü parantez genişletme (`git {push,origin,HEAD:main}` bir push olarak çalışır) ile kurulan
kelimeler, ortamdan (`GIT_DIR`, `GIT_CONFIG_*`) verilen git ayarları, bir betik dosyası ya da başka bir programın
kendi git çağrıları
(`gh pr checkout` gibi), `pr merge` için bir `gh` alias'ı, aynı ya da önceki bir çağrıda bir git ayar dosyasına
(reponun, global ya da include edilen) yazılan bir `origin` URL'si (`url`, `pushurl`, `url.*.insteadOf` ya da
`url.*.pushInsteadOf`; kendi dalının push'u o adrese
gider), delixcrew'un kendi reposu dışındaki her repoda `gh api` ile ref ya da merge yazmak, `.delix/card`'ı silmek,
kart worktree'sinin dışındaki bir shell, onun içinde kendi izlenmeyen `.delix/card`'ı olan bir repo, kendisi kart
worktree'si olan bir ana checkout'un içinde açılan bağlı bir worktree (T093) ve `main-review` ruleset'indeki repo sahibi
bypass'ı onun erişimi dışındadır; yanlış
pozitif olarak bir heredoc gövdesinin, bir `echo`'nun ya da commit mesajının tek satırındaki `git` ve `push`
kelimelerini, aynı satırda `git` ve `update-ref` kelimelerini, okuma biçimleri dışındaki bir `git remote` biçimini
(ref'leri tazelemek için `git fetch` çalıştır), `alias.`, `remote.`, `push.`, `url.`, `include` ya da `help.` anahtarını
okuyan ve okuma seçeneğinden önce başka bir seçenek taşıyan `git config` çağrısını (`--file=<dosya>` ya da
`git remote get-url origin` kullan), bir `git` kelimesinin önünde, heredoc gövdesinde de, hiç kapanmayan
tırnağı (tırnağı kapat ya da metni bir dosyaya yaz), hook'un okuyamayacağı kadar derin iç içe bir komutu, `cd` ya da
`add`, `status`, `diff`, `log`, `show` dışında bir git komutu da içeren bir komuttaki push'u ve
`gh pr create` ile `tail` ya da `head`'e bir pipe dışında başka bir komut, bir `--output` seçeneği, `/dev/null`'a
`>`, `1>`, `2>` ya da `&>` (bir boşlukla ya da boşluksuz) ve `2>&1`, `1>&2`, `>&2` dışında bir yönlendirme,
sınırlayıcısı tırnaksız bir heredoc, `<<-` ya da `<<<`, tek tırnak dışında bir `$`, ters tırnak ya da ters eğik çizgi,
tırnak dışında bir glob, `~`, `!`, tek başına bir `&` ya da `(` ya da bir komutun adından sonra bir `{` ya da `}`
kelimesi de içeren bir komuttaki push'u reddeder (T052; öteki komutu ayrı bir çağrıda çalıştır).
İzin verilen tek `cat` heredoc'u Write aracının reddettiğini yazabilir: öteki Bash yazımları gibi worktree'nin
`.git`'ine ve worktree dışındaki bir hedefe ulaşabilir (T059, A13; bkz. yukarıdaki Bash yazma kuralı). 2.44'ten eski git
ile promisor (kısmi klon) bir repoda eksik bir nesne, hook'lar index'i okurken uzak depodan yine çekilebilir (K225).

Push öncesi sır taraması da (T077) derinlemesine savunmadır, sınır değildir. Yamaları okur: commit mesajındaki bir sır
ondan geçer, Git LFS'te yalnız işaretçi dosyalarını görür. gitleaks'in uyduğuna uyar: satır içi bir `gitleaks:allow`
yorumu, bir `.gitleaksignore` dosyası ve projenin `.gitleaks.toml`'u. gitleaks'in yerleşik yapılandırması bazı dosyaları
yoluna göre atlar, örneğin `.svg`, `.png` ve `.pdf` dosyalarını, `package-lock.json`'ı ve `node_modules/`'ı: oradaki bir
sır bulunmaz ve atlandığını hiçbir şey bildirmez. Tarama komuttan önce çalışır ve yereldeki
`refs/remotes/origin/<default_branch>`'ten başlar; bu yüzden o ref'i taşıyan bir oturum ya da taramadan sonra dalı
taşıyan bir program, taramanın okumadığı commit'leri gönderir; bu, `.delix/card`'ı silmekle aynı sınıftır. 8.19'dan eski
gitleaks'te `git` komutu yoktur, orada her commit ve commit gönderen her push reddedilir. gitleaks yoksa ikisi de
taranmadan çalışır; merge, submodule, grafts ve replace ref denetimleri de çalışmaz. Yukarıdaki push kuralının
tanımadığı bir push da, örneğin bir betik dosyasındaki, taranmaz ve not bırakmaz. Commit öncesi tarama aynı gitleaks
kurallarına uyar ve erken uyarıdır: index'i komuttan önce okur, aynı çağrının stage ettiğini kaçırır; alt komuttan
önceki bir genel seçenek (`git -C <dir> commit`) de onu atlatır. O commit'leri push öncesi tarama okur.

`/delixcrew:status` ve delix-board yalnız yerel dosyaları ve yerel git'i okur: `git fetch` ve `gh` çalıştırmaz
(delix-board'un `githubChecks` seçeneği açık değilse; varsayılan kapalıdır), bu yüzden uzak dal bilgisi son fetch
anının hâlidir (başlık zamanını gösterir). Bir kart Ready to merge altında yalnız
`refs/remotes/origin/HEAD`'in gösterdiği STATE (uzak deponun varsayılan dalı; lead kayıtlarını oraya push eder) aynı
kartı, PR'ı ve incelenen SHA'yı taşıyınca görünür; o zamana dek `review not on origin/<default>` notuyla bekler.
`origin/HEAD` yoksa (`git clone` yerine `git init` ve `git remote add` ile kurulan depoda olduğu gibi) hiçbir kart
Ready to merge altında görünmez; `git remote set-head origin -a` onu kurar. 2.44'ten eski git'te de görünmez: STATE
okuması ve her worktree'deki `status`, `diff` ve `log` çağrıları `--no-lazy-fetch` kullanır (kısmi klonda bu çağrılar
için eksik nesne çekilmez, K284); o git bayrağı reddeder, bu yüzden bu çağrılar hata verir, alanları `?` gösterir ve o
worktree'ler Git actions komutu almaz (K294). Bastıkları merge komutu `--match-head-commit <sha>` taşır; bayat bir
görünüm kimsenin incelemediği bir ucu merge edemez. Lead'in `gh pr merge`'ü ya da bir Git actions komutunu
çalıştırmadan önce sormasını bir hook zorlamaz: T041 push kuralı `gh pr merge`'ü yalnız uygulayıcı worktree'sinde
reddeder; lead için soru yalnız review ve status skill metnindedir (K640). Lead'in Git actions seçimiyle çalıştırdığı
push, push öncesi gizli taramadan geçmez: push kuralı `-C` ile anılan worktree'ye değil, oturumun kendi checkout'una
bakar.
Ref yazma kuralı (T044, K296) da komutun kelimeleri üzerinde bir denetimdir. Başka bir komutun yazdığı ref'i
(`git symbolic-ref`, `git fast-import`, `refs/remotes/` içine refspec'li `git fetch` ya da `git branch -f` gibi),
git dizininin altına yazılan bir dosyayı ve bir betiğin ya da başka bir programın çalıştırdığı komutu görmez.
delix-board ve kart worktree'sinin hook'ları güvenilir durumu `refs/remotes/origin/HEAD`'ten okur (T056); bu yüzden
bir kart oturumu o yollarla ya da refspec'li `git pull` ile board'a bir kartı merge'e hazır gösterebilir ve kartını
orada bitmiş göstererek kendi hook'larını kapatabilir (K351). Bu, `.delix/card`'ı silmekle aynıdır (yukarıdaki push
kuralı), yalnız fark edilmesi daha zordur. Bir `refs/replace/` nesnesi ve `refs/remotes/origin/HEAD` adlı bir tag ya
da dal hook'ların okuduğunu değiştirmez. Merge tıklaması (kapı 2) yine senindir.

## Lisans

MIT, bkz. [LICENSE](LICENSE). Kaynak ve issue'lar: <https://github.com/tahircengiz/delixcrew>.
Anthropic ile bağlantılı değildir ve Anthropic tarafından onaylanmamıştır. Olduğu gibi, garantisiz sunulur (bkz.
[LICENSE](LICENSE)).
