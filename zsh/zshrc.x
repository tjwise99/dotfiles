# Sourced by zsh/zshrc where WiseOS' home/graphical-session.nix has linked it, which
# is every graphical host. Anything here that would also make sense
# over ssh belongs in shell/interactive.sh instead.

# Java apps that render blank under a non-reparenting WM such as Sway.
alias fixWindows='export _JAVA_AWT_WM_NONREPARENTING=1'
