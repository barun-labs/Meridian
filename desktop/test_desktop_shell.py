"""Run with: python3 ~/.local/share/desktop-shell/test_desktop_shell.py
Works in temporary folders with a stand-in desktop; the real one is untouched."""
import copy
import importlib.machinery
import importlib.util
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.dont_write_bytecode = True
SCRIPT = os.environ.get("DESKTOP_SHELL", str(Path.home() / ".local/bin/desktop-shell"))
loader = importlib.machinery.SourceFileLoader("desktop_shell", SCRIPT)
spec = importlib.util.spec_from_loader("desktop_shell", loader)
ds = importlib.util.module_from_spec(spec)
sys.modules["desktop_shell"] = ds
loader.exec_module(ds)


def widgets(*names):
    return [{"id": name} for name in names]


def ids(config, section):
    return [entry["id"] for entry in config["bar"]["layout"][section]]


STOCK = {"version": 1, "bar": {"position": "top", "background": "none", "layout": {
    "left": widgets("menu", "spaces"), "center": [{"id": "clock", "format": "HH:mm"}],
    "right": widgets("tray", "audio", "network", "power")}},
    "dock": {"pinned": ["files", "browser"], "position": "bottom"}, "idle": {"lock": 300}, "plugins": []}
OMACALE = {"version": 1, "bar": {"id": "omacale.bar", "layout": {"right": widgets("network")}},
           "plugins": widgets("lun.osd"), "disabledPlugins": ["omarchy.osd"], "idle": {"lock": 900}}
RECIPE = {"desktopShell": "meridian", "omit": ["power"], "dock": {"visibility": "off"}, "bar": {"layout": {
    "left": ["@left", {"id": "m", "part": "a"}, {"id": "m", "part": "b"}], "right": [{"id": "m", "part": "pulse"}, "@right"]}}}


class Merge(unittest.TestCase):
    def setUp(self):
        self.mine, self.new = copy.deepcopy(STOCK), copy.deepcopy(STOCK)

    def merged(self):
        return ds.merge_config(STOCK, self.mine, self.new)

    def test_an_update_reaches_an_unedited_config(self):
        self.new["bar"]["layout"]["right"].insert(1, {"id": "camera"})
        self.new["bar"]["background"] = "glassy"
        self.assertEqual(self.merged(), self.new)

    def test_my_edits_survive_an_update(self):
        self.mine["bar"]["layout"]["center"][0]["format"] = "h:mm AP"
        self.mine["dock"]["position"] = "left"
        self.new["bar"]["layout"]["center"][0]["color"] = "accent"
        self.new["dock"]["pinned"].append("music")
        merged = self.merged()
        self.assertEqual(merged["bar"]["layout"]["center"], [{"id": "clock", "format": "h:mm AP", "color": "accent"}])
        self.assertEqual(merged["dock"], {"pinned": ["files", "browser", "music"], "position": "left"})

    def test_a_widget_i_removed_stays_gone_and_one_omarchy_drops_goes(self):
        self.mine["bar"]["layout"]["right"] = widgets("tray", "network", "power", "mine")
        self.new["bar"]["layout"]["right"] = widgets("tray", "camera", "audio", "network")
        self.assertEqual(ids(self.merged(), "right"), ["tray", "camera", "network", "mine"])

    def test_my_order_wins_and_new_widgets_keep_their_neighbour(self):
        self.mine["bar"]["layout"]["right"] = widgets("power", "network", "audio", "tray")
        self.new["bar"]["layout"]["right"] = widgets("tray", "audio", "camera", "network", "power")
        self.assertEqual(ids(self.merged(), "right"), ["power", "network", "audio", "camera", "tray"])

    def test_a_widget_moved_by_both_sides_appears_once_where_i_put_it(self):
        self.mine["bar"]["layout"]["right"] = widgets("tray", "audio", "network")
        self.mine["bar"]["layout"]["left"] = widgets("menu", "spaces", "power")
        self.new["bar"]["layout"]["right"] = widgets("tray", "audio", "network")
        self.new["bar"]["layout"]["center"] = [*STOCK["bar"]["layout"]["center"], {"id": "power"}]
        merged = self.merged()
        self.assertEqual((ids(merged, "left"), ids(merged, "center")), (["menu", "spaces", "power"], ["clock"]))

    def test_both_changing_one_value_keeps_mine(self):
        self.mine["idle"]["lock"], self.new["idle"]["lock"] = 60, 600
        self.assertEqual(self.merged()["idle"]["lock"], 60)

    def test_merging_twice_changes_nothing_more(self):
        self.mine["bar"]["layout"]["right"] = widgets("power", "tray")
        self.new["bar"]["layout"]["right"].append({"id": "camera"})
        once = self.merged()
        self.assertEqual(ds.merge_config(STOCK, once, self.new), once)

    def test_nothing_is_shared_with_the_inputs(self):
        self.new["dock"]["pinned"].append("music")
        self.merged()["dock"]["pinned"].append("oops")
        self.assertNotIn("oops", self.new["dock"]["pinned"])


