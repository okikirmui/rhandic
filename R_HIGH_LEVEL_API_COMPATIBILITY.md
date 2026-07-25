# R high-level API compatibility

Phase 5Aで追加するR専用高水準APIと旧handicRの対応を示す。旧版の実装、
ヘルプ、READMEを参照した。rmecabhandicはPython、reticulate、tibble、
dplyrを実行時依存にせず、同梱HanDicとMeCab CLIによる低水準基盤を使う。

| 関数 | 旧handicR | rmecabhandic | 互換性 | 変更理由 |
| -- | -------- | ------------ | --- | ---- |
| `ko_tokenize()` | `text, mode = c("base", "surface")`。Python `handic`の結果を入力要素ごとのlistで返す。NA・空文字は空vector。 | 同じ引数とlist形状。常に文書IDをnamesに付ける。base欠損はsurfaceへフォールバック。 | 意味的互換 | Python依存を廃止し、Rネイティブ基盤で一文書一解析にした。文書IDを安定して保持する。 |
| `ko_pos()` | `text, mode = c("base", "surface")`。整数doc_idを持つtibble。surfaceは別解析との長さ照合が必要。 | 同じ引数。入力名または生成・一意化したcharacter `doc_id`を持つbase data.frame。base/surfaceと世宗タグを同じノード列から作る。 | Rの型システム上変更が必要 | 追加依存を避け、文書名を保持する。別解析によるalignment失敗をなくす。 |
| `ko_count()` | `x, by, sort`。文字列または`ko_pos()` tibbleを受け、dplyrで集計。 | `text, mode, by, pos_keep`。全文書を一度解析し、base data.frameを頻度降順・同頻度radix昇順で返す。 | 意図的なAPI変更 | Phase 5A仕様に合わせて入力を統一し、品詞filterと決定的なsortを提供する。 |

## 共通仕様

- `text`はcharacter vectorのみ。factor、list、numericはerror。
- 長さ0は型の定まった空結果を返す。
- `NA_character_`と`""`は文書として保持するが解析結果は0件。
- 有効な入力namesを文書IDに使う。空またはNAの名前は入力位置に対応する
  `textN`で補い、重複は`make.unique(..., sep = "_")`で一意化する。
- `mode = "base"`はHanDic原形、`mode = "surface"`は完成形Hangul表層形。
- POSはHanDic featureのPython index 10（R添字11）にある世宗計画タグ。
- Pythonおよびreticulateは使用しない。
