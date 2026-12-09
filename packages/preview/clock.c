// Preloaded, starts this process's wall clock at $PREVIEW_EPOCH. libfaketime deadlocks against Quickshell's jemalloc;
// this reads the clock by syscall, so nothing allocates or looks a symbol up inside it.
#define _GNU_SOURCE
#include <stdlib.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <time.h>
#include <unistd.h>

static time_t offset;
static int ready;

static int real(clockid_t id, struct timespec *ts) { return syscall(SYS_clock_gettime, id, ts); }

static void shift(clockid_t id, struct timespec *ts) {
  if (id != CLOCK_REALTIME && id != CLOCK_REALTIME_COARSE) return;
  if (!ready) {
    const char *epoch = getenv("PREVIEW_EPOCH");
    offset = epoch ? atoll(epoch) - ts->tv_sec : 0;
    ready = 1;
  }
  ts->tv_sec += offset;
}

int clock_gettime(clockid_t id, struct timespec *ts) {
  int status = real(id, ts);
  if (status == 0) shift(id, ts);
  return status;
}

int gettimeofday(struct timeval *tv, void *tz) {
  (void)tz;
  struct timespec ts;
  clock_gettime(CLOCK_REALTIME, &ts);
  tv->tv_sec = ts.tv_sec;
  tv->tv_usec = ts.tv_nsec / 1000;
  return 0;
}

time_t time(time_t *t) {
  struct timespec ts;
  clock_gettime(CLOCK_REALTIME, &ts);
  if (t) *t = ts.tv_sec;
  return ts.tv_sec;
}
