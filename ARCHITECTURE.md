# rmecabhandic アーキテクチャ設計

## 1. プロジェクト目的

`rmecabhandic` は、現代韓国語用 MeCab 辞書 HanDic を R から利用するためのRパッケージおよびプロジェクトである。第一段階では Python や `reticulate` に依存せず、次の経路を採用する。

```text
R public API
  -> rmecabhandic compatibility/service layer
  -> MeCab CLI adapter
  -> HanDic binary dictionary
```

優先順位は、(1) `handic-py` との解析結果の一致、(2) Windows 11 での確実な動作、(3) UTF-8 と Hangul/Jamo の明示的な処理、(4) 将来の MeCab C++ API への交換可能性、の順とする。

本設計は 2026-07-25 に次の既定ブランチを調査した結果に基づく。

- [HanDic `98c9387`](https://github.com/okikirmui/handic/tree/98c93872e538f1d510693fd12c9403288134ff96)
- [handic-py `a4d6ad6`](https://github.com/okikirmui/handic-py/tree/a4d6ad6bd30ff1d1b972ed5d457f07ee9287f4d4)
- [RMeCab `2a11093`](https://github.com/IshidaMotohiro/RMeCab/tree/2a11093f6a69ee11584aa0e2e8b32a59d1b9f092)

## 2. HanDic / handic-py / rmecabhandic の関係

HanDic は言語資源、学習済みモデル、辞書構築設定を所有する。`handic-py` は HanDic の binary snapshot、MeCab Python binding、`jamotools` を組み合わせ、パス解決、Jamo 変換、feature 解釈、高水準 API を提供する。

`rmecabhandic` は `handic-py` のコードを呼ばず、その公開 API の意味と現在の実装結果を参照仕様とする。辞書の言語学的仕様は HanDic を正とし、API 上の選択（原形、未知語 fallback、漢字混じり表記）は `handic-py` を正とする。

RMeCab は MeCab の初期化、node 走査、R オブジェクト生成の参考になるが、日本語辞書の feature 配列、品詞名、原形位置、native encoding 前提を継承しない。初期版は RMeCab に依存も fork もしない。

## 3. 推奨アーキテクチャ

依存方向を一方向にする。

```text
public API
   |
compatibility policy (Python semantics, R scalar/NA contract)
   |
analysis service
   +-- Unicode/Jamo codec
   +-- feature CSV decoder + named schema
   +-- whitespace reconstruction
   |
MeCab port (interface)
   +-- CLI adapter (Phase 1)
   `-- C++ adapter (future)
   |
platform + configuration
   +-- executable discovery
   +-- dictionary discovery/validation
   `-- process/encoding/null-device policy
```

MeCab port の内部戻り値は、backend に依存しない token record とする。

```text
surface_jamo, feature_raw, features, byte_start?, byte_length?, status
```

CLI で位置情報が得られない場合は `surface_jamo` を入力上で順に照合する。C++ backend では node の length/status を利用できる。公開 API はこの差を認識しない。

## 4. モジュール構成

想定する R ファイルと責務は次のとおり。名称は実装時に変更してよいが、責務の混在は避ける。

| モジュール | 主な責務 | 公開 |
|---|---|---|
| `R/api-parse.R` | `parse()` | yes |
| `R/api-tokenize.R` | `tokenize()`, `tokenize_hangul()` | yes |
| `R/api-pos.R` | `pos()`, `pos_tag()` | yes |
| `R/api-hanja.R` | `convert_text_to_hanja_hangul()` | yes |
| `R/analysis-service.R` | API 共通の解析 orchestration | no |
| `R/feature-schema.R` | feature 名、位置、欠損規則、検証 | no |
| `R/feature-parser.R` | RFC 4180 相当の CSV field 分解 | no |
| `R/hangul-codec.R` | syllable/Jamo の分解・結合 | no |
| `R/mecab-port.R` | backend interface | no |
| `R/mecab-cli.R` | `system2()` 等による CLI 実装 | no |
| `R/platform.R` | OS 判定、null device、path、process | no |
| `R/config.R` | executable/dictionary 探索、診断 | 一部 |
| `R/conditions.R` | condition class とメッセージ | no |

`ko_count()`、`ko_dfm()`、`ko_kwic()`、コーパス処理は compatibility core に入れない。後続の `R/corpus-*` レイヤーで、安定した token record を消費する。

## 5. 公開 API 設計

初期版は Python と同じ主名を使う。

```r
parse(text, jamo = TRUE)
tokenize(text, jamo = TRUE)
tokenize_hangul(text, mode = c("base", "surface"))
pos(text, jamo = TRUE)
pos_tag(text, jamo = TRUE)
convert_text_to_hanja_hangul(text, jamo_input = TRUE)
```

### 共通入力契約

- `text` は UTF-8 の長さ 1 の character とする。ベクトル化は core の外で明示的に行う。
- factor や数値を暗黙変換しない。長さ 0、長さ 2 以上は classed error。
- R の `NA_character_` は Python に対応物がないため、R の型システム上の拡張として伝播する。
- `extra_args` の自由文字列と backend/tagger object の注入は初期公開 API に出さない。任意 CLI option は quoting と再現性を壊すため、内部 test seam または明示的な低水準 API に限定する。
- `mode` は `"base"` / `"surface"` のみを受理する。現行 Python 実装は `"base"` 以外をすべて surface とするが、typo の黙認は互換性に含めない。

### 戻り値

- `parse()`：MeCab の raw UTF-8 character scalar。通常は末尾 `EOS\n` を含む。
- `tokenize()` / `tokenize_hangul()`：unnamed character vector。
- `pos()`：`surface`, `pos` の character 列を持つ data frame/tibble 非依存 data frame。
- `pos_tag()`：`token`, `pos` の character 列を持つ data frame。
- `convert_text_to_hanja_hangul()`：UTF-8 character scalar。

Python の list of tuple を R の data frame に写す点は「意味的互換」であり、型の完全互換ではない。列名は安定 API とする。

### 空文字と NA

| API 群 | `""` | `NA_character_` |
|---|---|---|
| `parse()` | 原則 `"EOS\n"`（実 MeCab の出力を保持） | `NA_character_` |
| token API | `character(0)` | `NA_character_` |
| pair API | 0 行 data frame | 1 行の両列 `NA_character_` |
| 漢字変換 | `""` | `NA_character_` |

NA 行を結果と誤認しないよう、内部では解析前に処理し、属性 `handic_na = TRUE` を付ける案を Phase 0 で評価する。より単純な「NA は全 API で error」も Open Question とする。

## 6. Python 版との互換性方針

互換の優先順位は次のとおり。

1. 固定した HanDic binary と同じ MeCab version/設定での token 境界
2. Jamo/raw surface、完成形 surface、base、Sejong tag の選択
3. 未知語 fallback
4. 句読点と空白の扱い
5. raw output の改行・EOS
6. R 固有の戻り値表現

現行 `handic-py` の実装上の挙動：

- `parse()` は既定で Hangul syllable を canonical Jamo に分解して MeCab に渡す。
- `pos()` は node surface と feature index 0 を返す。
- `tokenize()` は `pos()` の surface のみを返す。
- `pos_tag()` は index 5（辞書項目）と index 10（Sejong tag）を返す。base が `NULL`/空/`*` なら既定で raw surface を完成形 Hangul へ best-effort 結合する。
- `tokenize_hangul(mode="base")` は `pos_tag()` の token、surface mode は raw surface を Jamo 結合した値を返す。
- `convert_text_to_hanja_hangul()` は index 7 があればそれを、なければ node surface を使い、入力中の空白等を位置照合で復元して全体を Jamo 結合する。

README には surface mode が「7th feature」を使うとの説明があるが、調査コミットのコードは raw node surface を使う。ここではコードを参照挙動とし、この差を upstream 確認事項にする。

また、調査コミットでは `@lru_cache(maxsize=8)` が `MECAB_ARGS` 行末コメントに混入しており `get_tagger()` は実際には cache されない。これは解析意味ではなく性能上の偶発的挙動なので模倣しない。

## 7. HanDic feature 仕様

HanDic の辞書 CSV は、先頭の MeCab 列（見出し、left id、right id、cost）に続いて 11 feature を持つ。MeCab 出力の feature index は次のとおり。

| 0-based | 定数名案 | 意味 | 例 |
|---:|---|---|---|
| 0 | `POS1` | 品詞1 | `Noun` |
| 1 | `POS2` | 品詞2 | `普通` |
| 2 | `POS3` | 品詞3 | `動作` |
| 3 | `CONJUGATION_BASE` | 活用形/活用語基 | `語基2` |
| 4 | `CONNECTION` | 接続情報 | `2接続` |
| 5 | `LEMMA` | 辞書項目・原形 | `놀다01` |
| 6 | `SURFACE` | 完成形表層形 | `놀아` |
| 7 | `HANJA` | 漢字または漢字/Jamo 混在表記 | `男학생` |
| 8 | `NOTE` | 補足・原語・同音語識別 | `신체의 일부` |
| 9 | `LEVEL` | 学習レベル | `A`, `B`, `C` |
| 10 | `SEJONG_POS` | 21世紀世宗計画品詞タグ | `NNG` |

magic number は禁止する。単一の immutable schema object を設ける。

```r
.handic_feature_schema <- c(
  pos1 = 1L, pos2 = 2L, pos3 = 3L,
  conjugation_base = 4L, connection = 5L,
  lemma = 6L, surface = 7L, hanja = 8L,
  note = 9L, level = 10L, sejong_pos = 11L
)
```

R の添字が 1-based であることを schema 内だけに閉じ込め、呼出側は `.feature_get(record, "lemma")` を使う。parser は最低 11 field に pad し、11 超は schema mismatch warning/error とする。feature は単純な `strsplit(",")` ではなく quoted comma を扱える CSV parser で読む。実例の `","` や引用符を壊してはならない。

未知語定義 `unk.def` も同じ 11-field schema であり、lemma/surface/hanja 等は `*`、Sejong tag は文字種に応じ `NNG`, `NNP`, `SH`, `SL`, `SS`, `SW`, `NR`, `SN`, `SP` 等となる。HANGEUL の unknown grouping は `char.def` で最大 2 code point の候補を作り得るため、未知語の token 境界を R 側で再分割しない。

binary 配布に必要な HanDic ファイルは `char.bin`, `dicrc`, `matrix.bin`, `sys.dic`, `unk.dic`。`handic-py` はこれに dummy `mecabrc` と `version` を同梱する。

## 8. Unicode/Jamo 処理設計

HanDic は UTF-8 を受け取るが、Hangul Syllables (`U+AC00..U+D7A3`) はそのままではなく、Hangul Jamo の leading (`U+1100` 系)、vowel (`U+1160` 系)、trailing (`U+11A8` 系) へ分解する必要がある。Compatibility Jamo (`U+3130..U+318F`) への単純 NFD ではない。

専用 codec は次を提供する。

- `.hangul_to_jamo(text)`：HanDic 入力用。syllable のみを L/V/T に算術分解し、漢字、Latin、空白、句読点、既存 Jamo は保持。
- `.jamo_to_hangul(text)`：有効な L/V/T 列を syllable に結合。独立した trailing Jamo（例 `ᆻ`）は Python `jamotools.join_jamos()` と同等の表示（例 `ㅆ`）になるか golden test で固定。
- `.utf8_validate(text)`：不正 byte sequence を解析前に拒否。

一般的な Unicode NFD/NFC を無条件に全文へ適用しない。NFC は既存の Jamo 境界を意図せず変える可能性がある。Python `jamotools` の挙動を、現代 Hangul 全 11,172 syllable、単独 Jamo、Compatibility Jamo、混在文字列で differential fixture 化する。

表層形は区別する。

- `surface_jamo`：MeCab node の raw surface。`tokenize()` / `pos()` 用。
- `surface_hangul`：raw surface を best-effort 結合。`tokenize_hangul(..., "surface")` 用。
- `lemma`：feature index 5。既に通常は完成形 Hangul。
- `dictionary_surface`：feature index 6。診断・将来 API 用で、surface mode の初期互換実装には使わない。

## 9. MeCab 呼び出し設計

### executable と辞書

優先順位を明示して探索する。

1. 関数引数による明示指定
2. `options("rmecabhandic.mecab"=..., "rmecabhandic.dicdir"=...)`
3. 環境変数 `RMECABHANDIC_MECAB`, `RMECABHANDIC_DICDIR`
4. package が同梱する dictionary
5. OS別の既知の外部dictionary / MeCab pathと`Sys.which("mecab")`

暗黙にシステム既定辞書へ fallback しない。HanDic でない辞書は feature schema を満たしても結果が別物になる。起動前に必要ファイル、`dicrc` の `config-charset = utf8`、任意の version marker を検証する。

### process

- shell command 文字列を連結せず、executable と argument vector を分離する。
- 辞書は `-d <absolute path>`、rc 無効化は `-r <一時的な空rc>` とする。
- stdin は UTF-8 bytes、stdout/stderr は別々に capture する。
- CLI が一度に複数行を sentence 単位で処理するため、初期公開 API は scalar input とし、EOS 境界の再対応問題を避ける。
- CLI exit status、stderr、stdout を必ず検査する。
- raw parser は空行と `EOS` を除外し、最初の tab だけで surface/feature を分離する。
- `convert_text_to_hanja_hangul()` の空白復元は、Jamo 入力上で node surface を左から照合する。未一致時に次の occurrence までの gap を保持する Python の方式を再現しつつ、位置ずれを warning metadata として記録する。

CLI の output format は辞書の default node formatを前提にせず、可能なら `--node-format=%m\t%H\n`, `--unk-format=...`, `--eos-format=EOS\n` を明示する。ただし Windows の引数 parsing を実機検証し、形式文字列が安全に渡せない環境では HanDic `dicrc` の既定形式へ fallback する。

### raw `parse()`

`parse()` は Python の MeCab binding が返す既定 raw output に揃える。内部 token record 用の custom format と同じ subprocess を使えるかは golden test で判断し、raw fidelity が崩れるなら raw 用と structured 用を分ける。

## 10. OS 別対応

OS 差は `platform.R` と process adapter に閉じ込める。

| 項目 | Windows | macOS/Linux |
|---|---|---|
| null device | `nul:` を第一候補として実機検証（R の `Sys.getenv("R_USER")` 等から導出しない） | `/dev/null` |
| path separator | R 内部は正規化した絶対 path。MeCab に渡す際は forward slash を優先 | native absolute path |
| path の空白 | argument vector と process API に任せる。手作業で二重 quote しない | 同左 |
| executable | `.exe` を含め `Sys.which()`/明示設定 | `Sys.which()`/明示設定 |
| encoding | stdin/stdout/stderr を UTF-8 として明示 | 同左 |
| line ending | capture 後に raw 互換規約に従い `\n` へ正規化 | `\n` |

Python 版が `os.devnull`（Windows は通常 `nul`）を `-r` に指定する点は踏襲するが、文字列 `/dev/null` をハードコードしない。R での正確な null-device 表現と MeCab Windows build の受理形式は Windows 11 CI で決定する。

辞書パスを含む option string 全体を一つの shell 引数にしない。Python binding は MeCab 自身が一つの option string を解析するため quote が必要だが、R の CLI 起動では process spawning の層が異なる。二重 quote は避ける。

## 11. エラー処理

base class `handic_error` と、少なくとも次を設ける。

- `handic_configuration_error`：executable/dictionary 未設定
- `handic_dictionary_error`：必須ファイル欠落、charset/schema/version 不整合
- `handic_process_error`：起動失敗、non-zero exit、stderr
- `handic_encoding_error`：不正 UTF-8
- `handic_parse_error`：tab/CSV/field 数不正、EOS 不正
- `handic_argument_error`：長さ、型、mode 不正

message には executable、辞書 path、OS、exit status、短く sanitize した stderr、解決策を含める。入力本文全体は機密性とログ肥大を避けるため含めない。辞書不在時にシステム辞書で解析を続けない。

best-effort Jamo 結合の失敗は Python と同様に元文字列へ fallback できるが、開発時には診断可能にする。feature index 5/7 の `NULL`, `""`, `*` は一つの `.feature_is_missing()` で扱う。

## 12. テスト戦略

`testthat` を用い、単体・契約・統合・differential の4層にする。

### 単体

- 全 11,172 modern Hangul syllable の分解/再結合
- 単独 leading/vowel/trailing Jamo、Compatibility Jamo、古字、emoji、漢字
- quoted comma/quote/backslash を含む feature CSV
- 11 field 未満/超過、`*`/空 field
- path 正規化、空白・非 ASCII・末尾 separator
- whitespace reconstruction（space/tab/newline、繰返し surface）

### API 契約

- README の全例
- `""`, `NA_character_`, punctuation-only, whitespace-only
- known/unknown Hangul、Latin、数字、漢字、混在文
- `mode` validation、入力長/型
- 戻り値の class、列名、UTF-8 encoding、順序

### integration

- HanDic version を固定した fixture
- Windows 11、macOS、Linux の CI matrix
- dictionary/executable path に空白、韓国語、日本語を含むケース
- `nul`/`/dev/null`、CRLF、stderr、non-zero exit
- bundled dictionary と external dictionary の両構成

### Python differential

Python は実行時依存にしない。release/golden fixture の生成時だけ、固定した `handic-py` commit、`mecab-python3`、`jamotools`、HanDic snapshot から JSON fixture を作る。R CI は fixture と比較する。

比較対象は raw parse、token boundary、raw/composed surface、lemma、Sejong POS、Hanja mixed text、空白位置。Python の偶発的バグ（任意 mode の黙認、tagger cache 欠落）は compatibility exception list に明示し、模倣しない。

## 13. RMeCab から得られる知見と将来の Rcpp 移行

RMeCab から再利用できる設計思想：

- `mecab_new2()` に辞書/rc option を渡す
- `mecab_sparse_tonode()` から BOS/EOS を除外して node を順に走査
- `node->surface` は NUL 終端を仮定せず `node->length` で読む
- `node->feature` を token ごとに解析
- R 文字列へ `CE_UTF8` を付与
- R 側から辞書/rc 設定を渡す

HanDic に適さない部分：

- feature の単純 `strtok(",", ...)`（quoted comma を壊す）
- 日本語辞書の「原形は7番目」前提と日本語品詞文字列
- fixed-size buffer と固定 5,000 要素 list
- `CE_NATIVE` の歴史的分岐
- Windows に DLL を同梱し `-L../src -lmecab` とする構成
- user dictionary (`-u`) と system dictionary (`-d`) の混同
- C API エラーを stderr と `-1` だけで返す方式

将来は `mecab-port.R` の契約を保ち、CLI adapter を Rcpp/C++ adapter に交換する。C++ 側は RAII で `mecab_t` を管理し、R interrupt、length-aware string、UTF-8、named feature schema、classed error を扱う。両 backend に同一 contract suite を走らせ、結果が一致してから既定を変更する。Rcpp 移行は性能測定、CRAN の system dependency 方針、Windows toolchain/MeCab binary の配布可能性を確認した後に行う。

## ライセンスと配布

HanDic は BSD 3-Clause。source 配布では copyright notice、条件、disclaimer を保持し、binary dictionary 配布では同内容を documentation/other materials に再掲し、権利者・貢献者名を endorsement に使わない。`handic-py` wrapper code は MIT、同梱 HanDic は別の BSD 3-Clause (`LICENSE.handic`) である。

`rmecabhandic` はHanDic `v20260503` binary snapshotを`inst/dic/handic`へ同梱し、`METADATA`、`SHA256SUMS`、`version`、`LICENSE.handic`で由来とライセンスを分離管理する。MeCab本体は同梱せず外部system requirementとする。

## Open Questions

1. Windows 11 で推奨するMeCab distribution、64-bit ABI、インストール導線を何に固定するか。
2. `handic-py` の README と surface-mode 実装のどちらが upstream の意図か。
3. public API をscalarに固定するか、将来vectorized wrapperを提供するか。
4. raw `parse()` の改行・末尾 EOS を OS 間でbyte-for-byte揃える範囲。
5. HanDic の feature schema/version をmachine-readableにupstreamと共同管理できるか。
6. `jamotools.join_jamos()` の古字、ill-formed sequenceの完全なoracle fixtureをどう生成・保存するか。
7. CLI node outputだけでPython `parseToNode()`と同等の空白位置復元が全入力で可能か。
