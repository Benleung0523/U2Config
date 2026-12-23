# U2Config — 8BitDo Ultimate 2 Wireless configurator for macOS

A small native macOS app (SwiftUI) and command-line tool that write settings into the
**8BitDo Ultimate 2 Wireless** controller's onboard profiles: button remapping (including the
PR/PL back paddles and L4/R4), stick dead zones, trigger ranges and rumble strength.

原生 macOS 小工具,把設定直接寫進 8BitDo Ultimate 2 Wireless 手掣的三個設定檔:按鍵映射(包括 PR/PL
背鍵和 L4/R4)、搖桿死區、扳機範圍、震動強度。介面是繁體中文。

> **Not affiliated with 8BitDo.** "8BitDo" and "Ultimate 2" are trademarks of their owner.
> This writes to your controller's flash. Use it at your own risk and keep a backup.

## Status

Early and lightly tested. On one controller (firmware 1.10, through its 2.4G receiver, macOS 27,
Apple silicon) these have been checked on real hardware:

- reading the firmware version, battery level and the whole config record
- an identity write (same bytes written back), commit to flash and read-back

A write that actually changes settings has so far only been exercised against the in-memory fake
controller in the self-test. The app backs up the controller's config before every write and
verifies each write by reading it back.

## What it does

- Three profiles: create (with the official app's defaults), rename, disable, re-enable
- Button remapping for all 22 buttons, including PR / PL / L4 / R4
- Sticks: inner dead zone, outer range, invert axes, swap sticks, swap left stick and d-pad
- Triggers: start and full-press points, swap triggers, trigger rumble
- Rumble strength per motor
- Backup to a file and restore; automatic backup before each write in
  `~/Library/Application Support/U2Config/backups/`

- Built-in controller manual (Traditional Chinese, searchable): power and pairing, turbo, the extra
  buttons, lighting, profiles, battery, calibration, trigger modes, FAQ. The text lives in
  `manual/manual.json`; run `python3 manual/embed.py` after editing it. Labelled drawings of the
  front, top and back (`manual/diagrams.py`) show where each button, switch and light is; the front
  outline comes from MiguelSanzBr/8bitdo-ultimate2-linux (MIT), the other two are rough sketches. Most of it follows 8BitDo's
  printed manual and FAQ; the "advanced" chapter comes from the Linux project's notes and is
  marked as unofficial in the app.

Not implemented: macros, gyro, LED colours and themes, firmware updates. Those bytes are left
exactly as they are on the controller.

## Limitations

- **USB cable or 2.4G receiver only.** The controller has no configuration channel over Bluetooth.
- Only the Ultimate 2 Wireless (config record of 1592 bytes) is supported.
- The interface is in Traditional Chinese only.

## Build

Requires macOS 13 or later and the Swift toolchain (Xcode or the Command Line Tools).

```bash
./build-app.sh          # builds build/Ultimate 2 設定.app and build/u2ctl
swift build && .build/debug/u2selftest Fixtures     # self-test, no controller needed
```

The app is ad-hoc signed and not notarized, so build it yourself rather than passing the bundle around.

## Command line

```
u2ctl list                    list 8BitDo HID interfaces
u2ctl info                    firmware, battery, profile summary (read-only)
u2ctl backup <file>           save the controller's config to a file (read-only)
u2ctl show <file>             show what a backup contains
u2ctl restore <file> --yes    write a backup to the controller
```

## How it works

The controller exposes a vendor HID collection (usage page `0xFF7A`) with 64-byte reports:
requests on output report `0x81`, answers on input report `0x02`. The config record travels in
45-byte chunks and is then committed to flash. `Sources/U2Core` holds the protocol, the record
layout and the IOKit HID transport; it has no UI dependencies.

## Credits

The protocol and the record layout come from
[MiguelSanzBr/8bitdo-ultimate2-linux](https://github.com/MiguelSanzBr/8bitdo-ultimate2-linux) (MIT),
which reverse-engineered them for interoperability and documents them in its `docs/PROTOCOL.md`.
This project is an independent Swift reimplementation of that description. The test fixtures in
`Fixtures/` are taken from that project and from its Rust port
[lemonxah/8bitdo](https://github.com/lemonxah/8bitdo) (MIT); see `Fixtures/README.md`.

## License

[MIT](LICENSE)
