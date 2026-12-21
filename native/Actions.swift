import CryptoKit
import Foundation

enum Action: String {
  case preview, check, install, remove, firewall, lulu, chrome
  var admin: Bool { self == .install || self == .remove || self == .firewall }
  var label: String {
    switch self {
    case .preview: return "Checking AdGuard Home, the block list and sample sites…"
    case .check: return "Checking the Mac’s Wi-Fi filter…"
    case .install: return "Installing the filter and verifying your connection…"
    case .remove: return "Restoring automatic Wi-Fi and removing the filter…"
    case .firewall: return "Turning on the built-in firewall…"
    case .lulu, .chrome: return "Checking the publisher and installing the app…"
    }
  }
}

struct Issue: LocalizedError {
  let message: String
  init(_ text: String) { message = text }
  var errorDescription: String? { message }
}

enum Engine {
  static let pin = "cecf03146bc19a28f7eff6a8ab823688c12a3d693fad135e62a964abe6471b0f"
  static let env = ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "LC_ALL": "C"]
  static func process(_ path: String, _ args: [String], stdin: Data? = nil) throws -> String {
    let task = Process()
    let output = Pipe()
    let input = Pipe()
    task.executableURL = URL(fileURLWithPath: path)
    task.currentDirectoryURL = URL(fileURLWithPath: "/")
    task.arguments = args
    task.environment = env
    task.standardInput = input
    task.standardOutput = output
    task.standardError = output
    try task.run()
    if let data = stdin { try input.fileHandleForWriting.write(contentsOf: data) }
    try input.fileHandleForWriting.close()
    let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    task.waitUntilExit()
    guard task.terminationStatus == 0 else {
      if text.contains("(-128)") || text.contains("User canceled") {
        throw Issue("Approval cancelled.")
      }
      if text.contains("Existing installation") || text.contains("existing resolver") {
        throw Issue(
          "Another filter or an existing installation was found. Keep your current settings and check the filter first."
        )
      }
      let message =
        text.components(separatedBy: "\n").last(where: {
          $0.contains("Stopped.") || $0.contains("CHECK ")
        }) ?? String(text.suffix(360))
      throw Issue(
        message.isEmpty
          ? "The operation stopped. Check your connection." : String(message.prefix(460)))
    }
    return text
  }
  static func verifiedSource() throws -> String {
    guard let url = Bundle.main.url(forResource: "setup", withExtension: "sh") else {
      throw Issue("Setup file missing.")
    }
    let bytes = try Data(contentsOf: url)
    guard SHA256.hash(data: bytes).map({ String(format: "%02x", $0) }).joined() == pin else {
      throw Issue("The setup file has changed. Download a fresh copy.")
    }
    return bytes.base64EncodedString()
  }
  static func validPassword(_ value: String) -> Bool {
    (14...64).contains(value.utf8.count) && value.utf8.allSatisfy { $0 >= 32 && $0 <= 126 }
  }
  static func hash(_ password: String) throws -> String {
    guard validPassword(password) else { throw Issue("Use 14–64 English keyboard characters.") }
    let result = try process(
      "/usr/sbin/htpasswd", ["-niB", "-C", "12", "admin"], stdin: Data((password + "\n").utf8))
    let hash = String(result.dropFirst(6))
    guard result.hasPrefix("admin:"),
      hash.range(of: #"^\$2[ayb]\$12\$[A-Za-z0-9./]{53}$"#, options: .regularExpression) != nil
    else { throw Issue("Couldn’t secure the dashboard password.") }
    return hash
  }
  // Only fixed operations, the pinned bytes and validated bcrypt output cross the approval boundary.
  static func script(_ action: Action, password: String = "") throws -> String {
    let source = try verifiedSource()
    var code = """
      set -euo pipefail
      umask 077
      cd /
      source /dev/stdin <<< "$(printf '%s' '\(source)' | /usr/bin/base64 -D)"
      choose_build
      trap cleanup EXIT
      trap 'exit 130' INT TERM HUP

      """
    switch action {
    case .preview: code += "route_policy encrypted ''; preview"
    case .check: code += "health_report"
    case .install:
      let digest = try hash(password)
      code += """
        [[ "$EUID" == 0 ]] || fail 'Administrator approval required.'
        personal_mac
        unused
        id=$(primary_id)
        ns=$(current_server)
        network_ready "$id" "$ns"
        route_policy encrypted ''
        fetch_resolver
        SELF="$WORK/setup.sh"
        printf '%s' '\(source)' | /usr/bin/base64 -D > "$SELF"
        verify "$SELF" '\(pin)'
        check_hash '\(digest)'
        network_ready "$id" "$ns"
        unused
        commit_install "$id" "$WORK" '\(digest)' "$ns"
        """
    case .remove:
      code +=
        "own || fail 'No matching installation.'; retire || fail 'Wi-Fi or service files changed. Existing settings preserved. Check recovery instructions.'"
    case .firewall:
      code += """
        personal_mac
        "$FW" --setglobalstate on
        "$FW" --getglobalstate | grep -i 'firewall is enabled'
        """
    case .chrome, .lulu:
      code += "personal_mac\nask() { return 0; }\n"
      if action == .chrome {
        code +=
          "offer_app 'Google Chrome' 'https://dl.google.com/chrome/mac/universal/stable/GGRO/googlechrome.dmg' com.google.Chrome EQHXZ8M8AV ''"
      } else {
        code +=
          "offer_app LuLu 'https://github.com/objective-see/LuLu/releases/download/v4.6.0/LuLu_4.6.0.dmg' com.objective-see.lulu.app VBG97UB4TA dae17df4829c0974376cba7d4340a6d69f0d54ab02e7f763cac81ba3f735c6f9"
      }
    }
    return code
  }
  static func approval(_ code: String) -> Data {
    // No file supplied by a user or download is sourced by the privileged shell.
    let payload = Data(code.utf8).base64EncodedString()
    let command =
      "do shell script \"/bin/echo '\(payload)' | /usr/bin/base64 -D | /usr/bin/env -i PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C /bin/bash -p -s\" with administrator privileges"
    return Data(command.utf8)
  }
  static func run(_ action: Action, password: String = "") throws -> String {
    let code = try script(action, password: password)
    if action.admin {
      return try process("/usr/bin/osascript", ["-"], stdin: approval(code))
    }
    return try process("/bin/bash", ["-p", "-c", code])
  }
}
