import AppKit
import SwiftUI

private let copper = Color(red: 1, green: 0.67, blue: 0.44)
private let ink = Color(red: 0.055, green: 0.065, blue: 0.08)
private let fm = FileManager.default
enum Page: String, CaseIterable {
  case protect = "Mac filter"
  case apps = "Apps & email"
  case recovery = "Recovery"
  var symbol: String {
    switch self {
    case .protect: return "shield.lefthalf.filled"
    case .apps: return "square.grid.2x2"
    case .recovery: return "arrow.counterclockwise"
    }
  }
}
struct CopperButton: ButtonStyle {
  @Environment(\.isEnabled) var enabled
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: 14, weight: .semibold)).padding(.horizontal, 18).padding(
      .vertical, 11
    )
    .foregroundStyle(ink).background(
      copper.opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45),
      in: RoundedRectangle(cornerRadius: 9))
  }
}
@MainActor final class StateModel: ObservableObject {
  @Published var page: Page = .protect
  @Published var busy: Action?
  @Published var tested = false
  @Published var installed = fm.fileExists(atPath: "/Library/MacPrivacy/owner")
  @Published var conflict =
    fm.fileExists(atPath: "/Library/AdGuardHome")
    || fm.fileExists(atPath: "/Library/LaunchDaemons/local.privacy.adguardhome.plist")
  @Published var notice = ""
  @Published var failure = false
  @Published var confirm: Action?
  @Published var password = ""
  @Published var again = ""
  func refresh() {
    installed = fm.fileExists(atPath: "/Library/MacPrivacy/owner")
    conflict =
      fm.fileExists(atPath: "/Library/AdGuardHome")
      || fm.fileExists(atPath: "/Library/LaunchDaemons/local.privacy.adguardhome.plist")
  }
  func perform(_ action: Action) {
    guard busy == nil else { return }
    if action == .install {
      guard tested, Engine.validPassword(password), password == again, !installed, !conflict else {
        return
      }
    }
    let secret = action == .install ? password : ""
    password = ""
    again = ""
    if action == .preview || action == .install || action == .remove { tested = false }
    busy = action
    notice = ""
    failure = false
    Task {
      do {
        let output = try await Task.detached(priority: .userInitiated) {
          try Engine.run(action, password: secret)
        }.value
        switch action {
        case .preview:
          tested = true
          notice =
            "Test passed. The tracker was blocked and three ordinary sites resolved. The test has stopped."
        case .install:
          notice =
            "Filter installed. The Wi-Fi checks passed. Try your usual sites now and after restarting."
        case .check:
          notice =
            "The local filter and Wi-Fi tests passed. These checks don’t cover your browser or email."
        case .remove:
          notice = "Automatic Wi-Fi restored. The filter was removed and a protected backup kept."
        case .firewall: notice = "The Apple firewall is on. Check any sharing services you use."
        case .chrome, .lulu:
          notice = output.components(separatedBy: "\n").last ?? "Review permissions in the app."
        }
      } catch {
        failure = true
        notice = error.localizedDescription.replacingOccurrences(
          of: "Use --check or --apps.", with: "Check your existing filter.")
        if action == .install || action == .remove {
          notice += " Check Wi-Fi. See Recovery if sites won’t open."
        }
      }
      refresh()
      busy = nil
    }
  }
}
struct MainScreen: View {
  @StateObject var model = StateModel()
  @Environment(\.scenePhase) var phase
  @FocusState var field: Bool
  func heading(_ title: String, _ text: String) -> some View {
    VStack(alignment: .leading, spacing: 9) {
      Text(title).font(.system(size: 29, weight: .bold)).tracking(-0.8)
      Text(text).font(.system(size: 15)).foregroundStyle(.secondary).lineSpacing(3).fixedSize(
        horizontal: false, vertical: true)
    }
  }
  func row<Actions: View>(
    _ icon: String, _ title: String, _ text: String, @ViewBuilder actions: () -> Actions
  ) -> some View {
    HStack(alignment: .top, spacing: 14) {
      Image(systemName: icon).font(.system(size: 19)).foregroundStyle(copper).frame(
        width: 23, height: 24)
      VStack(alignment: .leading, spacing: 5) {
        Text(title).font(.headline)
        Text(text).foregroundStyle(.secondary).lineSpacing(2).fixedSize(
          horizontal: false, vertical: true)
        actions()
      }.frame(maxWidth: .infinity, alignment: .leading)
    }.padding(15).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
  }
  var protect: some View {
    VStack(alignment: .leading, spacing: 15) {
      if model.installed {
        heading(
          "Your Mac filter",
          "A setup record is present. Check the connection to confirm filtering works.")
        Button("Check protection") { model.perform(.check) }.buttonStyle(CopperButton())
        row(
          "globe", "AdGuard Home",
          "Open the local dashboard with username admin and the separate password you chose."
        ) {
          Link("Open dashboard", destination: URL(string: "http://127.0.0.1:3480")!)
        }
        Button("Review apps & email") { model.page = .apps }
      } else if model.tested && !model.conflict {
        heading(
          "Keep the filter on?",
          "This changes Wi-Fi for everyone on this Mac, across networks. macOS will ask for administrator approval."
        )
        row(
          "lock", "Create a dashboard password",
          "Save it for AdGuard Home. Use 14–64 printable English keyboard characters. Choose a different password from your Mac login."
        ) {
          SecureField("New password", text: $model.password).focused($field)
          SecureField("Repeat password", text: $model.again)
          if !model.again.isEmpty && model.again != model.password {
            Text("The two entries must match.").foregroundStyle(copper)
          } else if !model.password.isEmpty && !Engine.validPassword(model.password) {
            Text(
              "Use 14–64 characters, including only letters A–Z or a–z, numbers, spaces and standard punctuation."
            ).foregroundStyle(copper)
          }
        }
        Text(
          "Only for personal Macs with automatic Wi-Fi. Skip if you use a VPN, a work profile or another filter. If sites stop loading, use Recovery."
        ).fixedSize(horizontal: false, vertical: true)
        HStack {
          Button("Install protection") { model.confirm = .install }.buttonStyle(CopperButton())
            .disabled(!Engine.validPassword(model.password) || model.password != model.again)
          Button("Stop here") {
            model.password = ""
            model.again = ""
            model.tested = false
            model.notice = "Nothing installed."
          }
        }
      } else {
        heading(
          "Block more trackers.",
          "Try the filter before changing Wi-Fi. The test stops automatically and leaves your settings alone."
        )
        row(
          "shield", "AdGuard Home + HaGeZi PRO++",
          "Checks website names on this Mac against a list of known trackers. Some sites may break. Some ads will still appear."
        ) {}
        row(
          "lock.shield", "Encrypted lookups",
          "Cloudflare can see the website names it looks up. The test contacts GitHub, the list provider and Cloudflare. No browsing history goes to Aagam."
        ) {}
        if model.conflict {
          Text(
            "Another filter is installed. You can try the temporary test. We won’t replace your setup."
          ).foregroundStyle(copper).fixedSize(horizontal: false, vertical: true)
        }
        HStack {
          Button("Run temporary test") { model.perform(.preview) }.buttonStyle(CopperButton())
          Button("Just review apps") { model.page = .apps }
        }
        Text(
          "Preview for personal Macs. Avoid managed devices, VPNs and shared networks with special settings."
        ).font(.callout).foregroundStyle(.secondary)
      }
    }
  }
  var apps: some View {
    VStack(alignment: .leading, spacing: 12) {
      heading(
        "Choose what to add.",
        "Each step is optional. Keep your existing apps and review any access requests.")
      row(
        "network", "Apple firewall", "Limit incoming connections. Turning it on can affect sharing."
      ) {
        Button("Turn on firewall…") { model.confirm = .firewall }
      }
      row(
        "arrow.up.right.circle", "LuLu",
        "Get alerts when apps go online. Open LuLu and approve its extension and network filter only if you want them. Skip if you use another network filter."
      ) {
        if fm.fileExists(atPath: "/Applications/LuLu.app") {
          Button("Open LuLu") {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/LuLu.app"))
          }
        } else {
          Button("Install LuLu…") { model.confirm = .lulu }
        }
      }
      row(
        "globe", "Chrome and uBlock Origin Lite",
        "In Chrome, block third-party cookies and keep Safe Browsing on. Review the extension by Raymond Hill. Use Basic and limit site access before browsing. Allow Optimal only on individual sites you trust."
      ) {
        if fm.fileExists(atPath: "/Applications/Google Chrome.app") {
          Button("Open extension in Chrome") {
            NSWorkspace.shared.open(
              [
                URL(
                  string:
                    "https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh"
                )!
              ], withApplicationAt: URL(fileURLWithPath: "/Applications/Google Chrome.app"),
              configuration: .init())
          }
        } else {
          Button("Install Chrome…") { model.confirm = .chrome }
        }
        Link("Chrome terms", destination: URL(string: "https://www.google.com/chrome/terms/")!)
      }
      row(
        "envelope", "Spark Classic",
        "In Settings → General → Privacy, turn off Load Remote Images. Loading a picture or following a link can still reveal activity."
      ) {}
    }
  }
  var recovery: some View {
    VStack(alignment: .leading, spacing: 15) {
      heading(
        "Restore your connection.",
        "Removing this filter restores automatic Wi-Fi lookups. Optional apps and firewall settings stay as they are."
      )
      if model.installed {
        Button("Remove Mac filter…") { model.confirm = .remove }.buttonStyle(CopperButton())
      } else {
        Text("No filter installed by this setup was found.").foregroundStyle(copper)
      }
      row(
        "wifi.exclamationmark", "If websites won’t open",
        "Only if this setup added both entries, go to System Settings → Wi-Fi → Details → DNS. Remove 127.0.0.1 and ::1, click OK and apply. Leave any other entries alone. Then remove the filter here."
      ) {}
      row(
        "arrow.uturn.backward", "Other changes",
        "Use LuLu’s uninstaller. Review Firewall under System Settings → Network. Remove the Chrome extension in Manage Extensions. Reverse email settings in Spark."
      ) {}
      Button("Open offline guide") {
        if let url = Bundle.main.url(forResource: "guide", withExtension: "html") {
          NSWorkspace.shared.open(url)
        }
      }
    }
  }
  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 8) {
          Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 42, height: 42)
          Text("Aagam").font(.system(size: 22, weight: .bold)).tracking(-0.8)
        }.padding(.bottom, 12)
        ForEach(Page.allCases, id: \.self) { p in
          Button {
            model.page = p
          } label: {
            Label(p.rawValue, systemImage: p.symbol).font(.system(size: 14, weight: .medium))
              .frame(maxWidth: .infinity, alignment: .leading).padding(11).contentShape(Rectangle())
              .background(
                model.page == p ? Color.white.opacity(0.12) : .clear,
                in: RoundedRectangle(cornerRadius: 9))
          }.buttonStyle(.plain).foregroundStyle(model.page == p ? copper : .white)
        }
        Spacer()
        Text("MAC PRIVACY   /   0.2.0").font(
          .system(size: 10, weight: .semibold, design: .monospaced)
        ).foregroundStyle(.secondary)
        Link("Help and test results ↗", destination: URL(string: "https://aagam.dev/mac-privacy")!)
          .font(.callout)
      }.padding(19).frame(width: 203).background(ink)
      VStack(alignment: .leading, spacing: 0) {
        ScrollView {
          Group {
            switch model.page {
            case .protect: protect
            case .apps: apps
            case .recovery: recovery
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading).padding(28)
        }.id(model.page)
        if let busy = model.busy {
          HStack {
            ProgressView().controlSize(.small)
            Text(busy.label)
          }.padding(20)
        } else if !model.notice.isEmpty {
          HStack(alignment: .top) {
            Image(systemName: model.failure ? "exclamationmark.triangle" : "info.circle")
              .foregroundStyle(copper)
            Text(model.notice).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            Spacer()
            Button {
              model.notice = ""
            } label: {
              Image(systemName: "xmark")
            }.buttonStyle(.plain).accessibilityLabel("Dismiss")
          }.padding(16).background(.black.opacity(0.2))
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }.frame(minWidth: 765, minHeight: 590).preferredColorScheme(.dark).tint(copper)
      .disabled(model.busy != nil)
      .onChange(of: phase) { _, new in if new == .active { model.refresh() } }
      .onChange(of: model.page) { _, _ in
        model.password = ""
        model.again = ""
      }
      .alert(
        "Confirm this change",
        isPresented: Binding(
          get: { model.confirm != nil }, set: { if !$0 { model.confirm = nil } }),
        presenting: model.confirm
      ) { action in
        Button("Cancel", role: .cancel) {}
        Button("Continue") { model.perform(action) }
      } message: { action in
        switch action {
        case .install:
          Text(
            "Install AdGuard Home as a background service and switch this Mac’s Wi-Fi to the local filter? Cloudflare handles permitted lookups. Keep this app for recovery."
          )
        case .remove:
          Text(
            "Restore automatic Wi-Fi and remove the Mac Privacy background service? A protected backup will remain."
          )
        case .firewall:
          Text(
            "Enable Apple’s incoming firewall with its existing rules? Check any sharing services afterward."
          )
        case .chrome:
          Text(
            "Download Google Chrome from Google and verify its publisher before copying it into Applications? Review Google’s terms before continuing."
          )
        case .lulu:
          Text(
            "Download LuLu from Objective-See and verify it before copying it into Applications? Open it afterward to approve its network filter."
          )
        default: Text("Review your choices.")
        }
      }
  }
}
@main struct PrivacyApp: App {
  init() {
    if CommandLine.arguments.contains("--self-test") {
      do {
        try Smoke.run(live: CommandLine.arguments.contains("--test-network"))
        exit(0)
      } catch {
        print(error.localizedDescription)
        exit(1)
      }
    }
  }
  var body: some Scene {
    Window("Aagam Mac Privacy", id: "privacy") { MainScreen() }.defaultSize(width: 810, height: 640)
  }
}
