// A keyboard and a mouse for the lab. Listens on a socket; each connection sends
// lines, gets the time each was carried out, and is closed at the end.
//   key logo+d | down logo | up logo | type hello | move X Y [ms] | click [right]
//   press | release | scroll 1 | sleep 200
//   mark X Y W H      remember what that part of the screen looks like
//   watch 400         for so many ms, each new frame of that part: "ms since the last key or click, how far from the mark (0-255)"
#define _GNU_SOURCE
#include <linux/input-event-codes.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>
#include "pointer.h"
#include "keyboard.h"
#include "screencopy.h"

static struct wl_display *display; static struct wl_seat *seat;
static struct zwlr_virtual_pointer_manager_v1 *pointers; static struct zwp_virtual_keyboard_manager_v1 *keyboards;
static struct zwlr_virtual_pointer_v1 *mouse; static struct zwp_virtual_keyboard_v1 *keys;
static struct xkb_keymap *map; static struct xkb_state *state;
static int W, H; static double X, Y;
static struct zwlr_screencopy_manager_v1 *cameras; static struct wl_output *output; static struct wl_shm *shm; static double acted;

static void add(void *d, struct wl_registry *r, uint32_t name, const char *i, uint32_t v) {
  if (!strcmp(i, "wl_seat")) seat = wl_registry_bind(r, name, &wl_seat_interface, 1);
  if (!strcmp(i, "zwlr_virtual_pointer_manager_v1")) pointers = wl_registry_bind(r, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
  if (!strcmp(i, "zwlr_screencopy_manager_v1")) cameras = wl_registry_bind(r, name, &zwlr_screencopy_manager_v1_interface, 2);
  if (!output && !strcmp(i, "wl_output")) output = wl_registry_bind(r, name, &wl_output_interface, 1);
  if (!strcmp(i, "wl_shm")) shm = wl_registry_bind(r, name, &wl_shm_interface, 1);
  if (!strcmp(i, "zwp_virtual_keyboard_manager_v1")) keyboards = wl_registry_bind(r, name, &zwp_virtual_keyboard_manager_v1_interface, 1);
}
static void gone(void *d, struct wl_registry *r, uint32_t name) {}
static const struct wl_registry_listener listener = {add, gone};

static uint32_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000 + t.tv_nsec / 1000000; }
static void nap(int ms) { wl_display_flush(display); usleep(ms * 1000); }
static void sync_modifiers(void) {
  zwp_virtual_keyboard_v1_modifiers(keys, xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED), 0, xkb_state_serialize_mods(state, XKB_STATE_MODS_LOCKED), 0);
}
static void code(xkb_keycode_t c, int down) {
  zwp_virtual_keyboard_v1_key(keys, now(), c - 8, down);
  xkb_state_update_key(state, c, down ? XKB_KEY_DOWN : XKB_KEY_UP); sync_modifiers(); wl_display_flush(display);
}
static int find(xkb_keysym_t want, xkb_keycode_t *c, int *shift) {
  for (*shift = 0; *shift < 2; ++*shift)
    for (*c = xkb_keymap_min_keycode(map); *c <= xkb_keymap_max_keycode(map); ++*c) {
      const xkb_keysym_t *syms; int n = xkb_keymap_key_get_syms_by_level(map, *c, 0, *shift, &syms);
      if (n == 1 && syms[0] == want) return 1;
    }
  return 0;
}
static xkb_keycode_t named(const char *n) {
  const char *alias = !strcmp(n, "logo") ? "Super_L" : !strcmp(n, "shift") ? "Shift_L" : !strcmp(n, "ctrl") ? "Control_L" : !strcmp(n, "alt") ? "Alt_L" : n;
  xkb_keycode_t c; int s; if (find(xkb_keysym_from_name(alias, XKB_KEYSYM_CASE_INSENSITIVE), &c, &s)) return c;
  fprintf(stderr, "no key %s\n", n); return 0;
}
static void chord(char *text) {
  xkb_keycode_t held[8]; int n = 0;
  for (char *part = strtok(text, "+"); part && n < 8; part = strtok(NULL, "+")) if ((held[n] = named(part))) code(held[n++], 1);
  nap(2); while (n--) code(held[n], 0);
}
static void type(const char *text) {
  xkb_keycode_t shift = named("shift");
  for (; *text; text++) { xkb_keycode_t c; int s; if (!find(xkb_utf32_to_keysym((unsigned char)*text), &c, &s)) continue; if (s) code(shift, 1); code(c, 1); nap(6); code(c, 0); if (s) code(shift, 0); nap(14); }
}
static void to(double x, double y) { X = x; Y = y; zwlr_virtual_pointer_v1_motion_absolute(mouse, now(), x * 8, y * 8, W * 8, H * 8); zwlr_virtual_pointer_v1_frame(mouse); wl_display_flush(display); }
static void button(int which, int down) { zwlr_virtual_pointer_v1_button(mouse, now(), which, down); zwlr_virtual_pointer_v1_frame(mouse); wl_display_flush(display); }

