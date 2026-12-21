# Mac Privacy · Detailed setup

**Powered by [Aagam](https://aagam.dev/)** · [How we built the privacy plan](README.md#how-we-built-the-privacy-plan)

[Start with the plain-language guide](README.md) if you want to see what changes before running anything.

**One Terminal command for a guided Mac privacy setup.** Preview tracker blocking, choose a DNS provider, then review Chrome, email and firewall settings. Built with AI assistance and free tools.

**Installer v0.1.1 • Preview release.** The temporary DNS preview ran on Apple silicon. Installation, interruption and rollback have been simulated. A complete admin install, reboot and uninstall on a clean Mac and Intel hardware still need testing. Use a spare Mac first. [Read the script](setup.sh) · [Download the HTML guide](https://github.com/rkstudiof-cloud/mac-privacy/releases/download/v0.1.3/guide.html) · [Recovery](#undo)

**Already have uBlock Origin Lite?** Go straight to [Streaming in Chrome](#streaming-in-chrome). You can do this without running the installer or changing DNS.

## Start here

Use a personal, unmanaged Mac with macOS 14 or newer, administrator access, and **automatic DNS on a Wi-Fi connection named Wi-Fi**. This changes Wi-Fi for everyone on that Mac, across networks. Back up first. Skip this on work computers, shared Macs, VPNs, other DNS filters, captive portals and networks with internal names or special DNS. Keep the recovery steps below available offline.

Open **Terminal** with Spotlight. Review [the pinned code](https://github.com/rkstudiof-cloud/mac-privacy/blob/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh), then use the copy button on this single command and press Return. Run it without `sudo`. No Git, Homebrew, Python, account or paid subscription is needed.

```bash
(f=$(/usr/bin/mktemp /private/tmp/mac-privacy.XXXXXXXX) && trap '/bin/rm -f "$f"' EXIT && /usr/bin/curl -qfsS https://raw.githubusercontent.com/rkstudiof-cloud/mac-privacy/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh -o "$f" && echo "cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f  $f" | /usr/bin/shasum -a 256 -c - && /bin/bash "$f" --install)
```

The command downloads a temporary script over HTTPS, checks the SHA-256 digest and removes that download on exit. If verification fails, stop. The checksum only helps if you trust the source of the command.

**Want a trial only?** Replace `--install` with `--preview` before pressing Return. This uses Cloudflare HTTPS on temporary loopback ports and leaves system DNS unchanged. Use `--plan` instead for an offline summary after the script download, `--apps` for app steps only or `--check` for a health check.

## What happens

1. **Choose DNS.** Enter `1` for encrypted Cloudflare public DNS over HTTPS or `2` for the speed-first configuration used in the original experiment. Press Return without a number to quit. No choice is made for you.
2. **Preview.** AdGuard Home 1.0.2 and HaGeZi Multi PRO++ are downloaded. The script checks both local address families, UDP and TCP, dashboard authentication, three normal names and a tracker domain. You can stop here.
3. **Confirm the switch.** Enter `y` only if you want the persistent service. Create a **new**, unique AdGuard admin password and save it in a password manager. Enter your Mac administrator password only at the macOS sudo prompt. Password entry is invisible. The script saves a bcrypt hash for the dashboard. It never needs your Apple ID or Google password.
4. **Review the optional steps.** Choose each separately. Declining an option keeps it unchanged. If you stop here, the confirmed DNS installation remains active.
5. **Verify.** Check ordinary sites, payments, sign-in, video calls, AirDrop and sharing. Repeat after a reboot and a change of network. Some blockers can prevent a sign-in or break an embedded video. Check the specific hostname before allowing it.

| Layer | The script handles | You decide |
| --- | --- | --- |
| System DNS | Verifies and installs [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome/releases/tag/v1.0.2), sets [HaGeZi PRO++](https://github.com/hagezi/dns-blocklists), disables query logging and statistics, switches Wi-Fi after tests | Which resolver sees requests and whether to switch |
| Incoming firewall | Offers to enable the [Apple firewall](https://support.apple.com/guide/mac-help/mh34041/mac) with existing options | Review sharing prompts |
| Outgoing firewall | Offers to verify and install [LuLu](https://objective-see.org/products/lulu.html) 4.6.0 | Approve its system extension and network filter, then review its rules |
| Browser | Offers signed Google Chrome if missing and opens the [uBlock Origin Lite listing](https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh) on request | Choose your profile and set Basic globally. Optionally enable [Optimal on two sites](#streaming-in-chrome) |
| Email | Prints the Spark Classic steps | Turn off automatic remote images in your own mail app |

### Choose your trade-off

- **1 · Encrypted.** Sends unblocked requests to Cloudflare public DNS via HTTPS using parallel IPv4 and IPv6 endpoints. Cloudflare can see lookups. There is no unencrypted DNS fallback. This is public DNS, without a Gateway account, WARP or HTTPS interception.
- **2 · Speed first.** Saves the first DNS address on your current Wi-Fi and uses Cloudflare's 1.1.1.2 and 1.0.0.2 as fallbacks. This copies no address from the original Mac. **Upstream DNS is unencrypted.** Networks can observe it. The address stays fixed when you travel. Private router addresses may reach a different server elsewhere or stop working. Use this only on a stable, trusted network.
- Both options keep normal DNS lifetimes, a 4 MiB cache and optimistic caching off. PRO++ is aggressive. A list can miss trackers or block useful sites. Performance varies by location. DNS cannot hide your IP, stop browser fingerprinting or block every tracker on a site you use. Apps can bypass system DNS.

### Finish the app steps

- **LuLu** · For a quieter start, allow Apple programs, existing applications, DNS and localhost. Leave Passive Mode and Block All off. Existing apps may still contact trackers. Tighten individual rules later. Keep other security tools active.
- **Chrome** · Select the right regular profile before opening the store. Verify Raymond Hill as publisher and check EasyPrivacy if offered. Follow the [site access steps](#streaming-in-chrome) below. Under Privacy and security, [block third-party cookies](https://support.google.com/chrome/answer/95647), review Ad privacy if available and keep [Safe Browsing](https://support.google.com/chrome/answer/9890866) on Standard or Enhanced. After confirming local filtering, decide whether to switch off Chrome's separate Secure DNS to follow the system path. This can reduce transport privacy with option 2. No profile files, cookies or passwords are edited.
- **Spark Classic on Mac** · In Settings → General → Privacy, turn off Load Remote Images. Reopen settings to check. Newer versions may differ. If you load an image or follow a link manually, the sender may still learn you interacted. The script never installs Spark, opens mail or sends anything.

## Streaming in Chrome

Keep **Basic** as the default. It blocks matching network requests. **Optimal** adds page filtering and scripts that can help with some video ads. It lets uBlock Origin Lite read and change data on the sites you approve. Ads may still play. [How filtering modes work](https://github.com/uBlockOrigin/uBOL-home/wiki/Troubleshooting) · [Chrome site permissions](https://support.google.com/chrome/answer/2664769)

These steps are manual. The installer never grants extension permissions. Names can vary by Chrome version.

1. **Start in the right profile.** Open Chrome → Extensions → Manage extensions → uBlock Origin Lite → Details → Site access. Note existing exceptions. A new installation may request all-sites access. Decline if you are uncomfortable. If you accept, restrict access before browsing. Start with **On click** (sometimes **On select**) and check that the extension’s default filtering mode is **Basic**. Changing an existing setup can remove prior exceptions.
2. **Set Prime Video.** Visit [www.primevideo.com](https://www.primevideo.com/). Open Extensions → uBlock Origin Lite. Check the hostname in the popup and select **Optimal** for this website. Approve only the matching host, then reload. Stop if a different host or all websites are requested.
3. **Set YouTube.** Repeat on [www.youtube.com](https://www.youtube.com/). Leave the global mode at Basic. If you prefer to grant no ongoing access, skip both exceptions.
4. **Verify both controls.** Chrome should show **On specific sites** with just those two host entries. Check the extension popup on each after reload. Both should say **Optimal**. Review any previous overrides and confirm **Basic** on an unrelated site. Keep Incognito and file access off. Try play, pause, resume and seek. An ad-free start alone cannot prove a block.

**Undo one site** by selecting Basic in its popup, then removing just its entry under Site access and reloading. Changing mode alone can leave the permission behind. If you remove both and have no other entries, verify On click again. The DNS undo command leaves these settings alone.

## Check and maintain

Open [the local dashboard](http://127.0.0.1:3480) with username `admin`. DNS listens only on `127.0.0.1` and `::1` on port 53. The local HTTP dashboard requires a password. Keep access on this Mac. Only the blocklist refreshes automatically, every eight hours. Review vendor security updates regularly. Before changing the service layout or version, keep a backup and check the project release notes. Re-running this installer does not upgrade or overwrite a resolver.

```bash
/bin/bash /Library/MacPrivacy/setup.sh --check
```

If a preview fails, check your connection, other resolvers, firewall prompts and available ports. Keep security controls on. If an app step fails after DNS succeeds, run the original command with `--apps`. [Verification and testing details](VERIFICATION.md) describe the trust boundaries and remaining tests.

## Undo

Run this offline command for an installation made with this repository only.

```bash
/bin/bash /Library/MacPrivacy/setup.sh --undo
```

The script checks ownership, restores automatic DNS before stopping the service, and preserves a local backup under `/Library/MacPrivacy.retired-…`. It refuses to overwrite changed DNS or a changed launch job. It cannot undo your existing installation from a different tool.

**No internet?** If this tool set the only two manual Wi-Fi DNS entries and the service previously used automatic DNS, open System Settings → Wi-Fi → Details → DNS. Remove only `127.0.0.1` and `::1`. Click OK and apply if prompted. Check connectivity, then run undo. Leave custom, managed or unfamiliar entries alone.

App choices remain independent. Restore only settings you changed. Remove a newly added extension via Chrome → Extensions. Use LuLu's own uninstall option. Review Apple firewall settings under Network and leave protection on if unsure. Restore prior Spark and Chrome choices individually. Avoid deleting profiles or app data.

## Privacy and scope

No analytics, account registration or uploaded report. GitHub and download providers see ordinary requests, and the selected DNS service sees the test lookups and permitted queries. Query history, individual addresses from the original network, private account data and configuration backups are excluded from this repository. Do not paste personal logs or passwords into public issues.

This project is independent of the software publishers. Tools and lists are downloaded from their publishers and retain their own terms. The script makes no router changes, does not install a root certificate and does not change the default browser.
