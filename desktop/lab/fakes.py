#!/usr/bin/python3
"""Stand-ins for services the lab must not touch, on a bus of the lab's own.

  fakes.py player              an MPRIS player on the session bus
  fakes.py network <address>   a NetworkManager with a radio and six networks

Every call that would change something is written to $RUN/calls.log.
"""
import os
import sys
import time

from gi.repository import Gio, GLib

loop = GLib.MainLoop()
V = GLib.Variant


def note(text):
    with open(os.environ["RUN"] + "/calls.log", "a") as log:
        log.write(text + "\n")


class Thing:
    """One object: {interface: ({property: Variant}, {method: function(args) -> Variant|None}, {signal: signature})}"""

    def __init__(self, bus, path, faces):
        self.bus, self.path, self.faces, self.ids = bus, path, faces, []
        for name, (props, methods, signals) in faces.items():
            xml = f'<node><interface name="{name}">'
            xml += "".join(f'<property name="{p}" type="{v.get_type_string()}" access="readwrite"/>' for p, v in props.items())
            for method, (takes, gives, _) in methods.items():
                xml += f'<method name="{method}">' + "".join(f'<arg type="{t}" direction="in"/>' for t in takes) + "".join(f'<arg type="{t}" direction="out"/>' for t in gives) + "</method>"
            xml += "".join(f'<signal name="{s}">' + "".join(f'<arg type="{t}"/>' for t in types) + "</signal>" for s, types in signals.items()) + "</interface></node>"
            info = Gio.DBusNodeInfo.new_for_xml(xml).interfaces[0]
            self.ids.append(bus.register_object(path, info, self.call, self.get, self.set))

    def call(self, bus, sender, path, face, method, args, invocation):
        answer = self.faces[face][1][method][2](*args.unpack())
        invocation.return_value(answer if isinstance(answer, V) else V("()", ()))

    def get(self, bus, sender, path, face, name):
        return self.faces[face][0][name]

    def set(self, bus, sender, path, face, name, value):
        note(f"set {name} {value.unpack()}")
        self.put(face, **{name: value})
        if hasattr(self, "changed"):
            self.changed(name, value.unpack())
        return True

    def put(self, face, **props):
        self.faces[face][0].update(props)
        self.bus.emit_signal(None, self.path, "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", (face, props, [])))

    def emit(self, face, signal, value):
        self.bus.emit_signal(None, self.path, face, signal, value)

    def gone(self):
        for one in self.ids:
            self.bus.unregister_object(one)


def player():
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    face = "org.mpris.MediaPlayer2.Player"
    songs = [("Weightless", "Marconi Union", 485), ("A very long song title that goes on for longer than any card could ever show it", "Someone & The Somebodies", 200), ("", "", 0)]
    at = {"song": 0, "since": time.monotonic(), "from": 63.0}

    def data():
        title, artist, seconds = songs[at["song"]]
        return V("a{sv}", {"mpris:trackid": V("o", f"/lab/{at['song']}"), "xesam:title": V("s", title), "xesam:artist": V("as", [artist]),
                           "mpris:length": V("x", seconds * 1000000), "mpris:artUrl": V("s", "file://" + os.environ["RUN"] + "/cover.png")})

    def position():
        return at["from"] + (time.monotonic() - at["since"] if playing() else 0)

    def playing():
        return thing.faces[face][0]["PlaybackStatus"].unpack() == "Playing"

    def toggle():
        note("player PlayPause")
        at.update({"from": position(), "since": time.monotonic()})
        thing.put(face, PlaybackStatus=V("s", "Paused" if playing() else "Playing"))

    def skip(step):
        note(f"player {'Next' if step > 0 else 'Previous'}")
        at.update({"song": (at["song"] + step) % 2, "from": 0.0, "since": time.monotonic()})
        thing.put(face, Metadata=data())

    can = {name: V("b", True) for name in ("CanPlay", "CanPause", "CanGoNext", "CanGoPrevious", "CanSeek", "CanControl")}

    class Player(Thing):
        def get(self, bus, sender, path, name_, name):
            return V("x", int(position() * 1000000)) if name == "Position" else super().get(bus, sender, path, name_, name)

    thing = Player(bus, "/org/mpris/MediaPlayer2", {
        "org.mpris.MediaPlayer2": ({"Identity": V("s", "Lab player"), "DesktopEntry": V("s", "mpv"), "CanQuit": V("b", False), "CanRaise": V("b", False), "HasTrackList": V("b", False),
                                    "SupportedUriSchemes": V("as", []), "SupportedMimeTypes": V("as", [])}, {}, {}),
        face: ({"PlaybackStatus": V("s", "Playing"), "Metadata": data(), "Position": V("x", 0), "Rate": V("d", 1.0), "MinimumRate": V("d", 1.0), "MaximumRate": V("d", 1.0), "Volume": V("d", 1.0), **can},
               {"PlayPause": ([], [], toggle), "Play": ([], [], toggle), "Pause": ([], [], toggle), "Next": ([], [], lambda: skip(1)), "Previous": ([], [], lambda: skip(-1))}, {"Seeked": ["x"]})})
    Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2.labplayer", 0, None, None)
    loop.run()


