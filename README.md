# Geneser Nix Config

## Install

```
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount ./hosts/X/disks.nix
```

```
sudo nixos-install --no-root-password --flake "$HOME/dotfiles#$TARGET_HOST"
```

### First install on a new device (sops secrets)

NixOS secrets are decrypted with the host SSH key at
`/persist/etc/ssh/ssh_host_ed25519_key`, so the new host must be enrolled in
`.sops.yaml` before the first boot.

On the new device, after partitioning with disko, pre-generate the host key
directly on the mounted persistent partition:

```
sudo install -d -m 755 /mnt/persist/etc/ssh
sudo ssh-keygen -t ed25519 -N "" -C athena -f /mnt/persist/etc/ssh/ssh_host_ed25519_key

sudo cat /mnt/persist/etc/ssh/ssh_host_ed25519_key.pub | nix shell nixpkgs#ssh-to-age -c ssh-to-age
```

On an existing machine that has a sops age key (for example
`~/.config/sops/age/keys.txt`):

1. Add the printed `age1...` recipient as `&athena` under `hosts:` in `.sops.yaml`.
2. Add `- *athena` to the creation rule(s) for the secrets it needs, at minimum
   `system/secrets.ya?ml`.
3. Rekey the affected files:

```
nix develop
sops updatekeys system/secrets.yaml
# if you also updated the services rule:
sops updatekeys system/services/secrets.yaml
```

Commit and pull those changes on the new device, then run the install command:

```
sudo nixos-install --no-root-password --flake "$HOME/dotfiles#athena"
```

On first boot, `/persist` provides the existing host key, `sshd-keygen` leaves
it alone, and `sops-nix` can decrypt the secrets (including the `password`
secret for the `nixos` user). The Home Manager key generated at
`/home/nixos/.config/sops/age/keys.txt` is separate and is not used for system
secrets.

## Update

```
nix develop
```

### Update system

```
nh os switch
```

### Update Home

```
nh home switch
```

### Deploy to remote server

```
deploy .#NAME --hostname 10.0.0.X --ssh-user nixos --skip-checks
```

## Recover

```
sudo cryptsetup open /dev/sdX2 cryptroot

sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode mount /tmp/disk-config.nix

sudo nixos-install --no-root-password --flake "$HOME/dotfiles#$TARGET_HOST"


sudo mkdir -p /mnt/{dev,proc,sys,boot}
sudo mount -o bind /dev /mnt/dev
sudo mount -o bind /proc /mnt/proc
sudo mount -o bind /sys /mnt/sys
sudo chroot /mnt /nix/var/nix/profiles/system/activate
sudo chroot /mnt /run/current-system/sw/bin/bash

sudo mount /dev/vda1 /mnt/boot
sudo cryptsetup open /dev/vda3 cryptroot
sudo mount /dev/mapper/cryptroot /mnt/

sudo nixos-enter


```

### Build Raspberry pi

```
nix build .#sd-aarch64Configurations.tunnelboy
```

### CS2

```
-vulkan -window -w 1280 -h 960
```
