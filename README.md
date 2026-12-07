# Kext Viewer — v0.1 Beta

Target: Intel macOS Sonoma 14 or later; local, menu-bar-only AppKit utility.

## Build and launch

Extract the ZIP to a new folder of your choice. Open Terminal in the extracted `KextViewer-v0.1-source` folder and run:

```sh
/bin/bash build.sh
```

Requires Apple's macOS Swift compiler (Xcode or Command Line Tools already installed). The script creates a **new** `build.XXXXXXXX` folder inside the source folder, compiles an Intel app bundle and signs it ad hoc for local testing. It prints the resulting path. Open that app in Finder. No administrator access, installation into Applications, startup item, system modification or reboot is required. No existing app is overwritten. The script does not install tools if they are missing.

## Use

- Click the menu-bar floppy disk icon for the short bundle-identifier suffix and loaded version.
- Hold Option while clicking for the UUID reported by kmutil, when available.
- Click an entry to copy its full identifier and version (plus UUID in advanced view).
- Toggle Apple-prefix entries, refresh, copy the displayed list, or quit.
- The filter is based on the `com.apple.` identifier prefix, not signing identity. Short names are inferred from the identifier, not read from a kext bundle; full identifiers are available in tooltips and clipboard output.

## macOS Signing and Distribution Testing
Kext Viewer is ad hoc signed and is not notarized by Apple. macOS may display a security warning when the application is downloaded. Sentinel was used during local distribution testing. It is not bundled with Kext Viewer, is not part of its source code, and is not a runtime dependency. Local operation was verified with Gatekeeper and System Integrity Protection (SIP) enabled.

## Design boundaries

The only runtime subprocess is `/usr/bin/kmutil showloaded`, run directly without a shell when the user clicks or refreshes. The app reads its output, discards addresses and other unused fields, and displays results. It never accesses EFI, configuration files, kernel memory directly, or kext files. No networking code, telemetry, privileged helpers, launch agents, background polling, or persistent data storage. Clipboard writes occur only on explicit copy actions. The app stays in the menu bar until Quit; it does not automatically launch at login. SIP changes are not part of the design.

## Verification status

- Parser compiled and synthetic fixture tests passed using Swift on Linux.
- Swift source syntax parsed successfully on Linux.
- The original Kext Monitor build was reported working on Intel Sonoma and Sequoia with SIP enabled. This renamed source revision with the floppy disk icon still needs native macOS build and runtime verification. If kmutil itself hangs, the current one-shot worker waits for it; a timeout can be added if necessary after initial testing. The menu is opened after the query completes.
- The parser reports unrecognized numeric rows and does not fabricate missing UUIDs. It is based on the standard documented output format, not a private API.

Optional parser tests on macOS, from the extracted directory (creates a new temporary test folder):

```sh
TESTDIR=$(mktemp -d)
/usr/bin/xcrun swiftc KextParser.swift ParserTests.swift -o "$TESTDIR/parser-test" && "$TESTDIR/parser-test"
```

## Initial acceptance checks

1. Open app: icon appears; no Dock icon.
2. Click: third-party-prefix rows show versions, matching `kmutil showloaded`.
3. Option-click: UUIDs match the same command's reported UUIDs.
4. Show Apple-prefix entries: list expands; hide again to restore default view.
5. Copy a row and list: correct values only; no addresses.
6. Quit: icon disappears; no automatic relaunch.

References: Apple's AppKit NSStatusItem documentation and the kmutil(8) manual.
