# Aagam Mac Privacy 0.2.0 · Native preview

The [download](https://github.com/rkstudiof-cloud/mac-privacy/releases/tag/v0.2.0) is a signed disk image for macOS 14 and later. Both the application and disk image were signed with Developer ID Application, accepted by Apple for notarization, stapled and validated. Gatekeeper accepted both. The developer shown on macOS is Harshit Jain. Apple notarization does not replace an independent review.

The disk image SHA-256 is `7fbd0799dd5127587f3aa45f72667b7ae509ff215339781d2c65e7b829ed43c8`. The anonymously downloaded copy matched the image tested. Source commit [3f89d0a](https://github.com/rkstudiof-cloud/mac-privacy/tree/3f89d0ac56104c65fc7af32fb71ddbd43474ce83/native) contains the native app. The app bundles the existing shell engine and the original offline guide. Follow the native Recovery screen to remove the filter without Terminal.

- Verified both architecture slices. Self-tests passed natively on Apple silicon and under Rosetta for Intel.
- The signed app opened and ran a temporary filter on Apple silicon. Tests checked IPv4 and IPv6 loopback, TCP and UDP, a blocked tracker, three ordinary names and a locked dashboard. The app recognized the existing filter and did not offer to replace it.
- Simulated installation and removal through the native command bridge. Rejected a modified setup resource. Separate fixtures covered cancellation, password validation, partial failures, timeouts, changed Wi-Fi settings and modified service files.
- Still pending on a clean Mac are a real administrator-approved installation, restart, network change, app permissions and removal. No physical Intel or phone test was performed. Use a spare personal Mac first.

## Earlier command line guide

# Mac Privacy · Release checks · Guide v0.1.4

**Powered by [Aagam](https://aagam.dev/)** · Aagam provides the privacy plan and setup infrastructure, including the installer, tests and recovery instructions. AdGuard Home runs locally. The installer uses no Aagam service for DNS, reporting or account access.

This documentation release keeps the v0.1.1 installer unchanged. [Plain-language overview](README.md) · [Full setup notes](SETUP.md)

Review [setup.sh](setup.sh) before allowing privileged changes. This is a source release. It is not a signed or notarized Mac installer package. An independent audit and clean-machine testing are still needed.

## Integrity

The README fixes the script to commit `769a87fb353e6f92fd55395ee3019daa02c32c25`. Its SHA-256 is `cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f`. The pinned hash protects against an unexpected download. Anyone controlling the README can also change that hash. Compare the source with a copy you trust.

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

## Tracker test

In an earlier test on one Mac, AdGuard Home with HaGeZi PRO++ blocked 11 of 12 selected tracker domain names. All 40 ordinary service names in the comparison resolved. These were address lookups, not page loads. The sample cannot predict an overall blocking rate or whether you will see a particular ad. The short public preview checks a single tracker. The shop illustration is a simulation.

## Internet speed

We used Apple’s networkQuality on one Wi-Fi connection during the original Mac setup. These are sequential observations of the speed-first setup, not benchmarks of the public installer or the encrypted option.

| Stage | Downloads (Mbps) | Uploads (Mbps) | Runs |
| --- | ---: | ---: | --- |
| Before | 137.7 | 147.2 | 1 |
| AdGuard Home | 135.5 | 144.4 | Median of 3 |
| AdGuard Home and LuLu | 140.5 | 133.6 | 1 |

The last upload was about 9% below the first. The sample cannot separate software effects from variation in Wi-Fi or the internet connection. Looking up a website name is a separate step from downloading a file. Preview checks filtering and connectivity only.

## Streaming setup

The v0.1.1 script changes only the version label and printed Chrome walkthrough. The installer does not edit profiles, cookies, site permissions or extension data. The public guide contains no viewing history. The DNS preview and publisher checks below describe the original v0.1.0 testing.

To check the optional setup, confirm Basic is the default and Chrome lists only `www.primevideo.com` and `www.youtube.com` under **On specific sites**. Check that the popup shows **Optimal** on each of those sites after reload and **Basic** on an unrelated site. Test a fresh ad-supported start, pause, resume and seeking. Compare the same titles in both modes and alternate which mode runs first. Separate sponsored page cards from in-player ads. A replay, subscription or change in ad inventory can yield an ad-free start in either mode. Signed-in playback can affect history.

To return to the baseline, select Basic on each site and separately remove its temporary host grant. Check **On click** when no grants remain. [Detailed steps](README.md#streaming-in-chrome)

## What was tested

- **Live, Apple silicon** · An isolated non-admin preview ran the downloaded AdGuard Home and PRO++ list. Loopback A and AAAA blocking for `doubleclick.net`, successful A lookups for `example.org`, `www.apple.com` and `github.com`, UDP and TCP access and HTTP 401 on the unauthenticated status endpoint were checked. Empty responses get one retry. Early trials had intermittent upstream failures. No settings changed. The existing installation on that Mac also passed the read-only health check. Checks use a generated subdomain of doubleclick.net to avoid relying on a cached answer.
- **Publisher checks** · The LuLu and Chrome images were opened read-only for signature and Gatekeeper checks. No apps were installed during this verification.
- **Offline simulation** · Run `/bin/bash test.sh` in a reviewed checkout on a Mac. The suite validates both launchd files, checks guardrails and simulates the installation transaction in a temporary directory with fake network and service commands. It covers failure before and after the DNS switch, interruption, undo order, refusal after drift and cancellation. It does not invoke sudo. Run `shellcheck -x setup.sh test.sh` if ShellCheck is available.
- **Still needed before broad rollout** · On disposable clean Apple silicon and Intel Macs, test the entire admin path, credential entry, app copies, denied approvals, update, restart, Wi-Fi change, recovery while offline and removal. Do not assume any particular latency or tracker-blocking rate.

## Persistent changes

The resolver runs as a root launch daemon to bind port 53. Configuration, bcrypt hash, binary and filter data are kept in a protected directory under `/Library/MacPrivacy/resolver`. The installer records the Wi-Fi service identifier and initial automatic mode locally. A separate launchd recovery job attempts to restore that DNS mode after 150 seconds if the switch was interrupted. Successful setup removes that job. It is not a permanent watchdog. After a confirmed setup, use [offline recovery](README.md#undo) for subsequent outages.

No remote management, bypass of browser prompts or background collection of private logs is required. Review the [official Chrome extension instructions](https://support.google.com/chrome/answer/2664769) and [LuLu instructions](https://objective-see.org/products/lulu.html) before granting permissions.
