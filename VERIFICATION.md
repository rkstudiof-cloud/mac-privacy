# Release checks · v0.1.0

Review [setup.sh](setup.sh) before allowing privileged changes. This is a source release. It is not a signed or notarized Mac installer package. An independent audit and clean-machine testing are still needed.

## Integrity

The README fixes the script to commit `f3dac08000025fa47382c3a7f1d492a2fbdf958e`. Its SHA-256 is `88a42bd302b12a2508ff3775451583882a4038227d026758ee57a16399f1b0e2`. The pinned hash protects against an unexpected download. Anyone controlling the README can also change that hash. Compare the source with a copy you trust.

The maintainer checked the two AdGuard Home archives against the [v1.0.2 checksums](https://github.com/AdguardTeam/AdGuardHome/releases/download/v1.0.2/checksums.txt) and verified both enclosed detached signatures with GnuPG against [AdGuard's published fingerprint](https://github.com/AdguardTeam/AdGuardHome/wiki/Verify-Releases), `28645AC9776EC4C00BCE2AFC0FE641E7235E2EC6`. At setup time the script verifies the archive and the extracted executable by SHA-256, then checks the privileged copy again. This does not require GnuPG on the destination.

| AdGuard Home 1.0.2 | SHA-256 |
| --- | --- |
| Apple silicon ZIP | `f812cfa792abbefbd66aca1296e3b971afe6e980e0628bc89a5b046d41e9ca8b` |
| Apple silicon executable | `03c52933503595c22e654e07571d5849f2dd9b472cb5dd1ad1005bf29140c413` |
| Intel ZIP | `51ecd94db5fe05554488c8d5bdb8ac0c98bcb85068914eaf1d9aba29d1ee2f62` |
| Intel executable | `1562b8fc30c65177ab8fa8339646756a3ebe98aec283b046e6b5b66db88544cc` |

- [LuLu 4.6.0](https://github.com/objective-see/LuLu/releases/tag/v4.6.0) image digest `dae17df4829c0974376cba7d4340a6d69f0d54ab02e7f763cac81ba3f735c6f9`. Objective-See team `VBG97UB4TA`, bundle `com.objective-see.lulu.app`.
- [Google Chrome](https://www.google.com/chrome/) stable is a changing vendor download. Google team `EQHXZ8M8AV`, bundle `com.google.Chrome`. The two app bundles are checked for publisher and identifier with codesign and assessed by Gatekeeper before installation. No quarantine removal or Gatekeeper override. Installation requires a writable Applications folder.
- [HaGeZi Multi PRO++](https://github.com/hagezi/dns-blocklists) changes regularly. Setup checks HTTPS, title, size, domain-rule syntax and a known control. Future list refreshes are handled by [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome/wiki/Configuration) itself. They depend on continued publisher trust.
- No package manager, automatic code updater or runtime libraries are installed by the script. Vendors may provide their own software updates. Follow publisher advisories and recheck signatures when updating pins.

## What was tested

- **Live, Apple silicon** · An isolated non-admin preview ran the downloaded AdGuard Home and PRO++ list. Loopback A and AAAA blocking for `doubleclick.net`, successful A lookups for `example.org`, `www.apple.com` and `github.com`, UDP and TCP access and HTTP 401 on the unauthenticated status endpoint were checked. Empty responses get one retry. Early trials had intermittent upstream failures. No settings changed. The existing installation on that Mac also passed the read-only health check. Checks use a generated subdomain of doubleclick.net to avoid relying on a cached answer.
- **Publisher checks** · The LuLu and Chrome images were opened read-only for signature and Gatekeeper checks. No apps were installed during this verification.
- **Offline simulation** · Run `/bin/bash test.sh` in a reviewed checkout on a Mac. The suite validates both launchd files, checks guardrails and simulates the installation transaction in a temporary directory with fake network and service commands. It covers failure before and after the DNS switch, interruption, undo order, refusal after drift and cancellation. It does not invoke sudo. Run `shellcheck -x setup.sh test.sh` if ShellCheck is available.
- **Still needed before broad rollout** · On disposable clean Apple silicon and Intel Macs, test the entire admin path, credential entry, app copies, denied approvals, update, restart, Wi-Fi change, recovery while offline and removal. Do not assume any particular latency or tracker-blocking rate.

## Persistent changes

The resolver runs as a root launch daemon to bind port 53. Configuration, bcrypt hash, binary and filter data are kept in a protected directory under `/Library/MacPrivacy/resolver`. The installer records the Wi-Fi service identifier and initial automatic mode locally. A separate launchd recovery job attempts to restore that DNS mode after 150 seconds if the switch was interrupted. Successful setup removes that job. It is not a permanent watchdog. After a confirmed setup, use [offline recovery](README.md#undo) for subsequent outages.

No remote management, bypass of browser prompts or background collection of private logs is required. Review the [official Chrome extension instructions](https://support.google.com/chrome/answer/2664769) and [LuLu instructions](https://objective-see.org/products/lulu.html) before granting permissions.
