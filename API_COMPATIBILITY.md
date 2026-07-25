# handic-py / rmecabhandic API 互換性

## 基準

この表は [handic-py `a4d6ad6`](https://github.com/okikirmui/handic-py/tree/a4d6ad6bd30ff1d1b972ed5d457f07ee9287f4d4) の実装を参照する。「完全互換」は値と意味を揃えられるもの、「意味的互換」は言語固有の container 型等だけが異なるもの、「Rの型システム上変更が必要」は `NA` や data frame 化など意図的な差を含むものとする。

| Python API | R API | 入力 | 出力 | 互換性 | 備考 |
|---|---|---|---|---|---|
| `parse(text, *, tagger=None, extra_args="", jamo=True)` | `parse(text, dicdir=NULL, mecab=NULL)` | UTF-8 scalar text | raw MeCab UTF-8 scalar、`EOS` を含む | 意味的互換 | R はCLI設定を受け取り、既定で Jamo 化 |
| `tokenize(text, *, ..., jamo=True)` | `tokenize(text, dicdir=NULL, mecab=NULL)` | UTF-8 scalar text | raw Jamo surface の sequence | 意味的互換 | Python list → R character vector |
| `tokenize_hangul(text, *, ..., mode="base")` | `tokenize_hangul(text, mode="base", dicdir=NULL, mecab=NULL)` | UTF-8 scalar、mode | base または完成形 surface の sequence | 意味的互換 | Python list → R character vector。現行Python同様、`"base"`以外はsurface |
| `pos(text, *, ..., jamo=True)` | `pos(text, dicdir=NULL, mecab=NULL)` | UTF-8 scalar text | raw surface と coarse POS | Rの型システム上変更が必要 | Python list of tuple → `data.frame(token, pos)` |
| `pos_tag(text, *, ..., jamo=True, unknown_fallback=...)` | `pos_tag(text, dicdir=NULL, mecab=NULL)` | UTF-8 scalar text | lemma/fallback token と Sejong POS | Rの型システム上変更が必要 | Python list of tuple → `data.frame(token, pos)`。fallback policy はPython既定値に固定 |
| `convert_text_to_hanja_hangul(text, *, ..., jamo_input=True)` | `convert_text_to_hanja_hangul(text, dicdir=NULL, mecab=NULL)` | UTF-8 scalar text | Hanja/Hangul 混在 scalar | 意味的互換 | named schemaの`hanja`（Python index 7 / R index 8）、空白・句読点保持、最後にJamo結合 |

## 関数別の参照挙動

### `parse()`

- 入力：Python `str`。既定で `jamotools.split_syllables(..., jamo_type="JAMO")` を通す。
- 出力：MeCab binding の raw `str`。各行は `surface_jamo<TAB>11 fields`、最後は `EOS`。
- feature：加工せず全 field を返す。
- 未知語：HanDic `unk.dic` の feature が raw 出力される。
- 空文字：MeCab が通常返す `"EOS\n"`。fixture で固定する。
- Python `None`：型検査がなく `jamotools` 内で例外になる見込み。R の `NA` とは同一視しない。
- 句読点：Symbol node として残る。
- 空白：MeCab raw node には通常現れず、raw output では失われる。
- 漢字：Jamo 変換では保持され、HanDic の HANJA unknown/known 処理に渡る。
- Windows：`os.devnull`、quoted dictionary path、forward slash 化を用いて Tagger を初期化。

例：

```text
입력: "어디서 노나요?"
출력(概略):
어디  Noun,代名詞,*,*,*,어디01,어디,*,*,A,NP
...
?       Symbol,疑問符,*,*,*,?,?,*,*,*,SF
EOS
```

R は raw 互換を優先しつつ line ending を `\n` に正規化する。

### `tokenize()`

- 内部：`pos()` から surface だけを抽出。
- 出力：Jamo の raw node surface。
- feature：index 0 を `pos()` が読むが、最終出力には含めない。
- 未知語：raw unknown surface をそのまま返す。
- 空文字：空 sequence。
- NA 相当：Python `None` は例外。R も `NA_character_` を入力エラーにする。
- 句読点：token として残る。
- 空白：token にならない。
- 漢字：node surface のまま。

```python
tokenize("집에나 갈까?")
# ['집', '에', '나', '가', 'ᆯ까', '?']
```

R：

```r
c("집", "에", "나", "가", "ᆯ까", "?")
```

### `tokenize_hangul()`

- `mode="base"`：`pos_tag()` の token。feature index 5 があれば lemma、なければ unknown raw surface を best-effort Hangul 化。
- `mode="surface"`：`tokenize()` の raw surface を best-effort Hangul 化。
- 調査コミットは `"base"` 以外をすべて surface とする。R もこの挙動を互換性のため踏襲する。ただし、非文字・長さ不正・`NA`のmodeは入力エラーにする。
- README は surface が feature の「7th field」を使うと説明するが、実コードは feature index 6 を読まず raw surface を結合する。
- 空文字：空 sequence。
- 句読点・漢字：結合処理で原則そのまま。
- 空白：失われる。

```python
tokenize_hangul("얼굴이 좋아 보여요.", mode="surface")
# ['얼굴', '이', '좋아', '보여', '요', '.']

tokenize_hangul("얼굴이 좋아 보여요.")
# ['얼굴01', '이25', '좋다01', '보이다02', '요81', '.']
```

### `pos()`

- 出力：`(surface_jamo, feature[0])` の list。
- feature parser は coarse POS 取得時、最初の comma より前だけを読む。
- unknown も `unk.def` の POS1 と raw surface を返す。
- 空文字：空 list。
- 句読点：例 `(".", "Symbol")`。
- 空白：失われる。

```python
pos("집에서 놀았습니다.")
# [('집','Noun'), ('에서','Ending'), ..., ('.','Symbol')]
```

R：

```text
token         pos
집           Noun
에서         Ending
...           ...
.             Symbol
```

Rの戻り値はbase Rの`data.frame(token, pos)`とした。理由は、1 tokenを1行として
filter、join、集計しやすく、`pos()`と`pos_tag()`で同じ列契約を共有でき、行列の
全要素同一型という制約やnamed listのtoken/POS対応の曖昧さを避けられるためである。
両列はfactor化せずcharacterとし、空入力では同じ列を持つ0行data frameを返す。

### `pos_tag()`

- 出力：`(token, tag)`。token は feature index 5、tag は index 10。
- feature は Python `csv.reader(delimiter=",", quotechar='"', escapechar="\\")` で解析する。
- base が `None`, `""`, `*` なら既定 `unknown_fallback="hangul_surface"` により raw surface を完成形へ結合。
- 内部には `"surface"` と `"keep_base_*"` もあるが、初期 R 公開 API では既定挙動だけを公開する。
- index 10 が欠けると `*`。
- 空文字：空 list。
- 句読点：base と Sejong symbol tag（例 `.`, `SF`）。
- 空白：失われる。

```python
pos_tag("집에서 놀았습니다.")
# [('집01','NNG'), ('에서02','JKB'), ('놀다01','VV'),
#  ('ㅆ','EP'), ('습니다','EF'), ('.','SF')]
```

R は `token`, `pos` の data frame を返す。

### `convert_text_to_hanja_hangul()`

- 入力全文を一度だけ Jamo 化する。Pythonは`parseToNode()`、Rは同じ全文に対する
  CLI raw出力を`.parse_mecab_nodes()`で正規化して走査する。
- feature index 7 が非欠損なら Hanja/Jamo mixed field、欠損なら raw surface を採用。
- indexはコードへ直接散在させず、`.handic_feature_schema[["hanja"]] == 8L`を
  `.feature_value(node$fields, "hanja")`経由で使用する。
- `NA`, `NULL`, `""`, `"*"`およびfield自体の欠落を`.feature_is_missing()`で
  欠損と判定する。
- node に含まれない空白を Jamo 入力との左からの位置照合で復元する。半角space、
  連続space、tab、改行、文頭・文末空白を保持する。
- surface が期待位置にない場合は次 occurrence を探し、その間の文字も保持。
- surfaceが見つからない場合はPython実装と同様、選択tokenを追加するがsource cursorを
  進めない。後続nodeで再同期を試し、最後に未消費source tailを追加するため文字を
  欠落させない。
- 最後に結果全体へ、Pythonの`jamotools.join_jamos()`に対応する
  `.jamo_to_hangul()`を適用する。失敗時は`.jamo_to_hangul_best_effort()`が
  結合前文字列を返す。
- 空文字：`""`。Rの`NA_character_`は`NA_character_`のまま返す。
- 句読点・空白：保持。
- 漢字入力：変換対象外の文字として原則保持されるが、実機 fixture が必要。
- 同音異義語は解析結果に依存し誤変換の可能性がある。

```python
convert_text_to_hanja_hangul(
  "우리가 평생 내는 의료비는 어디로 가장 많이 흘러갈까?"
)
# "우리가 平生 내는 醫療費는 어디로 가장 많이 흘러갈까?"
```

CLI 版は node pointer の代わりに raw surface と feature を出し、同じ位置照合 algorithm を適用する。

R実装例：

```r
convert_text_to_hanja_hangul("공기 진짜 좋다.")
# "空氣 眞짜 좋다."
```

出力はlistやtoken列ではなく、Python版と同じ意味の長さ1 character scalarである。
同音異義語（例：`자신`の`自信`/`自身`）の文脈的曖昧性は解消しない。

## 横断的な型・edge case 方針

| ケース | Python 現行挙動 | rmecabhandic 初期方針 | 判定 |
|---|---|---|---|
| scalar UTF-8 | `str` | length-1 character | 意味的互換 |
| character vector | 非対応 | core は非対応 | 意味的互換 |
| `None` / `NA` | `None` は実質例外 | `NA_character_` は入力エラー | 意味的互換 |
| `""` | raw は EOS、他は空 | 同じ | 完全互換（目標） |
| whitespace-only | raw/convert と token API で差 | Python fixture に合わせる | 完全互換（目標） |
| punctuation | token として保持 | 同じ | 完全互換（目標） |
| token 間空白 | token API では失う、convert では保持 | 同じ | 完全互換（目標） |
| unknown Hangul | lemma 欠損時 surface を完成形化 | 同じ | 完全互換（目標） |
| quoted feature | CSV parser | CSV parser | 完全互換（目標） |
| invalid mode | base 以外は surface | base 以外はsurface。ただし非文字・`NA`はエラー | 意味的互換 |
| invalid UTF-8 | 明示検査なし | classed error | Rの型システム上変更が必要 |

## Windows 互換性

`handic-py` が解決している事項は R でも要件とする。

- `/dev/null` を固定値で使わず、OS の null device を使う。
- dictionary path の空白を安全に扱う。
- Windows の backslash escape を避ける。
- `-d` path を正しく一引数として渡す。
- stdin/stdout/dictionary は UTF-8。

ただし Python binding は option string を MeCab に渡すのに対し、R CLI は process argument vector を渡す。R では「quote 文字を値に埋める」のではなく、process API に引数境界を担当させる。CLI adapter の Windows 実機 test を互換性成立の条件とする。

## Golden test

README掲載の次の入力と期待値を`tests/testthat/test-basic-api-golden.R`へ固定した。

- `공기 진짜 좋다.`
- `얼굴이 좋아 보여요.`
- `집에나 갈까?`
- `받으셨지요.`
- `집에서 놀았습니다.`

golden testはHanDic `v20260503` snapshotを用いた開発環境で一致している。比較対象は
raw Jamo surface、完成形surface、lemma、coarse POS、Sejong POSである。未知語
`뷁`についても、feature index 5の`*`から完成形surfaceへfallbackすることを固定した。
異なる辞書versionを用いる場合、結果差をR APIの仕様変更として扱わず、まず辞書、
MeCab、Unicode codec、実装の順に原因を切り分ける。

漢字変換は`tests/fixtures/hanja_conversion_reference.csv`にPython版出力、
`handic-py` version/commit、HanDic version、作成日を保存している。通常のR testは
Pythonを必要とせず、このfixtureを参照辞書で検証する。

## Open Questions

1. `unknown_fallback`のPython内部オプションを将来Rの公開APIに含めるか。現在はPython既定の`"hangul_surface"`に固定している。
2. `jamo` / `jamo_input`を互換目的のadvanced argumentとして公開するか。
3. READMEはsurface modeが「7th feature」を使うと説明する一方、コードはraw node surfaceを使う。現在はコードを参照仕様としているが、upstreamの意図確認は未完了。
