Name = "wallpaper"
NamePretty = "Wallpaper"
Action = "~/.local/bin/wallpaper '%VALUE%'"

function GetEntries()
    local entries = {}
    local files = io.popen("find ~/.local/share/backgrounds -maxdepth 1 -type f | sort")
    for path in files:lines() do
        table.insert(entries, {
            Text = path:match("([^/]+)%.%w+$") or path,
            Value = path,
            Icon = "image-x-generic",
            Preview = path,
            PreviewType = "file",
        })
    end
    files:close()
    return entries
end
