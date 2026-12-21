# Mac Privacy

<img src="aagam.svg" width="36" height="36" align="middle" alt=""> &nbsp; **Powered by [Aagam](https://aagam.dev/)** · Free preview for personal Macs

**You visited a shop. Who else noticed?** Opening one page can tell advertisers you were there. Mac Privacy helps block those extra connections.

In [one Mac test](VERIFICATION.md#tracker-test), the filter blocked **11 of 12** known tracker addresses. Results vary. Video ads can still appear.

[**Download for Mac**](https://github.com/rkstudiof-cloud/mac-privacy/releases/download/v0.2.0/Aagam-Mac-Privacy-0.2.0.dmg) · [Illustrated guide](https://aagam.dev/mac-privacy) · [Release checks](https://github.com/rkstudiof-cloud/mac-privacy/releases/tag/v0.2.0)

**No Terminal required.** On a spare personal Mac with macOS 14 or later, open the disk image, drag Aagam Mac Privacy to Applications, then open it. Choose **Run temporary test**. If it passes, you can install the filter and approve changes in macOS. Use **Apps & email** for optional steps. Keep the app for recovery.

Apple silicon and Intel. Signed with Developer ID and notarized by Apple. macOS shows Harshit Jain as the developer. This is an early preview. Avoid managed Macs, VPNs, custom Wi-Fi setups and existing filters.

[Offline guide for the original command line version](https://github.com/rkstudiof-cloud/mac-privacy/releases/download/v0.1.4/guide.html) · [Undo changes](#undo)

## Start here

Pick one. Chrome and Spark Classic need no extra apps.

- [**Chrome**](#streaming-in-chrome) · Limit tracking between sites.
- [**Spark Classic**](#email) · Reduce email tracking.
- [**Mac filter**](#try-it-once) · Test blocking across apps.

**Speed** · Downloads stayed similar. Our last upload was 9% slower. We ran too few tests to tell why. [Measurements](VERIFICATION.md#internet-speed)

**Trust** · The test runs AdGuard Home temporarily. The installer still needs independent review and full testing on clean Macs. [Check the software](VERIFICATION.md)

<details>
<summary>What runs, and who sees my data?</summary>

| What you’ll see | Why it’s there | Your choice |
| --- | --- | --- |
| [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome) | Checks website names against [HaGeZi PRO++](https://github.com/hagezi/dns-blocklists), a list of known ads and trackers | Test it once or let it keep running on your Mac |
| Apple firewall | Limits unwanted connections coming into your Mac | Already built in. You can turn it on |
| [LuLu](https://objective-see.org/products/lulu.html) | Can ask when an app tries to connect out | Optional. Skip it if you don’t want alerts |
| [Google Chrome](https://www.google.com/chrome/) and [uBlock Origin Lite](https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh) | Block many ads and trackers in Chrome | Keep your browser. You add the extension yourself |
| Spark Classic | Waits for you to load pictures, which can reveal when you opened a message | A setting if you already use Spark. We don’t install it or read your email |

**What’s verified?** The command checks that the setup file matches the copy we published. Setup checks the AdGuard Home download and verifies the publishers of new Chrome and LuLu downloads. The block list changes. We haven’t reviewed every address.

**What’s still unverified?** We wrote the setup script with AI assistance. The standalone shell script has no Apple installer signature. The native Mac app is signed and notarized. Neither has had an independent security review. If you don’t trust the source, skip the command. Stop if a check fails or your Mac warns you. [What we tested](VERIFICATION.md)

You don’t need an Aagam account. Your browsing doesn’t go through Aagam, and the setup sends Aagam no browsing history or test results. The filter is set to keep no list of your website lookups. GitHub and the companies providing downloads see your requests. The service that helps your Mac find websites can see the names it looks up. Sites where you sign in can still record what you do.

This setup is free. You don’t need a new online account. It leaves your router, phone and other computers alone.

</details>

<a id="streaming-in-chrome"></a>

## Chrome

Open **Settings → Privacy and security → Third-party cookies → Block third-party cookies**. Keep Safe Browsing on. If sign-in breaks, reverse the cookie change. [Optional ad blocking and video settings](SETUP.md#streaming-in-chrome)

## Email

In Spark Classic, turn off **Settings → General → Privacy → Load Remote Images**. Pictures wait for a click. Loading one can still reveal that you opened the message.

## Try it once

In the app, select **Run temporary test**. This does not change your Wi-Fi settings. The command below is an alternative for people using Terminal.

<details>
<summary>Show the original Terminal instructions</summary>

**This is an early version.** We tested the temporary check on a Mac with an Apple chip. We still need to test a full installation, restart and removal on clean Macs. Start on a spare personal Mac with macOS 14 or newer. Skip the command on work or shared Macs, with a VPN, another filter, custom Wi-Fi settings or a network that asks you to sign in.

**Save this page before installing.** If the filter stops working, websites may stop opening. The [undo steps](#undo) work offline.

This downloads and runs AdGuard Home briefly. It asks Cloudflare to find a few website names. It leaves Wi-Fi settings unchanged and stops afterward.

Review [what runs](https://github.com/rkstudiof-cloud/mac-privacy/blob/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh) or ask someone you trust to check it. If you’re comfortable, press **⌘ Space**, type **Terminal** and open it. Copy the whole line, paste it and press Return.

```bash
(f=$(/usr/bin/mktemp /private/tmp/mac-privacy.XXXXXXXX) && trap '/bin/rm -f "$f"' EXIT && /usr/bin/curl -qfsS https://raw.githubusercontent.com/rkstudiof-cloud/mac-privacy/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh -o "$f" && echo "cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f  $f" | /usr/bin/shasum -a 256 -c - && /bin/bash "$f" --preview)
```

Look for **Preview passed**. The test checks that a known tracker is blocked. It needs no administrator password and gives no ongoing protection.

<details>
<summary><strong>Keep the filter running · installation command</strong></summary>

Back up first. Save the [recovery steps](#undo) offline. You need to be able to approve changes on the Mac. Use a connection named **Wi-Fi** with automatic settings for finding websites, called DNS. If you’re unsure, stop here.

```bash
(f=$(/usr/bin/mktemp /private/tmp/mac-privacy.XXXXXXXX) && trap '/bin/rm -f "$f"' EXIT && /usr/bin/curl -qfsS https://raw.githubusercontent.com/rkstudiof-cloud/mac-privacy/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh -o "$f" && echo "cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f  $f" | /usr/bin/shasum -a 256 -c - && /bin/bash "$f" --install)
```

1. Choose **1** for a private connection to Cloudflare. Cloudflare can see the website names it looks up. Option **2** uses the current network’s service. It may be faster, but the network can see those names. It may stop working on other Wi-Fi networks.
2. The test runs again. When asked to install and switch Wi-Fi, press Return to stop or type **y** to continue. Keeping the filter affects everyone on this Mac across Wi-Fi networks.
3. Create a separate password for the filter. Use your Mac password only when macOS asks to approve the change. The setup never needs an Apple ID or Google password.
4. The remaining choices are optional. Declining them keeps the filter you approved. Test sign-ins, video, calls and sharing again after restarting or changing Wi-Fi.

[More installation help](SETUP.md) · [Check an existing installation](SETUP.md#check-and-maintain)

</details>

</details>

## Undo

In the app choose **Recovery → Remove Mac filter** before deleting the app. Optional apps and settings stay in place.

<details>
<summary>Restore your connection or remove the filter</summary>

If you only ran the short test, there’s nothing to undo. If one site breaks, reverse your last change there first.

**If you installed the filter with this guide**, run the line below in Terminal and confirm when asked. It restores automatic Wi-Fi lookups, stops the filter and keeps a backup. Undo app and firewall changes separately.

```bash
/bin/bash /Library/MacPrivacy/setup.sh --undo
```

**Already offline?** If this setup added `127.0.0.1` and `::1` as the only two entries, open System Settings → Wi-Fi → Details → DNS. Remove just those entries, click OK and apply. Leave unfamiliar settings alone. Check the connection and run the undo command. [More recovery help](SETUP.md#undo)

</details>

## How we built the privacy plan

Aagam powers the plan, setup and tests. You choose what to keep. Filtering runs on your Mac and sends no browsing history to Aagam. [Detailed setup](SETUP.md) · [Test results](VERIFICATION.md)
