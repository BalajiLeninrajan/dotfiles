# dotfiles

Cross-platform dotfiles managed with [chezmoi](https://www.chezmoi.io/).

## Platforms

Shared between macOS and Linux:

- Cava
- Ghostty
- Git, with the delta theme wired in
- Gitui, with Catppuccin Mocha and vim motions
- Kanata
- Neovim
- Zathura
- Zsh
- Vesktop/Vencord preferences

macOS only:

- Paneru
- SketchyBar, including the Paneru workspace plugins
- JankyBorders

Linux only:

- Niri, with waybar, mako, Walker, gtklock, swayidle and swaybg around it. See [Desktop](#desktop)
- qt5ct/qt6ct, and an `environment.d` entry for the session's variables
- The wallpaper (`~/.local/share/backgrounds/`)
- Flatpak apps, installed per user from Flathub by `run_onchange_after_install-flatpaks.sh`. It skips any app already installed, system-wide or per user
- GTK 3/4 settings
- T2 Macs only, gated on `/sys/module/apple_bce`: the libinput palm-rejection plugin, tiny-dfr Touch Bar config and resume unit, and the kanata resume unit
- Claude Code, Codex, Cursor, and Antigravity (`agy`) share one `~/.agents` tree; the per-tool paths are symlinks into it. agy reads `~/.agents/skills` on its own, so only its rules file is linked
- agy rewrites its `settings.json` itself, so chezmoi pins only the keys that match Claude Code (auto mode, vim input, fullscreen, Catppuccin Mocha) and leaves the rest alone
- Both Claude Code and agy report their resume command over OSC 7577 through the `osc7577` package, so `hc` brings a session back after a reboot. Claude uses its SessionStart hook; agy uses the plugin in `~/.gemini/config/plugins/osc7577`, which has no session-end event and so never sends a clear

UW student.cs login nodes, matched on a `.student.cs.uwaterloo.ca` FQDN:

- Shell and CLI config only: zsh, Neovim, git, gitui, bat, btop, delta, eza, yazi, and the agent trees
- Every desktop config is ignored, along with herdr, Vesktop, and Cursor
- `.bash_profile` hands interactive logins to zsh. The account's login shell is bash and chsh cannot change that against LDAP
- `.bashrc` is cut down to a PATH export. `ssh host command` sources it non-interactively, so output or key bindings there break scp and rsync
- Hadoop, Spark, and the dnf plugin drop out of `.zshrc`, since the `/opt` paths and the package manager they assume are not there
- The Claude Code SessionStart hook drops out of `settings.json`, because it drives the herdr status line

wintermute, a Linux desktop that also hosts agents over Tailscale, matched on hostname:

- The full Linux desktop config, same as any other Linux machine
- `herdr-server.service` starts the herdr-core server at boot, so herdr-app and `ssh wintermute hc connect` always have a core to attach to. Other machines skip it, since herdr-app and `hc` start the core on demand
- It's a dev box with no chat, mail, or calendar accounts. `niri-startup` exits without opening discordo, aerc, iamb, or ikhal, and the vdirsyncer and khal-notify timers are skipped
- Sunshine streams the desktop to Moonlight on the Tailscale address only

The prompt is the `simple` theme everywhere. In an ssh session it also puts the
hostname on the right, so a remote shell is obvious and, on student.cs, so is
which node the load balancer picked.

Platform selection is defined in `.chezmoiignore`.

## Bootstrap

```sh
chezmoi init BalajiLeninrajan/dotfiles
chezmoi apply
```

### student.cs

The login nodes share one NFS home, so this is done once for all of them.

```sh
chezmoi init BalajiLeninrajan/dotfiles
mkdir -p ~/.config/chezmoi
printf 'persistentState = "/run/user/%s/chezmoistate.boltdb"\n' "$(id -u)" \
    > ~/.config/chezmoi/chezmoi.toml
chezmoi apply
```

That config file is the one manual step and stays unmanaged. chezmoi keeps its
state in boltdb, which cannot lock across NFS: two login nodes running chezmoi
at the same time leave the file corrupt, and every later command then fails
with `invalid database`. Pointing it at `/run/user` keeps the state on the node
it was written from. The state only caches script hashes and applied-entry
hashes, so losing it at logout costs nothing.

`run_onchange_after_install-student-cli.sh.tmpl` installs what the box does not
ship: ripgrep, fd, bat, zoxide, and delta as static musl binaries under
`~/.local/bin`, oh-my-zsh with zsh-autosuggestions and zsh-syntax-highlighting,
and a rebuilt bat theme cache. Versions are pinned with the tarball checksum.
eza, fzf, Neovim, tmux, git, btop, go, rust, and uv are already on the machine.

### wintermute

Set the hostname to `wintermute` before the first apply, or chezmoi skips
`herdr-server.service`.

```sh
chezmoi init --apply BalajiLeninrajan/dotfiles
herdr integration install claude
herdr integration install antigravity-cli
loginctl enable-linger "$USER"
systemctl --user enable --now herdr-server.service
```

herdr writes `~/.claude/hooks/herdr-agent-state.sh` itself, so the
integration install is what makes the SessionStart hook in `settings.json`
work. The antigravity-cli integration writes both its script and
`~/.gemini/config/hooks.json`, so neither is tracked here. Linger starts
the user manager at boot, so the core runs without a login. The unit only runs `herdr-core server start`, which is a no-op when the
core is already up; herdr-core keeps the server in its own `hc-serve-*` unit,
so `hc server restart` and `hc update` work the same as anywhere else.

To use wintermute's desktop from another machine, Sunshine streams the niri
session to Moonlight. It sends input through `/dev/uinput`, so Super shortcuts
and the mouse behave like local hardware, which VNC never managed.
`~/.config/sunshine/sunshine.conf` binds the Tailscale address, so update it
if the node is ever re-added to the tailnet.

Fedora's Mesa leaves out H.264 and HEVC encoding, so swap in RPM Fusion's
build or Sunshine falls back to software encoding:

```sh
sudo dnf copr enable lizardbyte/stable
sudo dnf install "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm"
sudo dnf swap mesa-va-drivers mesa-va-drivers-freeworld
sudo dnf install Sunshine
systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service
```

Set the web UI login at `https://wintermute:47990`, then add `wintermute` in
Moonlight (`flatpak install flathub com.moonlight_stream.Moonlight`) and
enter the PIN it shows in the web UI's PIN tab. Before streaming, switch the
local kanata to the game layer (util + G) so only wintermute's kanata remaps
keys. Sunshine can only share a running session, so after a reboot someone
has to log in at the greeter first.

Kanata ships one layout for both platforms. `dot_config/kanata/config.kbd.tmpl` differs by OS in three places:

- Device filter. macOS includes `Apple Internal Keyboard / Trackpad` by name. Linux instead *excludes* `Apple Headset`, whose media buttons otherwise run through the layers. It has to be an exclude: on this hardware the keyboard and the trackpad report the same name, so an include list matches both, and an include list also replaces kanata's default keyboard-only detection rather than narrowing it (`linux-device-detect-mode keyboard-only` does not win it back). Kanata then grabs the trackpad exclusively and the pointer stops working. Excluding keeps default detection, which picks the keyboard and the touch bar function row and leaves the trackpad alone.
- Cmd+H swallow, which Linux drops so the compositor keeps Super+H.
- `linux-continue-if-no-devs-found`, so kanata waits rather than exits when the keyboard has not reappeared yet.

Home row mods are the same on both platforms: Cmd/Super on the ring finger (`s`/`l`), Alt on the middle finger (`d`/`k`). The `num` layer mirrors that one row up, on `w`/`e`.

### Kanata on Linux

The binary at `~/.local/bin/kanata` has to be `kanata_linux_cmd_allowed_x64` from the release's `linux-binaries-x64.zip`. Right Super runs `walkie start` on press and `walkie stop` on release ([walkie](https://github.com/BalajiLeninrajan/walkie), installed with its `install.sh`), because niri can't bind key releases, and the plain build refuses a config with `cmd` actions.

The daemon runs as a systemd **user** service, `.config/systemd/user/kanata.service`. It needs no root at runtime, given a udev rule granting the `input` group access to `/dev/uinput`:

```sh
sudo install -m 0644 -o root -g root \
  ~/.config/kanata/99-kanata.rules /etc/udev/rules.d/99-kanata.rules
sudo udevadm control --reload && sudo udevadm trigger --name-match=uinput
sudo usermod -aG input "$USER"   # log out and back in
systemctl --user enable --now kanata.service
```

On a T2 Mac, suspend tears down the keyboard and `apple-bce` recreates it under a new event number. Kanata releases its old devices and never picks up the new ones, staying alive but deaf, so it has to be restarted on resume. Sleep targets exist only in the system manager, so that hook cannot live in this repo's `~/.config` tree; install it from the copy kept alongside the kanata config:

```sh
sudo install -m 0644 -o root -g root \
  ~/.config/kanata/kanata-resume.service /etc/systemd/system/kanata-resume.service
sudo systemctl daemon-reload
sudo systemctl enable kanata-resume.service
```

Forced exit from any layer is `lctl+spc+esc`, in `defsrc` terms, i.e. before remapping.

### T2 Macs

`.chezmoiignore` skips the T2 files unless `/sys/module/apple_bce` or `/sys/module/t2bce_core` exists. One of them is loaded on any T2 Mac booting Linux, since that bridge driver carries the internal keyboard. Newer t2linux kernels ship `t2bce_core`.

Root-owned files are tracked as copies under `~/.config` and installed by hand. Nothing in this repo runs `sudo` for you.

#### Trackpad palm rejection

`.config/libinput/plugins/10-t2-palm.lua` is a libinput Lua plugin niri loads at startup. It holds each new touch briefly, rejects contacts by size relative to typing context, and re-creates the edge zones libinput compiles out for Apple pads. Edit, then log out and in.

It works alongside size thresholds in a libinput quirks override. libinput only reads quirks from `/etc/libinput`, so the tracked copy has to be installed:

```sh
sudo install -m 0644 -o root -g root \
  ~/.config/libinput/local-overrides.quirks /etc/libinput/local-overrides.quirks
```

Check it with `libinput quirks list /dev/input/eventN` for the trackpad, then log out and in.

#### Touch Bar after suspend

The Touch Bar comes back from suspend on the wrong USB configuration. `.config/tiny-dfr/touchbar-force-config2` switches it back and `touchbar-resume.service` runs it on resume:

```sh
sudo install -m 0755 -o root -g root \
  ~/.config/tiny-dfr/touchbar-force-config2 /usr/local/bin/touchbar-force-config2
sudo install -m 0644 -o root -g root \
  ~/.config/tiny-dfr/touchbar-resume.service /etc/systemd/system/touchbar-resume.service
sudo systemctl daemon-reload
sudo systemctl enable touchbar-resume.service
```

The kanata resume unit is installed the same way; see the Kanata section above.

#### Clock after power-off

`rtc_cmos` on a T2 does not keep time while the machine is off. The kernel reads it
back as `1970-01-01`, systemd jumps the clock forward to its own build-time epoch, and
every service that starts before chronyd reaches a server runs months in the past. The
greeter is where this shows: it draws systemd's epoch until chronyd steps the clock,
roughly fifteen seconds in.

`.config/system-clock/system-clock-persist` saves the wall clock to
`/var/lib/system-clock/saved` on shutdown and every five minutes, then restores it on
the next boot. That bounds the error by however long the machine was off instead of by
the age of the systemd build. chronyd still corrects the remainder.

```sh
sudo install -m 0755 -o root -g root \
  ~/.config/system-clock/system-clock-persist /usr/local/bin/system-clock-persist
sudo install -m 0644 -o root -g root \
  ~/.config/system-clock/system-clock-restore.service \
  ~/.config/system-clock/system-clock-save.service \
  ~/.config/system-clock/system-clock-save.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now system-clock-restore.service system-clock-save.timer
```

### Desktop

Linux only. Small programs instead of one shell, and most of them only run while
they're on screen. Walker and Elephant come from
[Terra](https://terra.fyralabs.com), the rest from Fedora:

```sh
sudo dnf install --nogpgcheck --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release
sudo dnf install walker elephant elephant-{desktopapplications,clipboard,calc,symbols,unicode,menus} \
  qalculate waybar mako gtklock swaylock swayidle swaybg mate-polkit brightnessctl playerctl grim slurp swappy wtype wl-clipboard
chezmoi apply
```

Install them before applying, because the niri binds call them.
`run_after_zz-desktop-units.sh` then adds the units to `niri.service` and disables
DMS, starting from the next login. If a package is missing it prints the install
command and leaves the units alone.

| Always running | Job |
|---|---|
| waybar | Bar. Workspaces are numbered with uyir ezhuthukkal, அ to ஔ |
| mako | Notifications, plus the volume, brightness and dictation popups |
| swaybg | Wallpaper |
| swayidle | Locks before sleep, and blanks the screen 30 s after locking. It never locks on its own |
| walker | Draws every pop-up menu |
| elephant | Feeds Walker apps, clipboard history, sums and emoji. Its developer put it on hold in September 2026 |
| unread | Clears an app's unread count in the bar when its window gets focus |
| wifi-login | Notifies when a network wants a login, like hotel Wi-Fi. Click it to open the login page |
| polkit-agent | Password prompts for admin actions |

| Script in `~/.local/bin` | Job |
|---|---|
| `menu` | Opens each pop-up menu in Walker. Power, wallpaper and notifications are defined in `.config/elephant/menus/` |
| `osd` | Changes volume or brightness and shows the level through mako |
| `wallpaper` | Sets the wallpaper and makes the blurred copy the lock screen shows |
| `lock` | Locks with gtklock, or with swaylock if that fails. Returns once the screen is locked |
| `unread` | Unread counts for chat and mail |
| `wifi-login` | `wifi-login open` opens the network login page by hand |

| Key | Opens |
|---|---|
| `Mod+D` | Apps. Type `:` first for emoji, `\` for any Unicode character by name, `.` for the clipboard, `=` for sums |
| `Mod+V` | Clipboard history |
| `Mod+A` | Calculator |
| `Mod+Semicolon` | Emoji and symbols |
| `Mod+N` | Notification history, Enter opens the chat or mail app. Right-click the bell for do not disturb |
| `Mod+Y` | Wallpapers |
| `Mod+Alt+P` | Power, then `L` lock, `S` suspend, `X` log out, `R` restart, `P` shut down |
| `Mod+Shift+S` | Screenshot, to the clipboard and `~/Pictures/Screenshots` |
| `Mod+Ctrl+S` | Screenshot to draw on. `Ctrl+C` copies it, `Ctrl+S` saves it |
| `Mod+Shift+N` | Notepad |
| `Ctrl+Shift+R` | Rename the workspace |

Inside a menu, `Ctrl+J` and `Ctrl+K` move down and up, and `Ctrl+O` edits a clipboard
entry, in nvim for text and swappy for images.

Wi-Fi, Bluetooth and sound settings open in GNOME Settings, from their icons in the
bar or `Mod+Shift+Comma`.

`.config/niri/config.kdl` holds the settings, `binds.kdl` the binds, and `outputs.kdl`
the monitors, which differ by hostname.

To go back to DMS, while its packages are still installed:

```sh
git -C ~/.local/share/chezmoi switch main
for u in waybar mako swaybg swayidle polkit-agent unread elephant walker wifi-login; do
  rm -f ~/.config/systemd/user/niri.service.wants/$u.service
done
systemctl --user add-wants niri.service dms.service
chezmoi apply
```

Then log out and back in.

### Greeter

greetd starts a small niri that shows gtkgreet. It shares its stylesheet with
gtklock, so the login and lock screens match. The greeter can't read a home folder,
so a script copies the stylesheet, blurred wallpaper and config to `/etc/greetd`:

```sh
sudo dnf install gtkgreet gtklock
chezmoi apply
sudo ~/.config/greetd/install
```

Run the last line again after changing the wallpaper or `.config/gtklock/style.css`.
`.config/greetd/gtkgreet-run` types the username, because gtkgreet 0.8 can't preset one.
After a wrong password you type it yourself. The script keeps the first `config.toml` it replaces. To undo it, log in on another console
with `Ctrl+Alt+F3` and run:

```sh
sudo cp /etc/greetd/config.toml.before-gtkgreet /etc/greetd/config.toml
sudo systemctl restart greetd
```

On shodan that brings back `dms-greeter`, as long as dms-greeter and quickshell are
still installed. `.config/greetd/niri_overrides.kdl` is only for `dms-greeter`.

### Ardia

The default browser on shodan. Install it from Ardia's signed repo:

```sh
sudo dnf config-manager addrepo --from-repofile=https://ardia.dev/rpm/ardia.repo
sudo dnf install ardia
```

`.config/ardia/` holds the shortcuts carried over from Zen and a Catppuccin Mocha
theme. The browser reads `~/.config/ardia/config.json`, but the `ardia config` command
edits `~/.config/ardia/config/config.json`, so change the tracked file by hand.
The window background comes from the profile colour, which is set in Ardia.

YouTube sends Ardia AV1, which shodan's GPU can't decode, so video stutters. This
userscript makes it send VP9 instead. With Ardia open, install it once, and again after
editing it. Without `--data-dir`, the command installs to a folder the browser doesn't
read:

```sh
ardia scripts install --data-dir ~/.local/share/ardia-gpui \
  ~/.config/ardia-userscripts/youtube-no-av1.user.js
```

### Zen

Linux only, and only the CSS. Zen Sync covers bookmarks, passwords, and extensions.
Zen reads `userChrome.css` from a profile directory with a random name, so chezmoi
tracks the files at `.var/app/app.zen_browser.zen/.zen/chrome/`, and
`run_after_link-zen-chrome.sh` symlinks them into the profile `profiles.ini` names.
They stay inside the app's own directory because the flatpak cannot read `~/.config`.
A profile file that differs from the tracked one is moved to `.bak` before linking.

Mods from the Zen theme store (`zen-themes.json`, `chrome/zen-themes.css`) are not
tracked. Reinstall them from the store.

## Themes and fonts

Not tracked here. Install them from upstream:

- Font: [JetBrainsMono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (`JetBrainsMono.zip` from the releases page, unpacked into `~/.local/share/fonts/`)
- Icons: [Colloid icon theme](https://github.com/vinceliuice/Colloid-icon-theme), installed with `./install.sh -s catppuccin -t purple`
- Everything uses Catppuccin Mocha, with mauve as the accent on the desktop. The delta theme file is tracked under `.config/delta/`

## Local secrets

Secrets are not stored in this repository. Copy the example and populate it locally:

```sh
mkdir -p ~/.config/zsh
cp ~/.config/zsh/secrets.zsh.example ~/.config/zsh/secrets.zsh
chmod 600 ~/.config/zsh/secrets.zsh
```

`~/.zshrc` sources this file when it exists.
