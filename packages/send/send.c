// Sends its arguments to quick-key's socket as one line (`menu toggle`) and prints the answer; for compositor bindings, as it starts in a millisecond.
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include <unistd.h>

int main(int argc, char **argv) {
  if (argc < 3) {
    fprintf(stderr, "usage: quick-key-send <target> <call> [argument...], e.g. menu toggle\n");
    return 2;
  }
  const char *dir = getenv("XDG_RUNTIME_DIR"), *display = getenv("WAYLAND_DISPLAY");
  if (!dir || !*dir) {
    fprintf(stderr, "quick-key-send: XDG_RUNTIME_DIR is unset, so there is no socket to find\n");
    return 2;
  }
  struct sockaddr_un addr = {.sun_family = AF_UNIX};
  int needed = snprintf(addr.sun_path, sizeof addr.sun_path, "%s/quick-key-%s.sock", dir, display && *display ? display : "wayland-0");
  if (needed < 0 || (size_t)needed >= sizeof addr.sun_path) {
    fprintf(stderr, "quick-key-send: the socket's path is too long for a Unix socket\n");
    return 2;
  }

  // A hung shell is given up on: its full backlog would block connect, its silence read; a closed socket fails a write, never kills.
  struct timeval timeout = {.tv_sec = 5};
  signal(SIGPIPE, SIG_IGN);
  int fd = socket(AF_UNIX, SOCK_STREAM, 0);
  if (fd < 0) {
    perror("quick-key-send: socket");
    return 1;
  }
  setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof timeout);
  setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof timeout);
  if (connect(fd, (struct sockaddr *)&addr, sizeof addr) < 0) {
    fprintf(stderr, "quick-key-send: no quick-key listens on %s\n", addr.sun_path);
    return 1;
  }
  for (int i = 1; i < argc; i++) dprintf(fd, "%s%c", argv[i], i < argc - 1 ? ' ' : '\n');

  char answer[65536];
  size_t got = 0;
  ssize_t n;
  while (got < sizeof answer - 1 && (n = read(fd, answer + got, sizeof answer - 1 - got)) > 0) got += n;
  answer[got] = '\0';
  if (n < 0 || got == 0) {
    fprintf(stderr, "quick-key-send: no answer from %s\n", addr.sun_path);
    return 1;
  }
  if (strncmp(answer, "error: ", 7) == 0) {
    fprintf(stderr, "quick-key-send: %s", answer + 7);
    return 1;
  }
  if (got > 1) fputs(answer, stdout);
  return 0;
}
