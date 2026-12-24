# ESP graphic rendition framing investigation

Draft PR #12 remains on Hold after three candidates. The [first behavior Hold](0009-esp-framing-first-review.md) and [second behavior Hold](0010-esp-framing-second-review.md) remain part of the record.

| Candidate | Head commit | GitHub test merge |
| --- | --- | --- |
| First | `4321b470eec53e7f88a3a78e97768efbea5b3071` | `a78dfeea23a64bc248380e476cc33509a6878d4c` |
| Second | `af3cb5351df0046dceb6e7f38da563bb971fc8e0` | `64afec41f16d3ddae5448c35acd26e5d291465e4` |
| Third | `d5a478fb9ec4624ac4773793c2383c6a3b557816` | `a3d85c7804cf596e92a3a631ef3c2658214c44cc` |

The third candidate addressed the earlier scope and prompt findings and passed static behavior review. Its native runtime admitted a capture with a graphic-rendition sequence before a matching terminal prompt and returned a withheld body row. The expected outcome is exit 2 with empty stdout, including when a valid prefix follows the concealed frame. The Windows Rust-compatible proxy reproduced the native report byte for byte.

The separately authorized successor retains the existing diagnostic view for all IOS layouts. FP adds a second rejection-only view for complete 7-bit graphic-rendition sequences. Recognizable framing in either view rejects the capture. The scanner does not interpret parameter values. It retains printable bytes from unsupported sequences and preserves the original input for identity, body evidence, and report line numbers. RIB and CEF retain their existing framing classifiers.

Rejecting every line with an escape byte would remove the partial evidence supplied by damaged body rows and pager controls. A terminal renderer would add unrelated control behavior to capture admission. This bounded scanner covers the known graphic rendition framing defect. Acceptance requires a fresh locked build and an independent runtime verdict under the successor's frozen expectations.
