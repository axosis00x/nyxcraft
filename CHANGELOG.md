# Changelog

## [0.0.3] - 2026-12-31

### Features

- **share:** add a screen share picker (6b1c9be)
- **lists:** smoother hover highlight (1d6e986)
- **scroll:** scroll lists like a desktop app (53d3ac8)
- **tray:** open app menus in the bar (b24c4e6)
- **nvim:** install more treesitter parsers (a8f5f1f)
- **nvim:** keep the highlights in one place (faf1a7d)
- **theme:** match hyprland dialogs to the shell (c1dee2f)
- **settings:** add a font selector (fab34db)
- **gtk:** keep a single nyxcraft theme (94ba022)
- **looks:** add openmono-kinky (4c9445a)

### Fixes

- **services:** scroll and select like other lists (56222be)
- **icons:** find symbolic and menu icons (9ce53b9)
- **hypr:** drop nm-applet and hyprsunset core dumps (287918e)
- **home-manager:** overwrite old backup files (b6bcf42)
- build warnings fixes (0a86b93)
- **settings:** handle an empty search (d447ff4)
- **widgets:** give the weather text more room (6411cdd)

### Performance

- **nvim:** start faster (32d86ce)

### Refactors

- **shell:** remove unused imports (058d343)
- **shell:** rename misleading properties (19f0655)
- **matugen:** use a single neovim template (ca68d95)

### Style

- **nvim:** keep the lock file in lazy's format (50e1d3b)
- **settings:** soften the hover effects (1bb6999)
- **panels:** soften the hover effects (c3e6892)
- **kitty:** use OpenMono Kinky (9bc45da)

### Chores

- **git:** stop tracking the dynamic shell colors (85d31ae)
- **git:** stop tracking the dynamic app colors (a7eac05)
- **git:** stop tracking generated editor files (83f371a)
- **git:** stop tracking the active theme files (cd8c2f0)
- **hypr:** remove the unused keyboard light binds (1a17736)
- remove copilot (2c45779)
- **font:** change the zed and sonora fonts (a9c8c71)

### Reverts

- **workspaces:** restore the previous overview (2ad7ac1)

### Other

- add openssl (c4fc961)

## [0.0.2] - 2026-12-30

### Features

- **bar:** cap the vertical bar at five workspaces (aa6178a)
- **workspaces:** redesign the overview with smooth dragging (386687f)
- **dock:** add an adjustable background (f531064)
- **settings:** build the pages from the schema (55ab64e)
- **controlcenter:** show the connecting state (9b28444)
- **bar:** clean up the vertical bar (f2d3cf5)
- **media:** refresh the media panel (8d954d2)
- **launcher:** add an inline calculator (096ee63)
- **widgets:** redesign the clock, weather and audio widgets (d11728c)
- **widgets:** keep widgets from overlapping (4bc7510)
- **scripts:** theme zed with the other apps (86e73aa)
- **media:** add shuffle and repeat buttons (fc12c54)
- **ui:** restyle the slider (0fce775)
- **ui:** add list and search atoms (bf80cdd)
- **ui:** add text, icon and shadow atoms (6d95df5)
- **zed:** follow the active theme (78641bd)
- **themes:** add zed themes (ab366b1)
- **coding:** add claude-code (0b1d097)
- **hosts:** load an optional home.nix per host (9a5bda4)
- **firewall:** enable the firewall and allow LocalSend (3ec51c7)
- **pkg:** update flakes and nvim locks (e6fd743)
- **pkg:** add blood lang (4ef4d20)
- **pkg:** update klick (35be9c3)
- **pkg:** add bruno (1c9e4ea)
- manage Sonora config from repo (afa69b3)
- sync Nyxcraft themes to Sonora (57bc014)
- update klick (79cab77)
- migrate Wayclick to Klick and add desktop tools (a23bc5c)
- **pkgs:** update flake and nvim locks (4cbe104)
- **fix:** format the hyprland module (b1cebcd)
- **pkgs:** update flake lock and ignore theme files (9b6b414)
- **hypr:** remove the broken plugins (50e9a91)
- **pkgs:** update flake lock (2230bc7)
- **pkg:** add unzip (a0346aa)
- **shell:** move pay-respects config to zsh (bb06e56)
- **applications:** manage Helium with upstream flake (ee52bda)

### Fixes

- **record:** refresh the recording status (0720aaa)
- **osd:** show lock key changes (7e6fdf7)
- **notifications:** repair the avatars (8f83dc0)
- **bar:** tidy the status icons (e1bb54c)
- **icons:** find icons of newly installed apps (ac9b569)
- **hypr:** show the OSD for caps and num lock (a8e83ed)
- **install:** keep saved choices and detect hardware (137c0fb)
- **zsh:** start starship once (2da069a)
- **mpd:** find the user's audio session (4a5eab5)
- **storage:** don't stall the boot when DataSSD is missing (7a32350)
- **gpu:** make the graphics bus IDs a host setting (dff13c4)
- stabilize kernel and unblock system builds (e877ce4)
- improve Sonora selection and hover contrast (90360ff)
- update for klick (392481e)
- fix quickshell crashes (9d6dc96)
- **klick:** run controls with input group permissions (fa8eed9)
- udate klick and keybind configuration (8e7e123)

### Performance

- **audio:** share one cava feed (0d53532)

### Refactors

- **shell:** wire up the new layout (a25d11d)
- **lockscreen:** use the shared atoms (da82d10)
- **settings:** shorten component names (f8e8f2e)
- **controlcenter:** reuse the shared atoms (6412869)
- **controlcenter:** give the tabs plain names (c2763e0)
- **bar:** rename and simplify the bar parts (13e96b0)
- **overlay:** move the panel stage under modules (92c3403)
- **panels:** move the remaining panels together (496699d)
- **panels:** rebuild clipboard, power and tool menus (d59c86a)
- **panels:** rebuild the bar layout and theme pickers (68dbebf)
- **panels:** add shared popup and picker bases (fd760a2)
- **settings:** describe preferences in one schema (1fa318b)
- **services:** split out levels, stats and idle (2e776c7)
- **weather:** flatten the weather service (5f77031)
- **scripts:** shorten script names (32e7791)
- **ui:** move existing atoms to the shared tokens (86d1799)
- **ui:** give motion and chip atoms plain names (2e5c34e)
- **theme:** extend the design tokens (4f29840)

### Style

- **themes:** remove blur from transparent (9a96fdc)

### Chores

- stop tracking CLAUDE.md (6032342)
- **hypr:** trim animation comments (45a4c24)
- drop leftover ly settings (6f4d721)
- update name in license to username (3ed917f)
- sonora configs (87a7448)
- update klick to 0.0.2 (0cf7088)
- add gh (66a932d)
- update klick (6d24aad)
- update flake and nvim locks (31e1cbf)
- update nvim locks (0f7c6b4)
- update klick and disable spicetify (8fde620)
- **config:** update Luciole, Neovim, and Zed settings (d839e4e)
- **binds:** set binds for sonora (c7878ca)
- **pkgs:** add sonora (e304abd)
- **todo:** stop tracking local todo file (8c84433)

### Other

- improve Zed LSP and Tailwind settings (14a5dd9)
- show_paused set to true for sonora (c0afc02)
- **pkgs:** update flake (f19138d)
- **pkgs:** update packages and settings (260d1f5)

## [0.0.1] - 2026-12-10

First release after resetting the repository history. Includes the restored Hyprland configuration and current Nyxcraft NixOS setup.
