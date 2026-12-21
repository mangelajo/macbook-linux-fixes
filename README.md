# macbook-linux-fixes

GPU switching and suspend fixes for 2013–2015 MacBook Pros running Linux.
Tested on a MacBookPro11,5 (mid-2015 15", Iris Pro + Radeon R9 M370X, BCM43602
WiFi) with Fedora 44, kernel 7.3 and KDE Plasma 6.8. The MacBookPro11,3
(Iris Pro + GT 750M) should work for the GPU parts but is untested.

The full story, with diagrams: https://ajo.es/2026/12/running-a-2015-macbook-pro-on-the-intel-gpu-in-linux/

## What's in it

| Part | What it does |
|---|---|
| `gpu-switch` | Picks the Intel or discrete GPU for the **next boot** by writing the `gpu-power-prefs` EFI variable. From [0xbb/gpu-switch](https://github.com/0xbb/gpu-switch) (MIT). |
| `dgpu-off.service` | When the Intel GPU drives the screen, powers off the discrete GPU through vga_switcheroo. |
| `macbook-sleep-fixes` | systemd sleep hook, see below. Only acts on Apple hardware. |
| GPU Mode widget | KDE Plasma 6 tray icon: shows the active GPU, picks the next-boot GPU (asks for your password through polkit), offers a restart. |

### The sleep hook

Before suspend it unloads `brcmfmac` (WiFi) and `btusb` (Bluetooth) and takes
CPU cores 1–N offline; after resume it restores only what was active before.
It works around three bugs:

- **BCM43602 WiFi hangs after resume.** The firmware stops answering
  (`brcmf_msgbuf_query_dcmd: Timeout on response for query command`), and then
  every later suspend aborts (`brcmf_pcie_pm_enter_D3: Timeout`, error -5).
  With the lid closed, logind retries all night and drains the battery.
- **Bluetooth stalls the wake-up** for ~2.5 s
  (`hci0: Opcode 0x0c01 failed: -110`).
- **20+ second wake-ups.** Bringing CPU cores back inside the resume path
  (`thaw_secondary_cpus`) takes ~3 s per core on these Macs; doing it on a
  running system takes ~70 ms. Reported on MacBookPro8,1, 11,1, 11,2, 11,3
  and 11,5 ([Fedora discussion](https://discussion.fedoraproject.org/t/disabling-cpu-before-suspend-and-enabling-it-after-wake-up/81890)).

Measured on the 11,5: kernel resume to a running system went from 22–28 s to 0.6 s.

## Requirements

- Booted in EFI mode.
- Kernel 6.11 or newer. Older kernels don't tell the firmware they're macOS,
  and the firmware then powers off the Intel GPU.
- No `nomodeset` on the kernel command line. Remove it with
  `sudo grubby --update-kernel=ALL --remove-args=nomodeset`.

## Install

Fedora:

```
sudo dnf copr enable mangelajo/macbook-linux-fixes
sudo dnf install macbook-linux-fixes macbook-linux-fixes-plasma
```

Then pick the GPU in the widget (or run `sudo gpu-switch --integrated`) and reboot.

Other distributions: clone the repo and run `./install.sh` as your normal user
(`--no-plasma` to skip the widget). `./uninstall.sh` removes it.

## Don't switch GPUs from GRUB

Older guides for 2011 MacBooks switch the display mux from GRUB with `outb`
commands. On these Retina models the gmux is a newer "indexed" chip that
ignores those writes, and translating them to the indexed protocol switches the
panel before the boot framebuffer is ready: you get a black screen, and with an
encrypted disk an invisible LUKS prompt. Let the firmware pick the GPU instead.

## Recovering from a black screen

With an encrypted disk, try typing your LUKS passphrase blind first. Otherwise
hold Cmd+Option+P+R at power-on to reset the NVRAM: that clears
`gpu-power-prefs` and the Mac boots on the discrete GPU again. Then hold Option
at power-on to pick your Linux disk.

If the screen goes dead later in the boot (after the LUKS prompt), boot once
without the service that powers off the discrete GPU: at the GRUB menu press
`e`, add `systemd.mask=dgpu-off.service` to the end of the `linux` line and
press Ctrl+X. Then please open an issue with the output of
`journalctl -k -b -1`. Versions before 1.1.1 could do this: they powered the
card off while its driver was still loading.

## Known limitations

- Switching GPUs always needs a reboot; the firmware reads the setting at power-on.
- Powering the discrete GPU back on without rebooting doesn't work (radeon hangs
  re-initialising it), so the widget doesn't offer it.
- `gpu-power-prefs` can't be read back from Linux (`Invalid argument`), so the
  widget remembers your last choice in `/var/lib/gpu-mode/next-boot`.
- The sleep hook is a workaround, not a fix. Testing tip: plain
  `rtcwake -m mem` skips systemd's sleep hooks; use `sudo rtcwake -m no -s 30`
  and then `systemctl suspend`.

## License

MIT, see `LICENSE`. `src/bin/gpu-switch` is under its own MIT license, see
`LICENSE.gpu-switch`.
