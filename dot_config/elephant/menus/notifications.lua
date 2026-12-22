-- Enter goes to the chat or mail app it came from, and copies anything else.
Name = "notifications"
NamePretty = "Notifications"
FixedOrder = true

function GetEntries()
    local entries = {}
    local out = io.popen("~/.local/bin/menu notifications-json")
    local list = jsonDecode(out:read("*a")) or {}
    out:close()
    for _, n in ipairs(list) do
        table.insert(entries, {
            Text = n.title,
            Subtext = n.body,
            Icon = n.icon,
            Value = n.app ~= "" and n.app or n.title .. ": " .. n.body,
            Actions = {
                ["menus:default"] = n.app ~= "" and "~/.local/bin/unread focus %VALUE%" or "wl-copy",
            },
        })
    end
    return entries
end
