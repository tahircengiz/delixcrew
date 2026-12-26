# kisa-status: single-session request

## Request
`STATUS.md` 277 KB ve başlığı eski (0.8.0, gerçek 0.11.1); lead'in `start` skill'i onu her işte okuyor. Bugünkü dosya
içeriği hiç değişmeden `STATUS-history.md` olsun, yerine en fazla 8.192 baytlık güncel bir durum sayfası gelsin
(kaynak: `docs/research/reports/2026-12-26-context-mode-dersleri.md`, O1).

## Done when
- `tests/status_tests.sh` değişiklikten önce kırmızı, sonra yeşildir ve şunları denetler: `STATUS.md` en fazla 8.192
  bayt; yazdığı delixcrew sürümü `plugins/delixcrew/.claude-plugin/plugin.json` ile aynı; tek "Sıradaki K numarası"
  satırı var ve iki dosyadaki en büyük `**K<n>**` değerinden büyük; `STATUS-history.md` var. macOS bash 3.2 ve Python
  3.9 ile de çalışır. Tüm test kümesi yeşildir.
- `STATUS-history.md`, taban commit'teki `STATUS.md` ile bayt bayt aynıdır (`cmp`).
- Yeni `STATUS.md` güncel sürümleri, açık işi, açık riskleri, numara kuralını (§42, K809) ve §1–§41 ile
  `STATUS.md:<satır>` atıflarının artık `STATUS-history.md`'de olduğunu yazar; README, README.tr ve iki site ana
  sayfasındaki karar kaynakları geçmiş dosyasını gösterir. Kapandığı doğrulanamayan iş "doğrulanmadı" diye yazılır.

## Out of scope
- `plugins/**`, `docs/delix/delix.json`, `.github/**`, var olan testler; eski kart ve spec'lerdeki `STATUS` atıfları.
- "Lead `STATUS.md` okur" diyen satırlar; raporun O2, O4, O5 ve O8 maddeleri.

## How to build (not acceptance criteria)
- Work on a new branch `claude/kisa-status-1360dc`, never on the default branch. Commit there; leave `docs/delix/` out
  of the commits.
- Before the first edit run `for t in tests/*_tests.sh; do bash "$t" || exit 1; done` and note the tests that are
  already red.
- For each criterion write a failing test first and see it red for the expected reason: the missing or wrong
  behaviour, not a typo or an error. Then make it green. Never change or weaken an existing test.
- Before you say done, run the full test command fresh. Report per criterion the command and its result, the red
  and green lines included, then your assumptions and what you left out.
- Do not change this request or its file: the review takes its criteria from the file.
- Do not merge and start no reviewer of your own. The review is
  `/delixcrew:verify kisa-status --request docs/delix/verifications/2026-12-26-kisa-status.request.md`.
