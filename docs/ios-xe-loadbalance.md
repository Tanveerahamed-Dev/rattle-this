# Resolve saved IOS XE load-balanced prefix evidence

Select the profile that matches your files. Both require a matching IPv4 `OBJ_LOADBALANCE` prefix and two to eight distinct direct adjacency members. Supply exactly one complete evidence bundle per member. The examples pass the member bundles in reverse order. The report follows the declared member order.

## Catalyst F0

```sh
(
    cd fixtures/loadbalance/catalyst-f0 || exit
    ../../../bazel-bin/rattle_this resolve-loadbalance catalyst-f0 \
        prefix.source prefix.capture loadinfo.source loadinfo.capture \
        f0-b.source f0-b.capture f0-a.source f0-a.capture
)
```

Use the F0 prefix detail, F0 indexed loadinfo, and F0 indexed adjacency displays. Sidecar planes are `prefix`, `loadinfo`, and `f0`. Each of the two to eight children must be a direct adjacency. Prefix and adjacency handles must print `(nil) (created)`, and the loadinfo handle must print `(nil)`.

The loadinfo row requires an empty hash algorithm and an all-zero color map. It must provide at least as many hash buckets as paths, up to 256 buckets. Every bucket must use a zero-based ordinal in range, and every path must appear at least once. The report preserves the ordered bucket list and counts each ordinal. The example contains five buckets with unequal path counts. Flow selection and traffic shares require separate evidence. [Cisco Catalyst F0 loadinfo example](https://www.cisco.com/c/en/us/support/docs/cloud-systems-management/catalyst-center/225615-troubleshoot-sda-forwarding-north-south.html) · [Cisco Catalyst MPLS example](https://www.cisco.com/c/en/us/support/docs/switches/catalyst-9500-series-switches/217704-configure-and-verify-mpls-on-catalyst-90.html)

## Router ESP and QFP

```sh
(
    cd fixtures/loadbalance/esp-qfp || exit
    ../../../bazel-bin/rattle_this resolve-loadbalance esp-qfp \
        prefix.source prefix.capture roster.source roster.capture \
        esp-b.source esp-b.capture qfp-b.source qfp-b.capture \
        esp-a.source esp-a.capture qfp-a.source qfp-a.capture
)
```

The router profile uses a saved ESP prefix detail display and a separate operator-supplied member roster. Sidecar planes are `prefix`, `roster`, `esp`, and `qfp`. The roster binds the exact canonical prefix and raw prefix digest. Use one line per direct member, in the order you want reported.

```text
rattle-loadbalance-roster 1
prefix CIDR
prefix-sha256 LOWERCASE_SHA256
group GROUP_ID
members N
member OBJ_ADJACENCY ID
member OBJ_ADJACENCY ID
```

Members use the [ESP-to-QFP adjacency profile](ios-xe-adjacency.md). The prefix and ESP member handles must be nonzero and print `(created)`. Each ESP member joins to its own QFP query by numeric hardware handle. The prefix handle stays separate. The example preserves one member's next-hop and MTU disagreements.

The explicit roster supplies membership and router `hash-buckets` is `unknown`. Cisco lists loadinfo in its ASR 1000 unsupported-command appendix. Router loadinfo evidence remains unqualified. [Cisco ASR 1000 unsupported commands](https://www.cisco.com/c/en/us/td/docs/routers/asr1000/configuration/guide/chassis/asr1000-software-config-guide/app-a-asr.pdf) · [Cisco IOS IP Switching command reference](https://www.cisco.com/c/en/us/td/docs/ios-xml/ios/ipswitch/command/isw-cr-book/isw-s2.html) · [Cisco IOS XE CEF guide](https://www.cisco.com/c/en/us/support/docs/ip/express-forwarding-cef/211377-Understand-and-Troubleshoot-CEF-on-IOS-X.html)

Each input needs a strict [adjacency source sidecar](ios-xe-adjacency.md) binding its exact bytes. Context claims must agree and all acquisition IDs must differ. The prefix acquisition ends before the group acquisition begins. The group acquisition ends before each member acquisition starts. For router members, ESP also precedes QFP. Sibling members may overlap in time.

Invalid, incomplete, duplicate, or incompatible evidence returns exit 2 with empty stdout. A valid report retains every named member, its source identities and line numbers. `flow-selection` and `forwarding` remain `unknown`, with `coverage partial`. The examples are synthetic. Device and release qualification require independent evidence.
