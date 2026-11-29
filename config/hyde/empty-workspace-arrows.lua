-- Plain arrows leave an empty application workspace; other keypresses pass through.
local function leave_empty_workspace()
    local ws = hl.get_active_workspace()
    if not ws or ws.id ~= 1 or hl.get_active_special_workspace() then
        return {ok=false}
    end
    if #hl.get_workspace_windows(ws) > 0 then
        return {ok=false}
    end
    hl.dispatch(hl.dsp.focus({workspace='2'}))
    return {ok=true}
end
hl.bind('Left', leave_empty_workspace, {auto_consuming=true, description='[kitquenOS] Pusty pulpit: poprzedni'})
hl.bind('Right', leave_empty_workspace, {auto_consuming=true, description='[kitquenOS] Pusty pulpit: następny'})
