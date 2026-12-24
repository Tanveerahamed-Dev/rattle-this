# Follow a saved IOS XE direct IPv4 prefix to an adjacency

```sh
./bazel-bin/rattle_this correlate-prefix-adjacency \
    fixtures/prefix-adjacency/prefix.source fixtures/prefix-adjacency/prefix.capture \
    fixtures/adjacency/esp.source fixtures/adjacency/esp.capture \
    fixtures/adjacency/qfp.source fixtures/adjacency/qfp.capture
```

Supply one saved global IPv4 `show platform software ip fp active cef prefix CIDR detail` capture, one later standalone indexed ESP adjacency capture, and one later QFP hardware-handle capture. Use the [ESP and QFP sidecar format](ios-xe-adjacency.md) for all three. The prefix sidecar uses `plane prefix`. Each sidecar SHA-256 binds its original capture. The prompt labels, observation set, and context claims must match, and all three acquisition IDs must differ. Each UTC interval must end strictly before the next starts.

The prefix capture requires a canonical IPv4 query and exactly one matching `OBJ_ADJACENCY` row. Its object, optional connected interface, flags, and created handle must occupy adjacent physical rows. The flags can be `unknown` or `Directly L2 attached`. A `/0` key also permits `Default` and `Default, Directly L2 attached`.

The object ID is a positive u32 in canonical decimal or with `0x` and up to eight hex digits. The optional connected interface is a positive canonical decimal u32. The uRPF and AOM fields are canonical decimal u32 values. The prefix handle must be nonzero, written with `0x` and up to 16 hex digits, and marked `(created)`. Optional QPPB precedence follows the handle and accepts decimal 0–7.

The direct object's numeric ID must equal the ESP adjacency index. An optional connected interface must equal the ESP interface index. The QFP command must use the ESP adjacency's hardware handle. The report retains the prefix handle and AOM as separate fields.

The LF TSV report retains the prefix source identity, echoed query and body line numbers, raw object ID, uRPF value, prefix flags, created prefix handle, and optional fields. It then includes both original adjacency observations and their separate interface, next-hop, MTU, and encapsulation comparisons. Invalid or incompatible inputs return exit status 2 with empty stdout. Valid comparisons retain disagreements, set forwarding to `unknown`, and keep coverage `partial`.

Cisco's Catalyst 9000 example connects a numeric prefix object to an indexed adjacency in a VRF and shows nil hardware handles. The IOS command reference illustrates other disposition forms, and Cisco's ESP/QFP guide documents the adjacency hardware-handle lookup separately. The reader covers a bounded synthetic global IPv4 profile. Exact device, platform, and release qualification requires independent capture evidence. [Catalyst 9000 MPLS example](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-9500-series-switches/217704-configure-and-verify-mpls-on-catalyst-90.html) · [Cisco IOS IP Switching command reference](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/ipswitch/command/isw-cr-book/isw-s2.html) · [Cisco IOS XE CEF guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)
