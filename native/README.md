# Aagam Mac Privacy for macOS 14+

The app runs on Intel and Apple silicon. Opening it makes no network changes. **Run temporary test** fetches AdGuard Home and HaGeZi PRO++ and tests encrypted Cloudflare lookups on temporary local ports. The test stops automatically. GitHub, the list publisher and Cloudflare receive requests. The app sends no browsing report to Aagam.

**Install protection** is a separate decision after the test. Use a spare unmanaged personal Mac with standard automatic Wi-Fi, no other filter and no VPN. Choose a new dashboard password. The app requests administrator approval from macOS. It sets up a local background service and changes Wi-Fi DNS for all users and networks on that Mac. If the filter fails, websites can stop working. Confirm sign-in, videos, uploads and calls after installation, reboot and network changes.

Use **Recovery → Remove Mac filter** to restore automatic Wi-Fi before removing the app. Open the bundled offline guide if needed. Leave unfamiliar DNS entries alone. Apps, firewall settings, browser permissions and email preferences are independent. Remove them separately. The app does not replace an unrelated filter.

## Build and check

With Xcode installed, run these from the repository root.

```bash
bash test.sh
bash native/test-native.sh
bash native/build.sh
```

The build creates a universal development copy in native/build. It is ad hoc signed for development. Do not distribute that copy. The signed disk image is built in a private signing job with Developer ID and Apple notarization. Check the notarized distribution and the published SHA-256 before sharing.

The app verifies the bundled setup script against a fixed SHA-256. It only accepts predefined actions. The dashboard password is passed to the system password hashing tool through standard input. A fixed privileged operation uses the macOS administrator dialog, verified installer source and a validated password hash. The app does not ask for or save your macOS password. The app offers encrypted upstream DNS only. The command line version also has an optional network resolver mode.

The native fixture tests exercise the command transport, setup, recovery and tampered resource refusal without elevation. The shell fixtures cover partial failures, recovery timeouts, competing changes and cancellation. These do not reproduce a clean Mac reboot. Treat this as a preview until independent review and real clean-Mac install, restart and removal tests are complete.
