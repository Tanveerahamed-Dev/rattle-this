# Inspect a saved IOS XE ESP forwarding-manager table

```sh
./bazel-bin/rattle_this inspect-fp ios-xe-ipv4-esp-fp-detail fixtures/fp/branch-ios-xe.txt
```

Select a saved IPv4 display with the exact `show platform software ip fp active cef detail` echo and one `Forwarding Table` heading. The echo may appear alone or after the device prompt. A final prompt is optional. Use ASCII with LF or CRLF line endings. The last line may end at EOF. The input limits are 1 MiB, 16,384 physical lines, and 4,096 bytes per line.

The report describes observations from the ESP forwarding manager. Cisco documents separate control-plane, ESP, and QFP records. The ESP display alone leaves hardware installation, VRF identity, and packet forwarding unverified. [Cisco IOS XE CEF troubleshooting guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)

The tab-separated records below are shown with spaces for readability.

```text
rattle-fp 1 ios-xe-ipv4-esp-fp-detail
capture BYTECOUNT SHA256
view esp-forwarding-manager
vrf unknown
entry PREFIX_LINE PREFIX OBJECT OBJECT_ID URPF FLAGS_LINE FLAGS HANDLE_LINE AOM_ID HANDLE STATE
withheld LINE REASON
coverage partial
```

Each accepted canonical IPv4 prefix retains the reported object and numeric literals, even if its metadata is missing. The recognized objects are `OBJ_ADJ_NOROUTE`, `OBJ_ADJ_DROP`, `OBJ_ADJ_RECEIVE`, `OBJ_ADJ_GLEAN`, `OBJ_ADJACENCY`, and `OBJ_LOADBALANCE`. A flags line belongs to the immediately preceding prefix. A nonzero handle printed with `(created)` belongs to that prefix only when immediately preceded by its valid flags line. `created` records the printed ESP state. Absent fields are dashes, and a missing or withheld handle leaves the state `unknown`.

A blank line, pager, damaged line, new prefix, or unsupported record ends that association. The report retains duplicate observations and their one-based physical line numbers. A mismatched echo or heading, explicit scope, IPv6 prefix, route-processor dialect, device error, or recognizable damaged framing exits with status 2 and no report.

To detect damaged FP framing, the reader also checks a diagnostic view that omits complete 7-bit Select Graphic Rendition sequences. The supported shape is ESC, `[`, zero or more digits, semicolons or colons, and final `m`. The reader uses that view only to reject a concealed frame. It leaves printable bytes from malformed or unsupported sequences in the diagnostic view and uses the original capture for all observations and identity. The subset follows the control-sequence and SGR forms in sections 5.4, 5.4.2, and 8.3.117. [ECMA-48, fifth edition](https://www.ecma-international.org/wp-content/uploads/ECMA-48_5th_edition_june_1991.pdf)

Coverage is always partial. The capture digest binds the original bytes. The report supplies no absence claim and does not enter normalized forwarding decisions or RIB receipts.
