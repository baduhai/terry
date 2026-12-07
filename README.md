# terry

Mobile NixOS configuration for the Xiaomi POCO X3 Pro (vayu).

## Layout

| Path | Purpose |
|---|---|
| `flake.nix` | inputs, native kernel, system and image outputs |
| `configuration.nix` | imports the modules below |
| `modules/users.nix` | login user, zsh, aliases, sudo |
| `modules/network.nix` | hostname, NetworkManager, SSH, Tailscale |
| `modules/kiosk.nix` | cage/foot/btop, panel wake, power button, touchscreen |
| `modules/boot.nix` | boot image staging/flashing, stage-1 decoupling |
| `modules/nix.nix` | daemon settings, GC, registry, docs |
| `modules/secrets.nix` | agenix identities and secrets |
| `modules/hermes.nix` | Hermes agent service |
| `device/` | device definition, firmware, kernel config and patches |
| `secrets/` | encrypted secrets |

## Build

Everything is built natively on the device (aarch64):

```sh
nix build .#boot      # boot.img
nix build .#rootfs    # system.img
nix build .#default   # boot.img + system.img + flash script
```

## Flash

```sh
fastboot flash boot boot.img
fastboot flash userdata system.img
```

## Deploy

```sh
sudo nixos-rebuild boot --flake /etc/nixos#xiaomi-vayu
sudo cp -L "$(nix build --no-link --print-out-paths .#boot)" \
  /var/lib/boot-image/boot.img          # boot-image-sync flashes it
sudo systemctl reboot
```

Wi-Fi comes up through the modem DSP: `tqftpserv` and `rmtfs` serve the
firmware, `modem-start` boots MPSS, and `ath10k_snoc` then creates `wld0`.
