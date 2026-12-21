#!/usr/bin/env python3
"""Read the HID LampArray attributes of the AOC Light FX controller (read-only)."""
import struct, usb.core, usb.util

IFACE = 1
d = usb.core.find(idVendor=0x05F6, idProduct=0xAC37)
reattach = False
if d.is_kernel_driver_active(IFACE):
    d.detach_kernel_driver(IFACE)
    reattach = True
usb.util.claim_interface(d, IFACE)


def get_feature(rid, length):
    return bytes(d.ctrl_transfer(0xA1, 0x01, 0x0300 | rid, IFACE, length, timeout=1000))


def set_feature(rid, payload):
    d.ctrl_transfer(0x21, 0x09, 0x0300 | rid, IFACE, bytes([rid]) + bytes(payload), timeout=1000)


try:
    r = get_feature(1, 23)
    count, w, h, depth, kind, minint = struct.unpack("<H5I", r[1:23])
    print(f"lamps={count} box={w}x{h}x{depth} um kind={kind} min_update={minint} us")
    for lamp in range(count):
        set_feature(2, struct.pack("<H", lamp))          # which lamp to describe
        a = get_feature(3, 1 + 2 + 20 + 6)
        lid, x, y, z, lat, purpose = struct.unpack("<H5I", a[1:23])
        rl, gl, bl, il, prog, inp = a[23:29]
        print(f"lamp {lid:2}: pos=({x},{y},{z}) latency={lat}us purpose={purpose} "
              f"levels R{rl} G{gl} B{bl} I{il} programmable={prog}")
finally:
    usb.util.release_interface(d, IFACE)
    if reattach:
        d.attach_kernel_driver(IFACE)
