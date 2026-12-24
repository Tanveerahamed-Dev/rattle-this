# Inspect a saved IOS XE QFP exact prefix display

```sh
./bazel-bin/rattle_this inspect-qfp ios-xe-ipv4-qfp-prefix-exact fixtures/qfp/branch-ios-xe.txt
```

The first nonblank line must contain the device prompt and the full `show platform hardware qfp active feature cef-mpls prefix ip PREFIX exact` command. The reader supports one canonical IPv4 `/24` or `/32` query with global command scope. It requires a Gtrie leaf, four eight-digit hexadecimal hardware content words, the matching prefix length, and the matching three or four hexadecimal prefix octets. Blank lines and the optional matching final prompt are supported.

The reader allows recognized leaf metadata before the prefix length. A uRPF path list and an OCE section may follow the prefix, once each and in that order when both appear. Their supported labels are checked with nonempty values and preserved only in the original capture. The report keeps the hardware words as printed. Cisco documents the display fields and separates QFP observations from route-processor and ESP records. [Cisco IOS command reference](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/iproute_pi/command/iri-cr-book/iri-cr-s1.html) · [Cisco IOS XE CEF troubleshooting guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)

The tab-separated records below are shown with spaces for readability.

```text
rattle-qfp 1 ios-xe-ipv4-qfp-prefix-exact
capture BYTECOUNT SHA256
view qfp-active
query-scope ipv4 global
prompt HOST
query LINE CIDR
leaf NODE_LINE HW_LINE LENGTH_LINE PREFIX_LINE CIDR HW0 HW1 HW2 HW3
device unknown
instance unknown
acquired unknown
adjacency unknown
coverage partial
```

Line numbers are one-based, and the digest covers the exact capture bytes. Use ASCII with LF or CRLF line endings or a final line ending at EOF. The limits are 1 MiB, 16,384 physical lines, and 4,096 bytes per line. A mismatched query, unrecognized record, paging marker, or forbidden control byte rejects the entire capture with status 2 and empty stdout.

This profile has synthetic coverage for exact queries. Compatibility with exact device captures awaits independent qualification. The displayed hostname supplies a prompt token. Device identity, hardware instance, acquisition time, and adjacency require separate evidence. Each report remains partial and does not enter normalized forwarding evaluation.