class Recipe(unittest.TestCase):
    def test_omarchys_sections_are_filled_in(self):
        built = ds.build(STOCK, RECIPE)
        self.assertEqual(ids(built, "right"), ["m", "tray", "audio", "network"])
        self.assertEqual(ids(built, "left"), ["menu", "spaces", "m", "m"])
        self.assertEqual(ids(built, "center"), ["clock"])
        self.assertEqual(built["dock"], {**STOCK["dock"], "visibility": "off"})
        self.assertNotIn("omit", built)
        self.assertEqual(ds.identify(built), "meridian")

    def test_a_widget_left_out_of_its_section_can_be_put_in_another(self):
        recipe = copy.deepcopy(RECIPE)
        recipe["bar"]["layout"]["tray"] = widgets("power")
        built = ds.build(STOCK, recipe)
        self.assertEqual((ids(built, "right"), ids(built, "tray")), (["m", "tray", "audio", "network"], ["power"]))


class FakeDesktop:
    """Shows whatever shell.json says when it starts, unless told to break."""

    def __init__(self, store, name):
        self.store, self.on_screen, self.log = store, name, []
        self.refusal, self.broken, self.stuck, self.on_stop = "", set(), False, lambda: None

    def refuse(self):
        return self.refusal

    def stop(self):
        if self.stuck:
            raise ds.SwitchError("won't stop")
        self.on_stop()
        self.on_screen = None

    def start(self, name):
        shown = self.store.live()[1]
        self.on_screen = None if shown in self.broken else shown
        self.log.append(shown)
        return self.trouble(name)

    def trouble(self, name):
        return "" if self.on_screen == name else f"{self.on_screen} on screen"

    def leftovers(self, name):
        return []

    def leave_omacale(self):
        pass


