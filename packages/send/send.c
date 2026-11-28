// Sends its arguments to quick-key's socket as one line (`menu toggle`) and prints the answer; for compositor bindings, as it starts in a millisecond.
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
  struct sockaddr_un addr = {.sun_family = AF_UNIX};
  int needed = snprintf(addr.sun_path, sizeof addr.sun_path, "%s/quick-key-%s.sock", dir && *dir ? dir : "/tmp", display && *display ? display : "wayland-0");
  if (needed < 0 || (size_t)needed >= sizeof addr.sun_path) {
    fprintf(stderr, "quick-key-send: the socket's path is too long for a Unix socket\n");
    return 2;
  }

  char line[4096] = "";
  size_t length = 0;
  for (int i = 1; i < argc; i++) {
    int wrote = snprintf(line + length, sizeof line - length, "%s%s", i > 1 ? " " : "", argv[i]);
    if (wrote < 0 || (size_t)wrote >= sizeof line - length - 1) {
      fprintf(stderr, "quick-key-send: the line is too long\n");
      return 2;
    }
    length += wrote;
  }
  line[length++] = '\n';

  int fd = socket(AF_UNIX, SOCK_STREAM, 0);
  if (fd < 0 || connect(fd, (struct sockaddr *)&addr, sizeof addr) < 0) {
    fprintf(stderr, "quick-key-send: no quick-key listens on %s\n", addr.sun_path);
    return 1;
  }
  if (write(fd, line, length) != (ssize_t)length) {
    perror("quick-key-send");
    return 1;
  }

  // The shell answers and closes; a shell that never does is given up on.
  struct timeval timeout = {.tv_sec = 5};
  setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof timeout);
  char answer[65536];
  size_t got = 0;
  ssize_t n;
  while (got < sizeof answer - 1 && (n = read(fd, answer + got, sizeof answer - 1 - got)) > 0) got += n;
  answer[got] = '\0';
  close(fd);
  if (n < 0) {
    fprintf(stderr, "quick-key-send: no answer from %s\n", addr.sun_path);
    return 1;
  }
  if (strncmp(answer, "error:", 6) == 0) {
    fprintf(stderr, "quick-key-send: %s", answer + 7);
    return 1;
  }
  if (got > 1) fputs(answer, stdout);
  return 0;
}
