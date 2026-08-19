# =====================================================================
#  Nothing OS fish prompt — black/white, red #ff3b30, green #30d158
#  ● prompt dot turns green on success / red on failure
# =====================================================================

# overwrite greeting
function fish_greeting
    # smth smth
end

function fish_prompt
    set -l last_status $status

    # pwd, shortened
    set -l dir (prompt_pwd)

    # git branch + dirty dot
    set -l git_info ""
    if command -v git >/dev/null
        set -l branch (command git symbolic-ref --short HEAD 2>/dev/null)
        if test -n "$branch"
            set -l dirty ""
            command git diff --quiet 2>/dev/null; or set dirty "●"
            set git_info (set_color 7e7e86) "  [" (set_color ff3b30) "$branch" (set_color 7e7e86) "]" (set_color ff3b30) "$dirty"
        end
    end

    # first line: time + dir + git
    set_color 7e7e86
    printf "  %s" (date +%H:%M)
    set_color ffffff
    printf "  %s" $dir
    echo $git_info

    # prompt dot: green on success, red + code on failure
    if test $last_status -eq 0
        set_color 30d158
    else
        set_color ff3b30
    end
    printf "● "
    if test $last_status -ne 0
        set_color 7e7e86
        printf "✗%s" $last_status
    end
    set_color normal
end