static double exact(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static int part[4]; static uint8_t *before, *seen; static struct wl_buffer *film; static uint32_t row, rows; static int state_; // 0 waiting, 1 have size, 2 ready, 3 failed
static void on_buffer(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t format, uint32_t w, uint32_t h, uint32_t stride) {
  if (!film) {
    size_t size = stride * h; int fd = memfd_create("film", 0); if (ftruncate(fd, size)) return;
    seen = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0); struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    film = wl_shm_pool_create_buffer(pool, 0, w, h, stride, format); wl_shm_pool_destroy(pool); close(fd); before = malloc(size); row = stride; rows = h;
  }
  state_ = 1;
}
static void on_flags(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t v) {}
static void on_ready(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t a, uint32_t b, uint32_t c) { state_ = 2; }
static void on_failed(void *d, struct zwlr_screencopy_frame_v1 *f) { state_ = 3; }
static void on_damage(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t x, uint32_t y, uint32_t w, uint32_t h) {}
static const struct zwlr_screencopy_frame_v1_listener camera = {.buffer = on_buffer, .flags = on_flags, .ready = on_ready, .failed = on_failed, .damage = on_damage};
static int shoot(int wait, double until) {
  state_ = 0; struct zwlr_screencopy_frame_v1 *f = zwlr_screencopy_manager_v1_capture_output_region(cameras, 0, output, part[0], part[1], part[2], part[3]);
  zwlr_screencopy_frame_v1_add_listener(f, &camera, NULL); wl_display_roundtrip(display);
  if (state_ == 1) { if (wait) zwlr_screencopy_frame_v1_copy_with_damage(f, film); else zwlr_screencopy_frame_v1_copy(f, film); }
  while (state_ < 2 && exact() < until) {
    wl_display_flush(display); if (wl_display_prepare_read(display)) { wl_display_dispatch_pending(display); continue; }
    struct pollfd p = {wl_display_get_fd(display), POLLIN, 0}; if (poll(&p, 1, 4) > 0) wl_display_read_events(display); else wl_display_cancel_read(display);
    wl_display_dispatch_pending(display);
  }
  int ok = state_ == 2; zwlr_screencopy_frame_v1_destroy(f); wl_display_flush(display); return ok;
}
static double apart(void) { double sum = 0; for (uint32_t i = 0; i < row * rows; i++) if (i % 4 != 3) sum += abs(seen[i] - before[i]); return sum / (row * rows * 0.75); }

