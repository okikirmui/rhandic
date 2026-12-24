# Developer notes

## Bundled HanDic snapshot

The installed package reads HanDic from `inst/dic/handic` in the source tree,
which becomes `dic/handic` after installation.

Current provenance:

- Dictionary: HanDic `v20261101`
- Upstream: <https://github.com/okikirmui/handic>
- Binary snapshot source: <https://github.com/okikirmui/handic-py>
- Snapshot commit: `66e7bdbc7e1e9ad2f0004f93396eed9dd26c6533`
- License: BSD 3-Clause

The binary dictionary is an upstream snapshot. Do not edit `char.bin`,
`matrix.bin`, `sys.dic`, or `unk.dic` in this repository.

## Updating the snapshot

Dictionary updates are explicit maintainer operations and never run during
installation or normal package use.

1. Build or obtain a released HanDic binary snapshot from the upstream
   projects.
2. Check out the exact source commit and record it.
3. Confirm that the source directory contains only the required runtime files:
   `char.bin`, `dicrc`, `matrix.bin`, `sys.dic`, and `unk.dic`.
4. Run:

```sh
Rscript tools/update-handic-dictionary.R \
  /path/to/dicdir \
  vYYYYMMDD \
  FULL_SNAPSHOT_COMMIT \
  /path/to/LICENSE.handic
```

5. Review `inst/dic/handic/METADATA`, `SHA256SUMS`, `version`, and
   `LICENSE.handic`.
6. Run all tests using the bundled snapshot. If an analysis golden result
   changes, compare the old and new dictionaries before updating any fixture.
7. Build the source package, inspect its archive contents, install it into a
   clean library, and run the post-install smoke test.

The update tool copies only runtime files, writes version/provenance metadata,
and recalculates SHA-256 checksums. It does not download data and is not part
of the installed package runtime.
