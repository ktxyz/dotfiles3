# dotfiles3

Arch Linux, sway (still unusable and untested) or Plasma.

    sudo pacman -Syu git
    git clone <this repo> && cd dotfiles3
    ./install.sh

- `packages/*.txt`: packages to install, one per line
- `home/`: mirror of `~`, linked with stow
- `packages/terminal.txt`, `home/.zshrc`, `home/.config/{tmux,nvim,lazygit,git}`: shell, tmux, neovim and git
- `src/status`: status program for swaybar, installed as `~/.local/bin/swaystatus`
- `plasma-rules.sh`: dark title bar for Ghostty and no title bar icons in Plasma, run by install.sh
- `home/.config/sway/hosts/<hostname>`: monitors of one machine
