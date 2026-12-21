# Mac Privacy

<img src="aagam.svg" width="36" height="36" align="middle" alt=""> &nbsp; **Powered by [Aagam](https://aagam.dev/)** · Free preview for personal Macs

When you open a shopping page, your browser may also contact an advertising company. Mac Privacy helps block many of those extra connections. You can also reduce email tracking and see when apps go online.

**Reading this page changes nothing.** You can use the Chrome or email tips without installing the Mac filter.

[Download the guide to read offline](https://github.com/rkstudiof-cloud/mac-privacy/releases/download/v0.1.3/guide.html) · [Aagam’s plan](#how-we-built-the-privacy-plan) · [Try it](#start-here) · [Undo changes](#undo)

## Will this slow down my internet?

**Our downloads stayed about the same.** Sending files was about 9% slower in our last test. We tested one Mac on one Wi-Fi connection. We can’t tell whether the software caused the difference. Some sites may take a little longer to open.

Try a video call and upload the same file before and after setup. The short test below checks whether the filter works. It doesn’t measure speed. [See the measurements](VERIFICATION.md#internet-speed)

## Will this install apps I don’t know?

**The test downloads and runs one program called AdGuard Home.** It stops and removes the temporary files afterward. Keeping the filter or adding apps requires your approval.

| What you’ll see | Why it’s there | Your choice |
| --- | --- | --- |
| [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome) | Checks website names against [HaGeZi PRO++](https://github.com/hagezi/dns-blocklists), a list of known ads and trackers | Test it once or let it keep running on your Mac |
| Apple firewall | Limits unwanted connections coming into your Mac | Already built in. You can turn it on |
| [LuLu](https://objective-see.org/products/lulu.html) | Can ask when an app tries to connect out | Optional. Skip it if you don’t want alerts |
| [Google Chrome](https://www.google.com/chrome/) and [uBlock Origin Lite](https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh) | Block many ads and trackers in Chrome | Keep your browser. You add the extension yourself |
| Spark Classic | Waits for you to load pictures, which can reveal when you opened a message | A setting if you already use Spark. We don’t install it or read your email |

**What’s verified?** The command checks that the setup file matches the copy we published. Setup checks the AdGuard Home download and verifies the publishers of new Chrome and LuLu downloads. The block list changes. We haven’t reviewed every address.

**What’s still unverified?** We wrote the setup script with AI assistance. It hasn’t had an independent security review or Apple’s installer checks. If you don’t trust the source, skip the command. Stop if a check fails or your Mac warns you. [What we tested](VERIFICATION.md)

## How we built the privacy plan

Aagam powers the privacy plan, the guided setup and the tests behind Mac Privacy. **You should be able to see what changes, decide what to keep and undo it yourself.**

1. **Start small.** The first test runs a filter on your Mac and then stops. You decide whether to keep it.
2. **Test the trade-offs.** In our short video tests, we saw fewer ads with stronger filtering. But the extension needed permission to read and change pages. So we recommend Basic for everyday browsing. You can give it more access on just YouTube and Prime Video if you choose. [See the Chrome steps](#streaming-in-chrome).
3. **Keep control.** Save the [undo steps](#undo) first. Check your usual sites, video calls and uploads before deciding what works for you.

## What happens to my personal information?

You don’t need an Aagam account. Your browsing doesn’t go through Aagam, and the setup sends Aagam no browsing history or test results. The filter is set to keep no list of your website lookups. GitHub and the companies providing downloads see your requests. The service that helps your Mac find websites can see the names it looks up. Sites where you sign in can still record what you do.

This setup is free. You don’t need a new online account. It leaves your router, phone and other computers alone.

## Start here

**This is an early version.** We tested the temporary check on a Mac with an Apple chip. We still need to test a full installation, restart and removal on clean Macs. Start on a spare personal Mac with macOS 14 or newer. Skip the command on work or shared Macs, with a VPN, another filter, custom Wi-Fi settings or a network that asks you to sign in.

If you only want [Chrome](#streaming-in-chrome) or [email](#email) changes, skip both commands. **Save this page before installing.** If the filter stops working, websites may stop opening. The [undo steps](#undo) work offline.

### Try it once

Review [what runs](https://github.com/rkstudiof-cloud/mac-privacy/blob/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh) or ask someone you trust to check it. If you’re comfortable, press **⌘ Space**, type **Terminal** and open it. Copy the whole line, paste it and press Return.

```bash
(f=$(/usr/bin/mktemp /private/tmp/mac-privacy.XXXXXXXX) && trap '/bin/rm -f "$f"' EXIT && /usr/bin/curl -qfsS https://raw.githubusercontent.com/rkstudiof-cloud/mac-privacy/769a87fb353e6f92fd55395ee3019daa02c32c25/setup.sh -o "$f" && echo "cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f  $f" | /usr/bin/shasum -a 256 -c - && /bin/bash "$f" --preview)
```

Look for **Preview passed**. The test asks Cloudflare to find a few website names and checks that a known tracker is blocked. It stops without changing Wi-Fi settings. It needs no administrator password and gives no ongoing protection.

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

## Streaming in Chrome

In **Settings → Privacy and security**, block third-party cookies to limit tracking between sites. Keep Safe Browsing on Standard or Enhanced.

**Basic** already blocks many ads. **Optimal** gives the extension permission to read and change pages on sites you choose. Ads can still appear on Prime Video and YouTube.

<details>
<summary>Set up the extension and limit its access</summary>

1. Use your regular Chrome profile. Choose **uBlock Origin Lite by Raymond Hill** in the Chrome Web Store. If it requests access to all sites, you can decline. If you accept, restrict it before browsing.
2. Open Extensions → Manage extensions → uBlock Origin Lite → Details → Site access. Note any existing exceptions. Start with **On click** or **On select** and **Basic** as the default.
3. For stronger filtering, open the extension on **www.primevideo.com** and **www.youtube.com** separately. Select **Optimal** for that website, approve only its address and reload. Stop if asked to allow all sites at this step.
4. Verify **On specific sites** lists only those two. Check Basic elsewhere. To undo, switch each site back to Basic and remove its entry in Chrome’s Site access list.

[Full Chrome instructions](SETUP.md#streaming-in-chrome)

</details>

## Email

In Spark Classic, open **Settings → General → Privacy** and turn off **Load Remote Images**. Pictures wait for your click. Opening a picture or following a link can still tell the sender you interacted.

## Undo

If you only ran the short test, there’s nothing to undo. If one site breaks, reverse your last change there first.

**If you installed the filter with this guide**, run the line below in Terminal and confirm when asked. It restores automatic Wi-Fi lookups, stops the filter and keeps a backup. Undo app and firewall changes separately.

```bash
/bin/bash /Library/MacPrivacy/setup.sh --undo
```

**Already offline?** If this setup added `127.0.0.1` and `::1` as the only two entries, open System Settings → Wi-Fi → Details → DNS. Remove just those entries, click OK and apply. Leave unfamiliar settings alone. Check the connection and run the undo command. [More recovery help](SETUP.md#undo)
