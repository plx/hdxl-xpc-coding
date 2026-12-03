# Large XPC dictionaries on macOS 27

At 65,536 sequential keys, full decoding of a `[String: Int]` with the default
codec went from 2.58 s to 37.5 ms on a Mac16,5. Encoding the same map still took
1.92 s. Raw libxpc reproduced the construction cost even with all key pointers
and values prepared in advance. [Issue #129](https://github.com/plx/hdxl-xpc-coding/issues/129)

## Where the time goes

Medians below are in milliseconds. The raw columns and the encoder column are
from the baseline. Each lookup sweep reads every integer once. The enumeration
control sums the same values directly in `xpc_dictionary_apply`.

| Entries | Raw insert | Raw bulk create | Raw lookup | Raw enumerate | Codec encode | Full decode before | Full decode after |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8 | 0.00026 | 0.00022 | 0.00015 | 0.00014 | 0.00216 | 0.00557 | 0.00543 |
| 64 | 0.00267 | 0.00244 | 0.00275 | 0.00069 | 0.0214 | 0.0491 | 0.0384 |
| 256 | 0.0371 | 0.0466 | 0.0454 | 0.00514 | 0.506 | 1.16 | 0.254 |
| 1,024 | 0.223 | 0.231 | 0.215 | 0.00914 | 0.682 | 1.13 | 0.775 |
| 4,096 | 3.35 | 3.25 | 3.29 | 0.0318 | 6.91 | 11.7 | 2.37 |
| 16,384 | 118 | 112 | 114 | 0.154 | 107 | 79.5 | 9.36 |
| 65,536 | 3,897 | 2,955 | 3,104 | 0.665 | 1,983 | 2,579 | 37.5 |

Separate two-second CPU samples of the baseline at 16,384 entries placed
762 of 797 encode stacks in the XPC setter closure and 682 of 788 decode
stacks in libxpc lookup. String comparison was the most frequent leaf on
both paths. Construction timings include destruction of the temporary
dictionary. These observations identify where this build spent its time.
The private storage layout and asymptotic complexity are unspecified.

Changing keys also reproduced the effect. At 16,384 entries, raw bulk
creation took 116 ms with reverse insertion order, 105 ms with dispersed
16-byte hexadecimal keys, and 201 ms with a shared 96-byte prefix added to
those keys. Direct enumeration took 0.12–0.17 ms across those fixtures.
Both key strategies benefited from indexing on every 16,384-entry fixture.

## Decoder tradeoff

When a keyed container has at least 1,024 entries, its existing validation
pass retains each child object alongside its decoded key. The first request
for `allKeys` builds a lookup table and releases that temporary array.
The table uses exact UTF-8 bytes so canonically equivalent spellings remain
distinct. Passthrough lookups preserve C-string truncation at an embedded NUL.
Key validation and byte accounting still precede exposure of the container.
Each child read goes through the existing traversal, depth and value checks.

Small containers use ordinary libxpc lookup. A reader of one known field in
a wide container also uses libxpc, though it pays for the temporary array.
At eight entries, default one-field decode went from 1.02 to 1.04 µs. At
16,384 entries it went from 1.48 to 1.51 ms, or 0.57 to 0.64 ms with
passthrough. An exploratory version that built the table during validation
took 2.24 and 1.21 ms respectively for those two sparse reads.

The 1,024-entry cutoff is a workload choice. At that size sequential full
decode improved, but the dispersed-key default decode went from 1.35 to
2.86 ms. Code that asks only for a list of keys on a wide container also pays
the indexing cost. The index belongs to that container and reflects the
child references seen during its key-validation pass.

The heap probe measures additional live malloc bytes in a decode of sequential
keys. It keeps the container alive and uses a coding-key enum that exposes one
key, isolating the index from a large returned `allKeys` array. Each of three
post-warmup observations gave the following byte counts.

| Entries | Container before | Container after | With `allKeys` before | With `allKeys` after |
| ---: | ---: | ---: | ---: | ---: |
| 8 | 256 | 272 | 304 | 320 |
| 1,024 | 20,576 | 30,832 | 20,624 | 86,176 |
| 16,384 | 278,624 | 426,096 | 278,672 | 1,081,504 |
| 65,536 | 1,065,056 | 1,605,744 | 1,065,104 | 4,243,616 |

At the largest size the extra live heap was 528 KiB before enumeration
and 3.03 MiB with the index. Longer keys can require separately allocated
byte storage. The table temporarily coexists with the retained references
during construction, so peak allocation can exceed these live measurements.

## Encoding boundary

For an application with a 10 ms encoding budget, the 4,096-entry sequential
fixture fit on this host and the 16,384-entry fixture exceeded it by an order
of magnitude. Applications with a latency budget should measure their own key
distributions. The decoder's element ceiling of 65,536 is a resource limit.

The encoder keeps the existing XPC dictionary representation. Staging keys
and values in Swift still leaves final bulk construction taking seconds at
65,536 entries. A workload that needs much larger flat maps at low latency
calls for a separate representation proposal. That review would need to cover
duplicate keys, nested and referencing encoders, resource limits, and
same-build structural fixtures.

## Reproduction

The measurements used arm64 macOS 27.2.1 (26B131), Xcode 27.2 (27B52),
Apple Swift 6.4.2 in Swift 6 language mode, release optimization, and
`SWIFT_DETERMINISTIC_HASHING=1`. The baseline library was `8dab29a`, the
candidate was `2fcfdaf`, and both used harness `3eaaffc`. Check out the
harness commit to run the baseline with its original runtime sources.

For each shape and size, the two binaries ran consecutively, alternating which
went first. Each used three warmup batches, a 50 ms target, and nine timed
samples (five at 65,536). The machine was in interactive use. Even unchanged
controls varied appreciably, especially at 256 and 4,096 entries. Small
timing differences and exact speedup ratios should be interpreted accordingly.
Each linked file is an array of the original reports with every batch size
and timing sample. [Baseline measurements](Evidence/DictionaryScaling/baseline.json)
and [candidate measurements](Evidence/DictionaryScaling/candidate.json).

```sh
swift build -c release --product XPCCodingBenchmarks
bin=$(swift build -c release --show-bin-path)
export SWIFT_DETERMINISTIC_HASHING=1
for shape in sequential reversed random prefix; do
  sizes="1024 16384"
  if [ "$shape" = sequential ]; then sizes="8 64 256 1024 4096 16384 65536"; fi
  for n in $sizes; do
    samples=9
    if [ "$n" = 65536 ]; then samples=5; fi
    "$bin/XPCCodingBenchmarks" run --dictionary-size "$n" --dictionary-shape "$shape" \
      --warmup 3 --samples "$samples" --target-sample-ms 50 \
      --output ".build/benchmarks/$shape-$n.json"
  done
done
```

Run the loop with a POSIX shell in each checkout. The `reversed` shape varies
raw construction order while preserving lookup order. Swift map iteration
follows the standard library. The two codec strategies receive the same
null-free wire input prepared outside timing. Full decode includes summing the
decoded integers. The one-key fixture uses synthesized decoding.

To sample an individual operation, use `--filter percent-escape/encode` or
`--filter percent-escape/decode` at 16,384 entries with `--samples 40`. Run
`sample PID 2 2` after warmup starts. For the heap probe, compile the same
source against each release product using the Swift 6.4 build layout.

```sh
swiftc -O -swift-version 6 -I "$bin" "$bin/XPCCoding.o" \
  Benchmarks/Probes/DictionaryHeap.swift -o .build/dictionary-heap
SWIFT_DETERMINISTIC_HASHING=1 .build/dictionary-heap
```
