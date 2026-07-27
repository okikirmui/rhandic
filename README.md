# rmecabhandic

`rmecabhandic`は、現代韓国語用MeCab辞書HanDicをRから利用するための
パッケージプロジェクトです。Rの正式なパッケージ名は`rmecabhandic`です。

Python版`handic-py`に対応する基本APIに加え、HanDicの漢字featureを使った
漢字・ハングル混用表記を利用できます。

## インストール

```r
remotes::install_github("okikirmui/rmecabhandic")
```

HanDic `v20260503`の解析用binary snapshotはパッケージに同梱されます。
別途必要なのはUTF-8対応のMeCab CLIです。Rtools、C++コンパイラ、Python、
`reticulate`は必要ありません。

## 基本使用例

```r
library(rmecabhandic)

pos_tag("한국어를 공부합니다.")
tokenize_hangul("얼굴이 좋아 보여요.")
convert_text_to_hanja_hangul("공기 진짜 좋다.")
# [1] "空氣 眞짜 좋다."
```

変換は入力文全体を一度に解析し、空白と句読点を保持します。同音異義語の
文脈的な曖昧性は解消しないため、例えば`자신`に対して`自信`と`自身`のうち
意図しない表記が選ばれる可能性があります。

## 複数文書向け高水準API

```r
texts <- c(
  doc1 = "공기 진짜 좋다.",
  doc2 = "얼굴이 좋아 보여요."
)

ko_tokenize(texts)
ko_pos(texts)
ko_count(
  texts,
  by = "token_pos",
  pos_keep = c("NNG", "NNP")
)

mat <- ko_dfm(
  texts,
  pos_keep = c("NNG", "NNP")
)
mat
quanteda::topfeatures(mat)
```

名前付きvectorの名前は文書IDになります。名前がない場合は`text1`,
`text2`, ...を生成し、空・`NA`の名前は補完、重複名は`_1`, `_2`, ...
で一意化します。`NA_character_`と空文字はトークン0件として扱います。
`ko_dfm()`にはSuggestsパッケージの`quanteda`が必要で、返されたDFMには
通常のquanteda処理をそのまま適用できます。

## テキストファイルとディレクトリ

```r
freq <- ko_freq_file(
  "sample.txt",
  by = "token_pos",
  pos_keep = c("NNG", "NNP")
)
freq

mat <- ko_dfm_dir(
  "texts",
  pos_keep = c("NNG", "NNP")
)
mat
```

ファイル全体を1文書としてUTF-8で読み込みます。`ko_dfm_dir()`は既定で
ディレクトリ直下の`.txt`と`.TXT`を対象にし、`recursive = TRUE`では
サブディレクトリを含め、ルートからの相対パスを文書IDにします。

## 環境確認

```r
handic_dicdir()
handic_version()

result <- handic_check()
result$ok
result$mecab
result$dicdir
result$dictionary_version
```

通常、辞書パスの設定は不要です。外部HanDicを使う場合は、関数の`dicdir`
引数、次のoption、または環境変数で上書きできます。

```r
options("rmecabhandic.dicdir" = "/path/to/external/handic")
Sys.setenv(RMECABHANDIC_DICDIR = "/path/to/external/handic")
```

MeCabも関数の`mecab`引数、option、環境変数で明示できます。

```r
options("rmecabhandic.mecab" = "/path/to/mecab")
Sys.setenv(RMECABHANDIC_MECAB = "/path/to/mecab")
```

解決優先順位は、関数引数、R option、環境変数、同梱辞書、既知の外部
インストール先です。

## MeCabの準備

- Windows 11：64-bitかつUTF-8対応のMeCabを導入し、`mecab.exe`のある
  `bin`ディレクトリをPATHへ追加します。空白や非ASCII文字を含む明示パスにも
  対応します。
- macOS：Homebrew等でMeCabを導入します。Apple Siliconの
  `/opt/homebrew/bin`とIntel Macの`/usr/local/bin`を探索します。
- Linux：ディストリビューションのpackage managerでMeCabを導入し、
  `mecab`をPATHへ追加します。

パッケージはMeCab CLIを利用し、OS固有null deviceを必要としない空の一時rcと
UTF-8一時ファイルを使います。解析に失敗した場合は、まず`handic_check()`で
実行ファイル、辞書、version、UTF-8解析を確認してください。

## 辞書とライセンス

同梱辞書はHanDicのreleased snapshotであり、R側で辞書内容を編集しません。
ラッパーコードはMIT、HanDicはBSD 3-Clauseです。詳細は`LICENSE.md`、
`LICENSE.handic`、`inst/dic/handic/METADATA`を参照してください。
