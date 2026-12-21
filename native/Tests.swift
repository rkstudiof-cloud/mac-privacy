import Foundation

// No administrator prompts. This exercises the same command generation and shell with fixtures only.
enum Smoke {
  static func run(live: Bool) throws {
    let key = UUID().uuidString
    precondition(!Engine.validPassword("short") && !Engine.validPassword(key + "\n"))
    precondition(!Engine.validPassword(String(repeating: "x", count: 65)))
    for action in [Action.check, .preview, .install, .remove, .firewall, .lulu, .chrome] {
      let code = try Engine.script(action, password: key)
      precondition(!code.contains(key))
      _ = try Engine.process("/bin/bash", ["-p", "-n", "-c", code])
      if action == .install {
        // Exercise the full-size AppleScript transport without requesting any rights.
        let setup = String(code.components(separatedBy: "[[ \"$EUID\"")[0])
        let rest = code.components(separatedBy: "fetch_resolver\n").last!
        let fixture =
          setup + "\nscratch\n" + rest.components(separatedBy: "network_ready")[0] + "\necho OK\n"
        let transport = String(decoding: Engine.approval(fixture), as: UTF8.self)
          .replacingOccurrences(of: " with administrator privileges", with: "")
        let output = try Engine.process("/usr/bin/osascript", ["-"], stdin: Data(transport.utf8))
        guard output == "OK" else { throw Issue("Transport failed") }
      }
    }
    print(
      "PASS verified bundled setup, all command paths, password validation and unprivileged transport"
    )
    if live { print(try Engine.run(.preview)) }
  }
}
