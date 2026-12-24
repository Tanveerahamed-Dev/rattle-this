# Inspect a saved IOS XE routing table

```sh
./bazel-bin/rattle_this inspect-rib ios-xe-ipv4-default fixtures/rib/branch-ios-xe.txt
```

Select one locally saved, unfiltered IPv4 `show ip route` capture for the default routing table. The input is bounded to 1 MiB, 16,384 physical lines and 4,096 bytes per line. Use ASCII with LF or CRLF line endings. The reader expects a `Codes:` legend and one gateway banner. A literal command echo and a final prompt are optional. A malformed terminal prompt, recognized filtered command, explicit routing scope, additional table or device command error rejects the capture with exit status 2 and no report. The Cisco command reference provides the format reference. [Cisco IOS XE routing commands](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/iproute_pi/command/iri-cr-book/iri-cr-s1.html)

Only physical lines containing printable ASCII or horizontal tabs can supply capture framing. A line containing other control bytes is rejected if removing those bytes and trimming horizontal padding reveals a recognizable prompt, command echo, scope marker, legend, gateway banner, or device error. This recognition applies the ordinary framing grammar. Damaged body rows remain withheld, and pager markers interrupt route continuation. After a final prompt, only clean blank lines may follow.

The inspector recognizes canonical IPv4 CIDRs with connected or local paths (`C` and `L`), static paths (`S` and `S*`), and numeric next hops for `O`, `O IA`, `O E1`, `O E2` and `B`. The report renders the two-token OSPF codes as `O-IA`, `O-E1` and `O-E2`. A numeric next hop can include an interface and an age such as `0:01:30` or `1d01h`. An indented path continuation can attach to the immediately preceding supported route prefix or path. A blank line, pager or unrecognized record ends that association. Legacy address displays without CIDR lengths and other forms stay visible through withheld line references. An interface is recorded as printed, including `Null0`.

An indented static path can report a numeric next hop or a directly connected interface. Each observed path has its own line reference and retains the original static route code and prefix. [Cisco static route display example](https://community.cisco.com/t5/routing-and-sd-wan/need-explaination-about-static-routes/td-p/1825244)

The tab-separated report preserves source order. The fields below are shown space-separated for readability.

```text
rattle-rib 1 ios-xe-ipv4-default
capture BYTECOUNT SHA256
route LINE PREFIX_LINE CODE PREFIX DISTANCE METRIC NEXT_HOP INTERFACE
withheld LINE REASON
coverage partial
```

Line numbers are one-based. `LINE` identifies the physical path or withheld line, and `PREFIX_LINE` identifies the line that supplied the path's prefix and code. A dash represents an unavailable field. The byte count and digest identify the exact capture, including its line endings. Keep the input with the report to inspect withheld evidence. The digest establishes byte identity.

Coverage is always partial, even if every visible row parsed or the displayed table has no route rows. The report describes RIB observations. Device compatibility and capture completeness require independent evidence. Forwarding evaluation continues to use its normalized snapshot inputs.

## Seal and reopen an inspection

Use `seal-rib` to bind operator-supplied source claims, the saved capture and its inspection report. This example uses the repository's synthetic files.

```sh
./bazel-bin/rattle_this seal-rib ios-xe-ipv4-default \
    fixtures/rib/branch-ios-xe.source fixtures/rib/branch-ios-xe.txt > receipt.tsv
sha256sum receipt.tsv
```

Source metadata contains these seven ASCII records in order with single spaces. LF and CRLF are accepted. The last record may end at EOF. Identifiers are 1–64 characters drawn from letters, digits, `_`, `.`, and `-`. Reserve the single dash for unavailable release and observation time claims. A supplied time uses Gregorian UTC in the exact form `YYYY-MM-DDThh:mm:ssZ`, with year 0001–9999 and seconds 00–59.

```text
rattle-rib-source 1
acquisition ID
issuer ID
device ID
realm ID
release ID_OR_DASH
observed-at UTC_OR_DASH
```

The canonical receipt uses tabs and LF, with a final newline. Its first rows identify the receipt and reader versions and the `operator-supplied` tier. The six claims follow in metadata order. The scope is IPv4, default table, RIB. The `metadata`, `capture`, and `report` rows give the exact byte count and SHA-256 of each input or report. Coverage is `partial`. These fields record the operator's claims. Device identity, acquisition time, and issuer authority require separate evidence.

Retain the receipt hash with your trusted records. When reopening, pass that separately retained 64-character lowercase SHA-256 as `TRUSTED_SHA256`.

```sh
./bazel-bin/rattle_this reopen-rib "$TRUSTED_SHA256" receipt.tsv \
    fixtures/rib/branch-ios-xe.source fixtures/rib/branch-ios-xe.txt > report.tsv
```

Reopening verifies the receipt bytes against that digest, reruns the inspection with the supplied inputs, and requires an exact canonical receipt match. A successful reopen emits the original `inspect-rib` report bytes. A binding mismatch, invalid source record, or inspection error exits with status 2 and emits no report. Preserve the original files, including their line endings.
