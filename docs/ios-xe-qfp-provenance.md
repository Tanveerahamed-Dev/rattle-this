# Correlate saved IOS XE QFP prefix observations

```sh
./bazel-bin/rattle_this correlate-qfp \
    fixtures/qfp-provenance/before.source fixtures/qfp-provenance/before.capture \
    fixtures/qfp-provenance/after.source fixtures/qfp-provenance/after.capture
```

Each capture must satisfy the [exact QFP prefix display profile](ios-xe-qfp.md). A sidecar supplies operator claims and the SHA-256 of that capture's exact bytes. Its ASCII records must appear in this order, with one space between each label and value. Use LF or CRLF. The last record can end at EOF.

```text
rattle-qfp-source 1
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

Identifiers are 1–64 characters drawn from letters, digits, `_`, `.`, and `-`. A single dash or any spelling of `unknown` is invalid. The UTC start and end must form a valid Gregorian interval. The before interval must end strictly before the after interval starts.

The two acquisition identifiers must differ. Issuer, device, realm, release, and instance claims must match exactly, along with the raw prompt labels and canonical query prefixes from the parsed captures. The CLI rejects any invalid or mismatched pair with exit status 2 and empty stdout.

The LF TSV report identifies the reader, operator-supplied tier, query scope, and active-QFP selector. It includes the matched claims, both acquisition intervals, and the exact byte counts and hashes of both sidecars and captures. The before and after leaf records retain each query, node, hardware, length, and prefix line number and all four printed hardware words. `capture-bytes` compares the original captures. `reported-hardware-words` compares the four ordered hexadecimal words independently of letter case.

Repeated bytes under distinct claims produce `capture-bytes same` and supply a single set of capture evidence. The claims require separate authentication. Adjacency remains `unknown` and coverage stays `partial`. Cisco describes separate control-plane, ESP, and QFP records. Exact prefix observations alone leave cross-plane convergence and forwarding behavior unverified. [Cisco IOS command reference](https://www.cisco.com/c/en/us/support/docs/ios-xml/ios/iproute_pi/command/iri-cr-book/iri-cr-s1.html) · [Cisco IOS XE CEF troubleshooting guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)
