status is-interactive; or return

# Directory shortcuts as abbreviations: they expand in place, so history keeps
# the real command. Names must not shadow existing commands (e.g. cp, cc).
abbr --add h --description='~' 'cd ~'
abbr --add cdc --description='~/.config' 'cd ~/.config'
abbr --add cdp --description='~/Desktop/zhangpeng' 'cd ~/Desktop/zhangpeng'
abbr --add cpo --description='~/Desktop/zhangpeng/ooooooo' 'cd ~/Desktop/zhangpeng/ooooooo'