class Switching(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.store = ds.Store(self.root / "config", self.root / "state", self.root / "omarchy")
        self.put(self.store.stock_path, STOCK)
        for plugin in ("omacale.bar", "lun.meridian"):
            self.put(self.store.plugins / plugin / "manifest.json", {})
        self.put(self.store.plugins / "lun.meridian/recipe.json", RECIPE)
        self.put(self.store.live_path, OMACALE)
        self.desktop = FakeDesktop(self.store, "omacale")
        self.said = []

    def put(self, path, config):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(config))

    def config(self):
        return json.loads(self.store.live_path.read_text())

    def go(self, target, **options):
        ds.switch(self.store, self.desktop, target, say=self.said.append, **options)

    def fails(self, target, words, **options):
        with self.assertRaises(ds.SwitchError) as raised:
            self.go(target, **options)
        self.assertIn(words, str(raised.exception))

    def test_every_shell_comes_back_byte_for_byte(self):
        seen = {"omacale": self.store.live_path.read_bytes()}
        for target in ("omarchy", "meridian", "omacale", "meridian", "omarchy", "omacale"):
            self.go(target)
            raw = self.store.live_path.read_bytes()
            self.assertEqual(seen.setdefault(target, raw), raw)
            self.assertEqual((self.desktop.on_screen, self.store.recorded()), (target, target))

    def test_first_visit_keeps_my_idle_times(self):
        self.go("omarchy")
        self.assertEqual(self.config(), {**STOCK, "idle": {"lock": 900}})

    def test_an_update_while_away_is_merged_and_reported(self):
        self.go("omarchy")
        edited = self.config()
        edited["dock"]["position"] = "left"
        self.put(self.store.live_path, edited)
        self.go("omacale")
        stock = copy.deepcopy(STOCK)
        stock["bar"]["layout"]["right"].append({"id": "camera"})
        self.put(self.store.stock_path, stock)
        self.go("omarchy")
        self.assertEqual(ids(self.config(), "right")[-1], "camera")
        self.assertEqual(self.config()["dock"]["position"], "left")
        self.assertIn("  + bar.layout.right › camera", self.said)
        self.go("meridian")
        self.assertEqual(ids(self.config(), "right"), ["m", "tray", "audio", "network", "camera"])

    def test_a_new_config_format_starts_from_the_shipped_one(self):
        self.go("omarchy")
        self.go("omacale")
        self.put(self.store.stock_path, {**STOCK, "version": 2, "bar": {"layout": {}, "new": True}})
        self.go("omarchy")
        self.assertEqual((self.config()["version"], self.config()["bar"]), (2, {"layout": {}, "new": True}))

    def test_a_bar_changed_by_something_else_is_put_right_and_never_saved(self):
        self.go("omarchy")
        good = self.store.live_path.read_bytes()
        self.go("omacale")
        half = copy.deepcopy(OMACALE)
        del half["bar"]["id"]
        self.put(self.store.live_path, half)
        self.desktop.on_screen = "omarchy"
        self.go("omarchy")
        self.assertEqual(self.store.live_path.read_bytes(), good)
        self.go("omacale")
        self.assertEqual(self.config(), OMACALE)
        self.go("omarchy")
        self.assertEqual(self.store.live_path.read_bytes(), good)
        self.assertEqual(len(list((self.root / "state/history").glob("*-mixed.json"))), 1)

    def test_a_shell_that_does_not_come_up_is_undone(self):
        self.go("omarchy")
        before = self.store.live_path.read_bytes()
        self.desktop.broken = {"omacale"}
        self.fails("omacale", "Omarchy is back")
        self.assertEqual((self.store.live_path.read_bytes(), self.desktop.on_screen, self.store.recorded()),
                         (before, "omarchy", "omarchy"))
        self.desktop.broken = set()
        self.go("omacale")
        self.assertEqual(self.config(), OMACALE)

    def test_undoing_leaves_a_half_config_marked_as_one(self):
        self.go("omarchy")
        self.go("omacale")
        self.put(self.store.live_path, {**OMACALE, "bar": {"layout": {}}})
        self.desktop.broken = {"meridian"}
        self.fails("meridian", "Omarchy is back")
        self.assertEqual(self.store.live()[1:], ("omarchy", False))

    def test_an_undone_switch_still_merges_the_update_next_time(self):
        self.go("omarchy")
        self.go("omacale")
        stock = copy.deepcopy(STOCK)
        stock["bar"]["layout"]["right"].append({"id": "camera"})
        self.put(self.store.stock_path, stock)
        self.desktop.broken = {"omarchy"}
        self.fails("omarchy", "Omacale is back")
        self.desktop.broken = set()
        self.go("omarchy")
        self.assertIn("camera", ids(self.config(), "right"))

    def test_nothing_changes_when_it_can_not_switch(self):
        before = self.store.live_path.read_bytes()
        self.desktop.refusal = "the session is locked"
        self.fails("omarchy", "locked")
        self.desktop.refusal, self.desktop.stuck = "", True
        self.fails("omarchy", "won't stop")
        (self.store.plugins / "lun.meridian/manifest.json").unlink()
        self.fails("meridian", "isn't installed")
        self.fails("omacale", "no shipped config", fresh=True)
        self.assertEqual(self.store.live_path.read_bytes(), before)
        self.assertEqual(self.desktop.on_screen, "omacale")

    def test_running_it_again_repairs_a_dead_shell(self):
        self.go("omarchy")
        self.desktop.on_screen = None
        self.go("omarchy")
        self.assertEqual((self.desktop.on_screen, self.said[-1]), ("omarchy", "Omarchy is back."))
        restarts = len(self.desktop.log)
        self.go("omarchy")
        self.assertEqual((len(self.desktop.log), self.said[-1]), (restarts, "Already on Omarchy."))

    def test_an_unreadable_shell_json_can_be_switched_away_from(self):
        self.store.live_path.write_text("{oops")
        self.go("omarchy")
        self.assertEqual(self.config()["bar"], STOCK["bar"])

    def test_a_broken_saved_config_falls_back_to_history(self):
        self.go("omarchy")
        (self.root / "state/omacale.json").write_text("{oops")
        self.go("omacale")
        self.assertEqual(self.config(), OMACALE)

    def test_fresh_drops_my_edits(self):
        self.go("omarchy")
        edited = self.config()
        edited["bar"]["position"] = "left"
        self.put(self.store.live_path, edited)
        self.go("omarchy", fresh=True)
        self.assertEqual(self.config()["bar"], STOCK["bar"])

    def test_changes_saved_as_the_shell_stops_are_kept(self):
        self.go("omarchy")
        late = {**self.config(), "late": True}
        self.desktop.on_stop = lambda: self.put(self.store.live_path, late)
        self.go("omacale")
        self.desktop.on_stop = lambda: None
        self.go("omarchy")
        self.assertTrue(self.config()["late"])

    def test_history_is_bounded(self):
        history = self.root / "state/history"
        for already, expected in ((0, 1), (3, 4), (8, 9), (15, 10)):
            for path in history.glob("*"):
                path.unlink()
            for number in range(already):
                self.put(history / f"20260101-0000{number:02}-omarchy.json", {"n": number})
            self.store.snapshot("omarchy", b"newest")
            left = sorted(history.iterdir())
            self.assertEqual((len(left), left[-1].read_bytes()), (expected, b"newest"))

    def test_check_names_what_an_update_broke(self):
        problems = ds.check(self.store, self.desktop, say=self.said.append)
        self.assertEqual(sum("no longer follows" in problem for problem in problems), 3)
        for name in ("bindings.lua", "looknfeel.lua", "shell_mode.lua"):
            path = self.store.hypr / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('require("hypr.shell_mode")')
        self.assertEqual(ds.check(self.store, self.desktop, say=self.said.append), [])
        (self.store.plugins / "lun.meridian/recipe.json").write_text('{"bar": {}}')
        self.assertIn("doesn't fit", ds.check(self.store, self.desktop, say=self.said.append)[0])


if __name__ == "__main__":
    unittest.main()
