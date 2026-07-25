# rmecabhandic 開発計画

## 基本原則

- `handic-py` の固定コミットと辞書 snapshot から互換 fixture を作り、推測で結果を決めない。
- CLI backend を先に完成させ、Rcpp は測定と配布要件が揃うまで導入しない。
- Unicode、feature、process/OS、公開 API を別々に test できる単位にする。
- 各 Phase の exit criteria を満たすまで次 Phase の公開範囲を広げない。

## Phase 0: 仕様固定と実験

### 目的

不明点を実機データで解消し、互換仕様と配布形態を決める。

### 作業

1. HanDic、`handic-py`、MeCab、`mecab-python3`、`jamotools` の参照 version/commit を lock file に記録。
2. Python の6 APIを次の corpus で実行し JSON golden fixture を生成。
   - README 例
   - 空文字、空白のみ、tab/newline
   - 句読点、引用符、comma
   - known/unknown Hangul、固有名、Latin、数字、emoji
   - 漢字、Hangul/Hanja 混在
   - NFC Hangul、canonical Jamo、Compatibility Jamo、単独 trailing Jamo
3. `None`、不正 mode、不正型、ill-formed Jamo の Python 例外を記録。
4. Windows 11、macOS、Linux で MeCab CLI の stdin、UTF-8、`-r`、空白/非ASCII path、line ending を spike。
5. CLI custom output format と default raw format を比較し、quoted feature と空白復元を検証。
6. HanDic binary 同梱、external download、user-installed dictionary の CRAN size/license/更新性を比較。
7. NA と scalar/vector input の R 公開契約を design decision record (DDR) で確定。

### 成果物

- version manifest
- Python golden fixture と生成手順
- Windows/macOS/Linux spike report
- API/NA/vectorization DDR
- dictionary distribution DDR

### Exit criteria

- 6 API の正常系・主要 edge case が実測されている。
- Windows 11 で採用する MeCab CLI と null-device/path 規約が決まっている。
- `ARCHITECTURE.md` と `API_COMPATIBILITY.md` の Open Questions 1–8 のうち実装 blocking なものが解消している。

## Phase 1: package skeleton と基盤層

### 目的

解析 API をまだ広げず、独立して検証できる基盤を作る。

### 作業

1. R package skeleton、`DESCRIPTION`、license notices、`testthat`、CI matrix を作成。
2. classed conditions と configuration object を実装。
3. executable/dictionary discovery と dictionary validation を実装。
4. OS adapter（null device、path、argument、encoding、line ending）を実装。
5. Hangul/Jamo codec を実装。
6. named feature schema と CSV parser を実装。
7. MeCab port interface と fake backend を定義。

### テスト

- 全 modern Hangul syllable round trip
- feature quoted comma/quote
- path with spaces/non-ASCII
- missing/broken dictionary
- fake backend contract

### Exit criteria

- OS 非依存 unit test が全て通る。
- magic feature index が schema module 外にないことを static check できる。
- dictionary/configuration error が actionable である。

## Phase 2: MeCab CLI backend と低水準解析

### 目的

UTF-8/Jamo 入力を HanDic で解析し、backend-neutral token record を得る。

### 作業

1. safe process invocation（argument vector、stdin、stdout/stderr、exit status）を実装。
2. raw `parse()` path を実装。
3. structured output parser を実装。
4. BOS/EOS、未知語、quoted CSV、multi-line の処理を実装。
5. whitespace/source alignment utility を実装。
6. timeout/interrupt/large-input の方針を決める。

### テスト

- fake executable による error/encoding/exit test
- HanDic integration test
- Windows 11 の `nul` と path test
- raw output golden comparison
- unknown category matrix

### Exit criteria

- 三 OS で README sample の raw node 列が一致する。
- stderr/non-zero/encoding failure を取り違えない。
- CLI adapter 以外に OS 分岐が漏れていない。

## Phase 3: Python 互換公開 API

### 目的

6 API を公開し、`handic-py` との意味的互換を成立させる。

### 実装順

1. `parse()`
2. `pos()` と `tokenize()`
3. `pos_tag()` と unknown fallback
4. `tokenize_hangul()`
5. `convert_text_to_hanja_hangul()` と空白復元

### 作業

- roxygen2 documentation と examples
- 入力型、空文字、NA、mode contract
- stable data-frame schema
- Python differential fixture runner
- compatibility exception list

### Exit criteria

- golden corpus で token boundary、surface、lemma、POS、Hanja、空白が合意した許容差内で一致。
- Windows 11 を含む CI が green。
- 公開関数から Python/`reticulate` への runtime dependency がない。
- examples がネットワークなしで再現可能。