def network(address):
    bus = Gio.DBusConnection.new_for_address_sync(address, Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION)
    root = "/org/freedesktop/NetworkManager"
    nm, dev, wifi, ap, act, conn = ("org.freedesktop.NetworkManager" + tail for tail in ("", ".Device", ".Device.Wireless", ".AccessPoint", ".Connection.Active", ".Settings.Connection"))
    PSK, SAE = 0x188, 0x488
    found = [("Studio 5G", 82, 5180, PSK, True), ("Studio", 61, 2437, PSK, True), ("Cafe Guest", 71, 2462, 0, False), ("Upstairs", 44, 5745, SAE, False), ("DIRECT-printer with a very long network name", 18, 2412, PSK, False), ("Office", 55, 6115, SAE, False)]
    O = lambda path: V("o", path)
    points, saved, state = {}, {}, {"active": None, "wanted": 0}

    def remember(i):
        ssid, where = found[i][0], f"{root}/Settings/{i + 1}"
        kept = {"connection": {"id": V("s", ssid), "uuid": V("s", f"00000000-0000-0000-0000-00000000000{i}"), "type": V("s", "802-11-wireless"), "autoconnect": V("b", True), "timestamp": V("t", 1000 + i)},
                "802-11-wireless": {"ssid": V("ay", ssid.encode()), "mode": V("s", "infrastructure")}, "802-11-wireless-security": {"key-mgmt": V("s", "wpa-psk")}}
        saved[where] = Thing(bus, where, {conn: ({"Unsaved": V("b", False), "Flags": V("u", 0), "Filename": V("s", "")},
            {"GetSettings": ([], ["a{sa{sv}}"], lambda: V("(a{sa{sv}})", (kept,)))}, {"Updated": [], "Removed": []})})
        return where

    for i, (ssid, strength, mhz, security, known) in enumerate(found):
        path = f"{root}/AccessPoint/{i + 1}"
        points[path] = Thing(bus, path, {ap: ({"Flags": V("u", 1 if security else 0), "WpaFlags": V("u", 0), "RsnFlags": V("u", security), "Ssid": V("ay", ssid.encode()), "Frequency": V("u", mhz),
            "HwAddress": V("s", f"02:00:00:00:00:{i:02x}"), "Mode": V("u", 2), "MaxBitrate": V("u", 540000), "Bandwidth": V("u", 80), "Strength": V("y", strength), "LastSeen": V("i", 100)}, {}, {})})
        if known:
            remember(i)

    def ssid_of(path):
        return bytes(points[path].faces[ap][0]["Ssid"].unpack()).decode()

    def activate(connection, device, point):
        note(f"network activate {ssid_of(point) if point in points else saved and connection}")
        state["wanted"] += 1
        turn, path = state["wanted"], f"{root}/ActiveConnection/{state['wanted']}"
        if point not in points:
            name = saved[connection] and [s for i, (s, *_) in enumerate(found) if connection.endswith(f"/{i + 1}")][0]
            point = next(p for p in points if ssid_of(p) == name)
        drop()
        active = Thing(bus, path, {act: ({"Connection": O(connection), "SpecificObject": O(point), "Id": V("s", ssid_of(point)), "Uuid": V("s", "0"), "Type": V("s", "802-11-wireless"), "Devices": V("ao", [radio.path]),
            "State": V("u", 1), "StateFlags": V("u", 0), "Default": V("b", True), "Default6": V("b", False), "Vpn": V("b", False), "Master": O("/")}, {}, {"StateChanged": ["u", "u"]})})
        state["active"] = active
        manager.put(nm, ActiveConnections=V("ao", [path]), PrimaryConnection=O(path))
        radio.put(dev, ActiveConnection=O(path), State=V("u", 50))
        radio.emit(dev, "StateChanged", V("(uuu)", (50, 30, 0)))

        def up():
            if turn == state["wanted"]:
                active.put(act, State=V("u", 2)); active.emit(act, "StateChanged", V("(uu)", (2, 1)))
                radio.put(wifi, ActiveAccessPoint=O(point)); radio.put(dev, State=V("u", 100)); radio.emit(dev, "StateChanged", V("(uuu)", (100, 50, 0)))
            return False
        GLib.timeout_add(int(os.environ.get("JOIN_MS", "1500")), up)
        return V("(o)", (path,))

    def drop():
        if state["active"]:
            state["active"].put(act, State=V("u", 4)); state["active"].emit(act, "StateChanged", V("(uu)", (4, 2)))
            state["active"].gone(); state["active"] = None
            manager.put(nm, ActiveConnections=V("ao", []), PrimaryConnection=O("/"))
            radio.put(wifi, ActiveAccessPoint=O("/")); radio.put(dev, ActiveConnection=O("/"), State=V("u", 30)); radio.emit(dev, "StateChanged", V("(uuu)", (30, 100, 0)))

    def disconnect(*_):
        note("network disconnect"); state["wanted"] += 1; drop()

    lists = lambda paths: V("(ao)", (list(paths),))
    radio = Thing(bus, f"{root}/Devices/3", {
        dev: ({"DeviceType": V("u", 2), "Interface": V("s", "wlan0"), "State": V("u", 30), "StateReason": V("(uu)", (30, 0)), "Managed": V("b", True), "Autoconnect": V("b", True), "ActiveConnection": O("/"), "Real": V("b", True),
               "AvailableConnections": V("ao", list(saved)), "HwAddress": V("s", "02:00:00:00:00:ff"), "InterfaceFlags": V("u", 65539), "Udi": V("s", ""), "Driver": V("s", "lab"), "Capabilities": V("u", 1)},
              {"Disconnect": ([], [], disconnect)}, {"StateChanged": ["u", "u", "u"]}),
        wifi: ({"Mode": V("u", 2), "LastScan": V("x", 1000), "ActiveAccessPoint": O("/"), "AccessPoints": V("ao", list(points)), "WirelessCapabilities": V("u", 0xfff), "Bitrate": V("u", 540000), "HwAddress": V("s", "02:00:00:00:00:ff"), "PermHwAddress": V("s", "02:00:00:00:00:ff")},
               {"GetAllAccessPoints": ([], ["ao"], lambda: lists(points)), "GetAccessPoints": ([], ["ao"], lambda: lists(points)), "RequestScan": (["a{sv}"], [], lambda options: note("network scan"))},
               {"AccessPointAdded": ["o"], "AccessPointRemoved": ["o"]})})
    manager = Thing(bus, root, {nm: ({"WirelessEnabled": V("b", True), "WirelessHardwareEnabled": V("b", True), "NetworkingEnabled": V("b", True), "Connectivity": V("u", 4), "ConnectivityCheckAvailable": V("b", True), "ConnectivityCheckEnabled": V("b", True),
        "ActiveConnections": V("ao", []), "PrimaryConnection": O("/"), "State": V("u", 70), "Version": V("s", "1.56.0"), "Devices": V("ao", [radio.path]), "AllDevices": V("ao", [radio.path]), "Metered": V("u", 4), "Startup": V("b", False)},
        {"GetDevices": ([], ["ao"], lambda: lists([radio.path])), "GetAllDevices": ([], ["ao"], lambda: lists([radio.path])), "CheckConnectivity": ([], ["u"], lambda: V("(u)", (4,))),
         "ActivateConnection": (["o", "o", "o"], ["o"], activate), "DeactivateConnection": (["o"], [], disconnect),
         "AddAndActivateConnection": (["a{sa{sv}}", "o", "o"], ["o", "o"], lambda settings, device, point: (note("network add"), V("(oo)", ("/", activate(next(iter(saved)), device, point).unpack()[0])))[1]),
         "AddAndActivateConnection2": (["a{sa{sv}}", "o", "o", "a{sv}"], ["o", "o", "a{sv}"], lambda settings, device, point, options: (note("network add"), V("(ooa{sv})", ("/", activate(next(iter(saved)), device, point).unpack()[0], {})))[1])},
        {"DeviceAdded": ["o"], "DeviceRemoved": ["o"], "StateChanged": ["u"]})})
    settings = Thing(bus, f"{root}/Settings", {"org.freedesktop.NetworkManager.Settings": ({"Connections": V("ao", list(saved)), "Hostname": V("s", "lab"), "CanModify": V("b", True)},
        {"ListConnections": ([], ["ao"], lambda: lists(saved))}, {"NewConnection": ["o"], "ConnectionRemoved": ["o"]})})
    assert settings
    # a file the tests can use to change things: "strength <n> <percent>", "radio on|off", "leave <n>"
    tell = os.environ["RUN"] + "/network.tell"
    open(tell, "w").close()

    def listen():
        words = open(tell).read().split()
        if words:
            open(tell, "w").close()
            if words[0] == "strength":
                points[f"{root}/AccessPoint/{words[1]}"].put(ap, Strength=V("y", int(words[2])))
            elif words[0] == "radio":
                on = words[1] == "on"
                drop() if not on else None
                manager.put(nm, WirelessEnabled=V("b", on))
            elif words[0] == "join":
                name = " ".join(words[1:])
                where = remember(next(i for i, one in enumerate(found) if one[0] == name))
                settings.put("org.freedesktop.NetworkManager.Settings", Connections=V("ao", list(saved)))
                settings.emit("org.freedesktop.NetworkManager.Settings", "NewConnection", V("(o)", (where,)))
                radio.put(dev, AvailableConnections=V("ao", list(saved)))
                activate(where, radio.path, next(p for p in points if ssid_of(p) == name))
            elif words[0] == "leave":
                path = f"{root}/AccessPoint/{words[1]}"
                radio.emit(wifi, "AccessPointRemoved", V("(o)", (path,))); points.pop(path).gone()
        return True
    GLib.timeout_add(100, listen)
    Gio.bus_own_name_on_connection(bus, "org.freedesktop.NetworkManager", 0, None, None)
    activate(next(iter(saved)), radio.path, next(iter(points)))
    loop.run()


{"player": player, "network": network}[sys.argv[1]](*sys.argv[2:])
