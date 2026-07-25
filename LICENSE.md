# Licensing

The `rmecabhandic` R wrapper code is distributed under the MIT license stated
in `LICENSE`.

The bundled HanDic dictionary snapshot is a separate linguistic work,
copyright Yoshinori Sugai, and is redistributed under the BSD 3-Clause
license. Its complete license is included as `LICENSE.handic` and is also
installed beside the dictionary at `dic/handic/LICENSE.handic`.

The bundled binary files were copied without editing from `handic-py` commit
`a4d6ad6bd30ff1d1b972ed5d457f07ee9287f4d4`, which packages HanDic
`v20260503`. The upstream dictionary project is:

<https://github.com/okikirmui/handic>

The implementation in this repository does not copy or link RMeCab source
code. The Python wrapper was used as a behavioral reference; Python and
`reticulate` are not runtime dependencies.
