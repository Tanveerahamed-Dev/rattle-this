# Correlate saved IOS XE ESP and QFP adjacency observations

```sh
./bazel-bin/rattle_this correlate-adjacency \
    fixtures/adjacency/esp.source fixtures/adjacency/esp.capture \
    fixtures/adjacency/qfp.source fixtures/adjacency/qfp.capture
```

Supply a standalone saved `show platform software adjacency fp active index INDEX` result and a later saved `show platform hardware qfp active feature cef-mpls adjacency handle HANDLE` result. The reader also accepts the documented QFP echo `show pla hard qfp act feature cef-mpls adjacency handle HANDLE`. Each echo requires a clean hostname followed by `#`, with an optional single space before the command. The prompt labels must match exactly. Each capture can end with that same prompt. Cisco documents these separate display roles and hardware-handle syntax. [Cisco IOS XE CEF guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html) · [Cisco IOS IP Switching command reference](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/ipswitch/command/isw-cr-book/isw-s2.html)

Each ASCII sidecar contains the following records in order, with one space between the label and value. Use `esp` for the first plane and `qfp` for the second. Use LF or CRLF, with EOF also permitted after the last record.

```text
rattle-adjacency-source 1
plane PLANE
observation-set ID
acquisition ID
issuer ID
device ID
realm ID
release ID
instance ID
routing-context global
start YYYY-MM-DDTHH:MM:SSZ
end YYYY-MM-DDTHH:MM:SSZ
capture-sha256 LOWERCASE_SHA256
```

Identifiers contain 1–64 letters, digits, dots, underscores, or dashes. A single dash or any spelling of `unknown` is invalid. Observation set, issuer, device, realm, release, and instance claims must match. The two acquisitions must have distinct identifiers and valid Gregorian UTC intervals. The ESP interval must end strictly before the QFP interval starts. Each digest must match its complete original capture.

The ESP printed adjacency ID must match the queried index. The ESP handle must have printed state `created` and match the QFP command's nonzero hardware handle numerically. The report retains the printed handle spellings. It compares interface names, IPv4 next hops, MTUs, and the decoded 14-byte untagged IPv4 ARPA rewrite independently. The ESP interface index and QFP output UIDB are separate fields. A blank printed UIDB appears as `unknown`.

Each LF TSV observation includes its physical line number. The report binds both sidecars and both captures by byte count and SHA-256. A valid comparison returns both observations and any disagreements. Invalid records, paging, unsupported control characters, and mismatched evidence exit with status 2 and empty stdout. Inputs are limited to 1 MiB each. Each capture accepts ASCII LF, CRLF, or EOF, up to 16,384 lines and 4,096 bytes per line.

The sidecars supply operator claims. Separate evidence is required for actual device identity, hardware authenticity, handle lifetime, convergence, and packet delivery. The report keeps forwarding `unknown` and coverage `partial`.
