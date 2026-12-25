# English PDF guide — MacBookPro14,1

`MacBook-Pro-2017-CachyOS-Revival-Guide.pdf` is the English field guide for a
remote owner of a 2017 13-inch MacBook Pro without Touch Bar
(`MacBookPro14,1`). It covers:

- macOS preparation, backup, FileVault, EFI limits, and the dual-boot shrink
- downloading and verifying CachyOS, and writing the USB installer
- installation, Limine, btrfs, and the first boot
- Wi-Fi, Bluetooth, CS8409 audio, sleep, display, keyboard, fan, and battery
- Pantheon, EasySur, WhiteSur, Podium, apps, fonts, and HiDPI
- verification, troubleshooting, recovery, and a command cheat sheet

## Non-free policy

The PDF deliberately uses only software available from the CachyOS/Arch
repositories, the AUR, or public GitHub repositories. It does **not** include or
link to local-cache binaries, Apple firmware, Windows fonts, macOS wallpapers,
vendor app stores, game packs, or the project's prebuilt theme packages.
Appendix C explains each exclusion and the open alternative.

## Rebuild

WeasyPrint is the only build dependency beyond Python.

```bash
cd docs/guide-en
python3 -m venv .venv
.venv/bin/pip install weasyprint
PATH="$PWD/.venv/bin:$PATH" ./build.sh
```

The build concatenates `src/*.html` into `guide.html`, then writes:

```text
MacBook-Pro-2017-CachyOS-Revival-Guide.pdf
```

## Source layout

```text
docs/guide-en/
├── build.sh
├── style.css
├── assets/laptop.svg
├── src/00-head.html        cover + contents
├── src/01-front.html       front matter
├── src/02-ch1.html ...     chapters
├── src/14-appA.html ...    appendices
└── src/99-tail.html
```

The PDF is A4, with running headers, PDF bookmarks, clickable links, and
page-numbered contents.

## Updating

- CachyOS ISO name/checksum: chapter 3 and §1.6.
- Kernel/package versions: §1.6.
- GitHub project versions: §1.6 and the install snippets in chapter 8.
- If a link changes, update Appendix B and run a link check.

## License

MIT, matching the MacBook Revived project. CachyOS, Apple, MacBook, Broadcom,
Cirrus Logic, Pantheon, elementary, and other names are trademarks of their
respective owners.
