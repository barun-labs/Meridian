// sway announces xdg_wm_base 5; the nested Hyprland insists on 6, which wlroots supports.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
void *wlr_xdg_shell_create(void *display, uint32_t version) {
  void *(*real)(void *, uint32_t) = dlsym(RTLD_NEXT, "wlr_xdg_shell_create");
  return real(display, version < 6 ? 6 : version);
}
