// prof.so: where the main thread of a program spends its time. Loaded with LD_PRELOAD into a
// lab's shell. Notes the stack every millisecond of the thread's own processor time, and on
// SIGUSR2 writes the samples to $RUN/prof.txt: "ms-since-start  frame<frame<frame...".
#define _GNU_SOURCE
#include <dlfcn.h>
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>
enum { DEEP = 48, MOST = 120000 };
static void *frames[MOST][DEEP]; static unsigned char deep[MOST]; static double at[MOST]; static volatile int n;
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static void sample(int s) { (void)s; if (n >= MOST) n = 0; int i = n; deep[i] = backtrace(frames[i], DEEP); at[i] = now(); n = i + 1; }
static void dump(int s) {
  (void)s; char path[512]; snprintf(path, sizeof path, "%s/prof.txt", getenv("RUN") ? getenv("RUN") : "/tmp");
  int count = n; FILE *f = fopen(path, "w"); if (!f) return;
  for (int i = 0; i < count; i++) {
    fprintf(f, "%.1f ", at[i]);
    for (int k = 3; k < deep[i]; k++) {
      Dl_info d; if (!dladdr(frames[i][k], &d)) { fputs("?<", f); continue; }
      const char *lib = d.dli_fname ? strrchr(d.dli_fname, '/') : 0;
      if (d.dli_sname) fprintf(f, "%s<", d.dli_sname); else fprintf(f, "[%s+%lx]<", lib ? lib + 1 : "?", (unsigned long)((char *)frames[i][k] - (char *)d.dli_fbase));
    }
    fputc('\n', f);
  }
  fclose(f); n = 0;
}
__attribute__((constructor)) static void start(void) {
  char name[64] = ""; FILE *f = fopen("/proc/self/comm", "r"); if (f) { fgets(name, sizeof name, f); fclose(f); }
  if (strncmp(name, "quickshell", 10)) return;
  void *warm[4]; backtrace(warm, 4);
  struct sigaction a = { .sa_handler = sample, .sa_flags = SA_RESTART }; sigaction(SIGPROF, &a, 0);
  struct sigaction b = { .sa_handler = dump, .sa_flags = SA_RESTART }; sigaction(SIGUSR2, &b, 0);
  struct sigevent e = { .sigev_notify = SIGEV_THREAD_ID, .sigev_signo = SIGPROF }; e._sigev_un._tid = syscall(SYS_gettid);
  timer_t t; if (timer_create(CLOCK_THREAD_CPUTIME_ID, &e, &t)) return;
  struct itimerspec every = { { 0, 1000000 }, { 0, 1000000 } }; timer_settime(t, 0, &every, 0);
}
