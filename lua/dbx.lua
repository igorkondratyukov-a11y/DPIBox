local seen = {}
function dbx_log(ctx, desync)
    local host = desync.track and desync.track.hostname
    if not host then return end
    local key = desync.arg.tag .. " " .. host
    if not seen[key] then
        seen[key] = true
        io.write(os.date("%H:%M:%S "), key, "\n")
        io.flush()
    end
end
