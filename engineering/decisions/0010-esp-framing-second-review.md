# Second review of ESP capture framing

The second behavior verdict for draft PR #12 candidate `af3cb5351df0046dceb6e7f38da563bb971fc8e0` was **Hold**. The test merge `64afec41f16d3ddae5448c35acd26e5d291465e4` and candidate share tree `d1e484b5540dc093e54c7dd18ffa3208b35d4351`. The [first Hold](0009-esp-framing-first-review.md) remains part of the record. [Second candidate CI run](https://github.com/Tanveerahamed-Dev/rattle-this/actions/runs/51519581393)

The Windows Rust-compatible proxy reproduced four incorrect reports after an accepted initial prompt with a CIDR-shaped hostname. A clean matching terminal prompt yielded a withheld row and could be followed by an admitted prefix. An arbitrary second command or a damaged matching terminal also yielded a successful report. The corresponding regression tests failed on the second candidate.

The repair retains the hostname from an accepted clean opening echo and checks that exact token before classifying an ambiguous later arrow as a prefix row. A bare echo provides no hostname. A damaged line can use the retained token to identify framing damage. Only clean framing can establish a hostname or end the table. The regression also checks that a different malformed prefix stays withheld. A fresh native build and independent verification apply to the repair.
