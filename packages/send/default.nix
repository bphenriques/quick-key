# The socket's client, for compositor bindings: C, so it starts at once where `qs ipc` takes about 50 ms.
{ lib, writeCBin }:
(writeCBin "quick-key-send" (builtins.readFile ./send.c)).overrideAttrs {
  meta = {
    mainProgram = "quick-key-send";
    platforms = lib.platforms.linux;
  };
}
