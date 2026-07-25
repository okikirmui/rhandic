# Python参照結果との比較

通常のテストはPythonに依存しない。`handic-py`とのraw結果を更新・確認するときだけ、
固定したPython環境を用意し、同じHanDic snapshotと入力corpusを使って比較する。

漢字変換の固定結果は`hanja_conversion_reference.csv`に保存している。これを更新する
場合は、Python出力だけでなく`handic_py_version`、`handic_commit`、
`handic_dictionary_version`、`fixture_created`も同時に更新する。

推奨手順：

1. Python環境へ、比較対象commitの`handic`、`mecab-python3`、`jamotools`を導入する。
2. `handic.VERSION`と、R側で指定するHanDicの`version`ファイルが一致することを確認する。
3. 各入力についてPythonの`handic.parse(text)`をUTF-8のfixtureへ保存する。
4. Rの`rmecabhandic::parse(text, dicdir=...)`を保存する。
5. CRLFをLFへ正規化した後、少なくとも次を比較する。
   - node数と順序
   - raw Jamo surface
   - 11個のfeature field
   - 最終`EOS`

辞書version、MeCab version、Python package commit、入力文字列をfixture metadataに
必ず記録する。空白はraw MeCab nodeに通常含まれないため、入力文字列自体もmetadataに
保持する。

最小の手動比較例：

```python
from pathlib import Path
import handic

text = "어디서 노나요?"
Path("python.txt").write_text(handic.parse(text), encoding="utf-8")
```

```r
text <- "어디서 노나요?"
writeChar(
  rmecabhandic::parse(text, dicdir = Sys.getenv("RMECABHANDIC_TEST_DICDIR")),
  "r.txt",
  eos = NULL,
  useBytes = TRUE
)
```

その後、両ファイルの改行をLFへ正規化してdiffする。CIへ組み込む場合もPythonは
Suggests相当の開発時oracleに限定し、Rパッケージの実行時依存にはしない。
