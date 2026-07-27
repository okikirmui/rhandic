# R high-level API compatibility

Phase 5Aで追加するR専用高水準APIと旧handicRの対応を示す。旧版の実装、
ヘルプ、READMEを参照した。rmecabhandicはPython、reticulate、tibble、
dplyrを実行時依存にせず、同梱HanDicとMeCab CLIによる低水準基盤を使う。

| 関数 | 旧handicR | rmecabhandic | 互換性 | 変更理由 |
| -- | -------- | ------------ | --- | ---- |
| `ko_tokenize()` | `text, mode = c("base", "surface")`。Python `handic`の結果を入力要素ごとのlistで返す。NA・空文字は空vector。 | 同じ引数とlist形状。常に文書IDをnamesに付ける。base欠損はsurfaceへフォールバック。 | 意味的互換 | Python依存を廃止し、Rネイティブ基盤で一文書一解析にした。文書IDを安定して保持する。 |
| `ko_pos()` | `text, mode = c("base", "surface")`。整数doc_idを持つtibble。surfaceは別解析との長さ照合が必要。 | 同じ引数。入力名または生成・一意化したcharacter `doc_id`を持つbase data.frame。base/surfaceと世宗タグを同じノード列から作る。 | Rの型システム上変更が必要 | 追加依存を避け、文書名を保持する。別解析によるalignment失敗をなくす。 |
| `ko_count()` | `x, by, sort`。文字列または`ko_pos()` tibbleを受け、dplyrで集計。 | `text, mode, by, pos_keep`。全文書を一度解析し、base data.frameを頻度降順・同頻度radix昇順で返す。 | 意図的なAPI変更 | Phase 5A仕様に合わせて入力を統一し、品詞filterと決定的なsortを提供する。 |
| `ko_dfm()` | `text, pos_keep = NULL, mode = c("base", "surface")`。Python経由の解析結果をtibble/dplyrで文書別にまとめ、`quanteda::tokens()`へ渡す。 | `text, mode = c("base", "surface"), pos_keep = NULL`。Rネイティブ解析結果をnamed token listにし、`quanteda::as.tokens()`からdfmを作る。 | 名前付き引数では意味的互換 | Phase 5Bの引数順へ統一し、再tokenize、Python依存、空文書脱落を避ける。旧版の位置引数は互換でない。 |
| `ko_dfm_dir()` | `dir, pattern, recursive, encoding, ...`。basenameを文書IDにして`ko_dfm()`へ渡す。 | `path, mode, pos_keep, pattern, recursive, encoding`。非再帰時はbasename、再帰時は相対パスをIDにする。 | 意味的互換、一部意図的変更 | 明示的な引数検証、重複しない再帰ID、大文字`.TXT`対応を追加。`dir`は`path`へ移行。 |
| `ko_freq_file()` | `file, by, pos_keep, mode, encoding`。`ko_pos()`後にdplyrでfilterし再集計。 | `file, mode, by, pos_keep, encoding`。ファイル全体を読み、直接`ko_count()`へ渡す。 | 名前付き引数では意味的互換 | Phase 5Cの引数順へ統一し、集計と検証の重複を廃止。 |

## 共通仕様

- `text`はcharacter vectorのみ。factor、list、numericはerror。
- 長さ0は型の定まった空結果を返す。
- `NA_character_`と`""`は文書として保持するが解析結果は0件。
- 有効な入力namesを文書IDに使う。空またはNAの名前は入力位置に対応する
  `textN`で補い、重複は`make.unique(..., sep = "_")`で一意化する。
- `mode = "base"`はHanDic原形、`mode = "surface"`は完成形Hangul表層形。
- POSはHanDic featureのPython index 10（R添字11）にある世宗計画タグ。
- Pythonおよびreticulateは使用しない。

## `ko_dfm()`の互換性詳細

| 項目 | 旧handicR | rmecabhandic | 互換性・変更理由 |
| -- | -------- | ------------ | -------- |
| シグネチャ | `text, pos_keep, mode` | `text, mode, pos_keep` | 名前付き呼び出しは互換。Phase 5Bの統一APIにより位置引数順は変更。 |
| mode | baseまたはsurface | baseまたはsurface | 意味的互換。rmecabhandicでは一回のノード解析から選択。 |
| pos_keep | 文字vectorへ暗黙変換 | NULLまたはNAを含まないcharacter vector | 不正入力を明確にerrorとする。 |
| 文書ID | 入力namesを条件付きで後付け | Phase 5Aと同じ生成・補完・一意化規則 | rmecabhandicの方が全入力で決定的。 |
| 空文書 | 集約時に脱落する可能性 | NA、空文字、filter後0件もDFM行として保持 | 意図的な堅牢化。 |
| quanteda依存 | quantedaを使用 | Suggestsのquanteda 2.0.0以上 | `ko_dfm()`呼び出し時だけ必要。 |
| Python/reticulate | 必須 | 不要 | RネイティブなHanDic/MeCab CLI基盤へ移行。 |
| 返り値 | quanteda dfm | quanteda dfm | 互換。値は文書内token頻度。 |

## ファイル入力APIの互換性詳細

| 項目 | 旧handicR | rmecabhandic | 互換性・変更理由 |
| -- | -------- | ------------ | -------- |
| シグネチャ | `ko_dfm_dir(dir, pattern, recursive, encoding, ...)`; `ko_freq_file(file, by, pos_keep, mode, encoding)` | `ko_dfm_dir(path, mode, pos_keep, pattern, recursive, encoding)`; `ko_freq_file(file, mode, by, pos_keep, encoding)` | 名前付き引数を推奨。旧版の位置引数順と`dir=`は移行が必要。 |
| 文字コード | UTF-8既定で`readLines()` | UTF-8既定、明示encoding検証、先頭BOM除去 | 堅牢化。自動判定は行わない。 |
| 文書ID | 常にbasename | 非再帰はbasename、再帰は`/`区切り相対パス | サブディレクトリ間の同名衝突を防ぐ。 |
| ファイル順 | `list.files()`依存 | UTF-8相対IDのradix昇順 | OS・locale差を抑える。 |
| recursive | 対応 | 対応、既定FALSE | 互換。 |
| 空ファイル | 空文字として処理 | 頻度は0行、DFMでは0-token行を保持 | 挙動を明文化。 |
| エラー処理 | 存在確認中心 | scalar、種別、読取権限、regex、encoding、0件を明示検証 | 意図的な堅牢化。読込失敗fileを表示。 |
| Python/reticulate | 間接的に必須 | 不要 | RネイティブMeCab/HanDic基盤を利用。 |
| 返り値 | tibble頻度表／quanteda dfm | base data.frame頻度表／quanteda dfm | Phase 5A・5Bの返り値に統一。 |
