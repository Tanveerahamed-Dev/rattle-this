# Inspect a saved IOS XE CEF table

```sh
./bazel-bin/rattle_this inspect-cef ios-xe-ipv4-default-cef fixtures/cef/branch-ios-xe.txt
```

Select one saved, unfiltered IPv4 `show ip cef` display from the default table. The reader expects one `Prefix Next Hop Interface` header, with spaces or tabs separating the words. A bare or prompt-prefixed `show ip cef` echo and a final prompt are optional. Use ASCII with LF or CRLF line endings. The final line may end at EOF. The reader limits each file to 1 MiB, 16,384 physical lines, and 4,096 bytes per line. Recognized filtered commands, explicit routing scopes, invalid or repeated headers, device errors, and damaged capture framing exit with status 2 and no report.

The output describes the reported control-plane CEF table. IOS XE can maintain separate control-plane and forwarding-plane records, so confirming a hardware forwarding decision requires additional evidence. [Cisco IOS XE CEF troubleshooting guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)

Output uses tabs and LF. The records below are shown with spaces for readability.

```text
rattle-cef 1 ios-xe-ipv4-default-cef
capture BYTECOUNT SHA256
view control-plane
entry LINE PREFIX KIND NEXT_HOP INTERFACE
withheld LINE REASON
coverage partial
```

An entry has a canonical IPv4 CIDR. A `next-hop` entry records an IPv4 next hop and interface. An `attached` entry requires an interface. A `receive` entry may include one. The `drop` and `no-route` entries have no next hop or interface fields. A dash represents an unavailable value. Unsupported rows, incomplete continuations, damaged body records, and pager markers are listed as withheld. Line numbers are physical and one-based, and repeated observations retain their separate positions.

The byte count and digest identify the original capture. Coverage is always partial, including a display with no accepted rows. CEF observations do not enter the snapshot evaluator or the RIB receipt commands.
