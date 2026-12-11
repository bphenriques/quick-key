pragma Singleton

import QtQuick
import Quickshell

// Run with sh -c, its arguments as $1, $2... so none is parsed by the shell.
Singleton {
  id: root

  // A trailing newline (a multi-line Nix string) would leave the arguments a command of their own, and no text would run the first: that fails, as `false`.
  function line(shell, ...args) {
    const script = (shell ?? "").replace(/\s+$/, "");
    return script ? ["sh", "-c", script + args.map((_, i) => ' "$' + (i + 1) + '"').join(""), "sh", ...args] : ["false"];
  }

  function run(shell, ...args) {
    if (shell) Quickshell.execDetached(line(shell, ...args));
  }
}