static void run(char *line, int out) {
  char word[16] = ""; int at = 0; sscanf(line, "%15s %n", word, &at); char *rest = line + at;
  if (!strcmp(word, "key") || !strcmp(word, "click") || !strcmp(word, "scroll") || !strcmp(word, "press")) acted = exact();
  if (!strcmp(word, "mark")) {
    if (film) { wl_buffer_destroy(film); film = NULL; free(before); }
    if (sscanf(rest, "%d %d %d %d", part, part + 1, part + 2, part + 3) == 4 && shoot(0, exact() + 500)) memcpy(before, seen, row * rows);
  } else if (!strcmp(word, "watch")) {
    double end = exact() + atoi(rest); while (exact() < end) if (shoot(1, end)) dprintf(out, "@ %.1f %.2f\n", exact() - acted, apart());
  } else if (!strcmp(word, "key")) chord(rest);
  else if (!strcmp(word, "down")) code(named(rest), 1);
  else if (!strcmp(word, "up")) code(named(rest), 0);
  else if (!strcmp(word, "type")) type(rest);
  else if (!strcmp(word, "sleep")) nap(atoi(rest));
  else if (!strcmp(word, "press")) button(BTN_LEFT, 1);
  else if (!strcmp(word, "release")) button(BTN_LEFT, 0);
  else if (!strcmp(word, "click")) { int b = !strcmp(rest, "right") ? BTN_RIGHT : !strcmp(rest, "middle") ? BTN_MIDDLE : BTN_LEFT; button(b, 1); nap(30); button(b, 0); }
  else if (!strcmp(word, "scroll")) { int n = atoi(rest); zwlr_virtual_pointer_v1_axis_source(mouse, 0); zwlr_virtual_pointer_v1_axis_discrete(mouse, now(), 0, wl_fixed_from_int(15 * n), n); zwlr_virtual_pointer_v1_frame(mouse); wl_display_flush(display); }
  else if (!strcmp(word, "move")) {
    double x = X, y = Y; int ms = 0; sscanf(rest, "%lf %lf %d", &x, &y, &ms); double fx = X, fy = Y; int steps = ms / 7;
    for (int i = 1; i <= steps; i++) { to(fx + (x - fx) * i / steps, fy + (y - fy) * i / steps); nap(7); }
    to(x, y);
  } else fprintf(stderr, "what is %s\n", line);
}

int main(int argc, char **argv) {
  signal(SIGPIPE, SIG_IGN);
  if (argc < 3 || sscanf(argv[2], "%dx%d", &W, &H) != 2) return 1;
  display = wl_display_connect(NULL); if (!display) return 2;
  struct wl_registry *registry = wl_display_get_registry(display);
  wl_registry_add_listener(registry, &listener, NULL); wl_display_roundtrip(display);
  if (!seat || !pointers || !keyboards) return 3;
  struct xkb_rule_names names = {.rules = "evdev", .model = "pc105", .layout = "us"};
  map = xkb_keymap_new_from_names(xkb_context_new(0), &names, 0); state = xkb_state_new(map);
  char *text = xkb_keymap_get_as_string(map, XKB_KEYMAP_FORMAT_TEXT_V1); size_t size = strlen(text) + 1;
  int fd = memfd_create("keymap", 0); if (write(fd, text, size) != (ssize_t)size) return 4;
  mouse = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(pointers, seat);
  keys = zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboards, seat);
  zwp_virtual_keyboard_v1_keymap(keys, 1, fd, size); to(W / 2, H * 0.8); wl_display_roundtrip(display);

  struct sockaddr_un address = {.sun_family = AF_UNIX}; snprintf(address.sun_path, sizeof address.sun_path, "%s", argv[1]); unlink(argv[1]);
  int server = socket(AF_UNIX, SOCK_STREAM, 0); if (bind(server, (void *)&address, sizeof address) || listen(server, 4)) return 5;
  for (int client; (client = accept(server, NULL, NULL)) >= 0;) {
    FILE *in = fdopen(client, "r+"); char *line = NULL; size_t room = 0; ssize_t n;
    while ((n = getline(&line, &room, in)) > 0) {
      if (line[n - 1] == '\n') line[n - 1] = 0;
      struct timespec t; clock_gettime(CLOCK_REALTIME, &t); struct tm *l = localtime(&t.tv_sec);
      dprintf(client, "%02d:%02d:%02d.%03ld\n", l->tm_hour, l->tm_min, l->tm_sec, t.tv_nsec / 1000000);
      run(line, client); wl_display_roundtrip(display);
      if (wl_display_get_error(display)) return 6;
    }
    free(line); fclose(in);
  }
}