## Phase 4: 堅牢化、性能、リリース準備

### 目的

研究利用と配布に耐える品質にする。

### 作業

1. 長文、multi-byte、数万 token の benchmark と memory profile。
2. process 起動 overhead を測定し、安全な batching/persistent process の要否を判断。
3. fuzz/property test（Unicode、CSV、source alignment）。
4. dictionary version reporting と compatibility warning。
5. installation diagnostics（例 `handic_diagnose()`）を設計。
6. user-facing vignette：installation、API compatibility、Windows troubleshooting、license/citation。
7. `R CMD check --as-cran`、win-builder/rhub 相当、sanitizer を実施。
8. supply-chain と binary provenance を記録。

### Exit criteria

- CRAN 相当 check が三 OS で通る。
- path に空白/非ASCIIを含む Windows 11 clean install test が通る。
- license notice と dictionary provenance がレビュー済み。
- 性能限界と入力サイズ方針が文書化されている。

## Phase 5: 安定化後の拡張

### Track A: corpus layer

互換 core の上に別レイヤーとして以下を設計する。

- `ko_count()`
- `ko_dfm()`
- `ko_kwic()`
- corpus/batch mapping

core API の戻り値を再解釈せず、内部 token record の安定版を利用する。quanteda 等との連携は Suggests とし、core dependency を増やさない。

### Track B: Rcpp/C++ backend feasibility

1. CLI process overhead が実用上の bottleneck か benchmark で確認。
2. MeCab C API の system dependency、Windows ABI/binary 配布、CRAN policy を調査。
3. RAII、R interrupt、UTF-8、length-aware node surface、CSV parser を備えた prototype を作る。
4. CLI と C++ に同一 backend contract/differential test を実行。
5. 完全一致と配布可能性を満たした場合のみ opt-in backend として公開。
6. 十分な運用期間後に既定 backend の変更を検討。

### Exit criteria

- corpus layer は compatibility core から依存されない。
- C++ backend は CLI と同じ public result を返す。
- backend 選択がユーザーコードの API を変えない。

## テスト matrix

| 軸 | 最低構成 |
|---|---|
| OS | Windows 11, current macOS, Ubuntu LTS |
| R | oldrel, release, devel（可能な範囲） |
| path | ASCII、空白、韓国語/日本語 |
| input | empty、NA、known、unknown、punctuation、Hanja、mixed、long |
| Unicode | NFC syllable、Jamo、Compatibility Jamo、isolated Jamo、emoji |
| backend | fake、CLI、将来 C++ |
| dictionary | bundled/reference、external valid、missing、wrong dictionary |

## リスク管理

| リスク | 影響 | 対策 |
|---|---|---|
| Python README と実装のずれ | 誤った互換仕様 | commit 固定の differential fixture、upstream 確認 |
| Windows MeCab distribution 差 | 起動不能/文字化け | 対象 build 固定、clean VM CI、診断機能 |
| CLI quoting | 空白 path で失敗 | argument vector、shell 非経由、実機 test |
| CSV の quoted comma | feature 列ずれ | CSV parser、schema validation |
| Unicode 結合差 | token 値不一致 | 全 syllable/property test、jamotools oracle |
| 辞書 version drift |解析結果変化 | version manifest、snapshot fixture |
| binary/package size | 配布不能 | Phase 0 DDR、辞書分離案 |
| C++ ABI | Windows/CRAN failure | CLI を既定維持、後期 opt-in |

## Open Questions

### Phase 0 で必ず解決

1. HanDic binary の同梱方式と更新 cadence。
2. 対象 Windows MeCab build と installation support boundary。
3. Windows null device、UTF-8 stdin、argument quoting の実測結果。
4. R の NA と vectorization contract。
5. surface mode の README/実装差、不正 mode の扱い。
6. `jamotools` と R codec の isolated Jamo 互換仕様。
7. raw `parse()` の byte-level 互換範囲。
8. MeCab CLI での whitespace/source offset の再現可能性。

### リリース前に解決

9. HanDic seed/model/binary と MeCab binary の license notice/provenance。
10. CRAN package size と system requirement の許容性。
11. dictionary mismatch を error にするための確実な識別子。
12. long input の上限、timeout、interrupt semantics。
13. minimum R version と外部 process packageを使うか base `system2()` に限定するか。

### 安定化後に判断

14. `unknown_fallback` や low-level feature record を公開するか。
15. batch/vectorized API と corpus layer の戻り値。
16. Rcpp backend を導入するだけの性能上の根拠があるか。
