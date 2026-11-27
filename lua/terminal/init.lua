local M = {}

---@return integer
local function default_height()
    return math.max(1, math.floor((1 - 0.618) * vim.o.lines))
end

---@return integer[]
local function term_buffers()
    return vim.iter(vim.api.nvim_list_bufs())
        :filter(function(buf)
            ---@cast buf integer

            return vim.api.nvim_buf_is_valid(buf)
                and vim.bo[buf].buftype == "terminal"
        end)
        :totable()
end

---@return integer[]
local function opened_term_winnrs()
    return vim.iter(vim.api.nvim_tabpage_list_wins(0))
        :filter(function(win)
            ---@cast win integer

            local buf = vim.api.nvim_win_get_buf(win)
            return vim.bo[buf].buftype == "terminal"
        end)
        :totable()
end

---@param height integer
---@return integer
local function open_term_win(height)
    vim.cmd(("botright %s split"):format(height))
    return vim.api.nvim_get_current_win()
end

---@param buf integer
local function open_term(buf)
    local height = default_height()
    local win = open_term_win(height)
    vim.api.nvim_win_set_buf(win, buf)
end

local function create_then_open_term()
    vim.ui.input({ prompt = ":term " }, function(cmd)
        if cmd == nil then
            return
        end

        local height = default_height()
        open_term_win(height)

        if cmd == "" then
            vim.cmd.terminal()
        else
            vim.cmd.terminal(cmd)
        end
    end)
end

---@param bufnrs integer[]
local function select_then_open_term(bufnrs)
    vim.ui.select(bufnrs, {
        prompt = ":b ",
        format_item = function(bufnr)
            local name = vim.api.nvim_buf_get_name(bufnr)
            return name ~= "" and name or "[No Name]"
        end,
    }, function(choice)
        if choice then
            open_term(choice)
        end
    end)
end

---@param winnrs integer[]
---@return boolean ok
local function hide_term_wins(winnrs)
    return vim.iter(winnrs)
        :map(function(winnr)
            ---@cast winnr integer

            if not vim.api.nvim_win_is_valid(winnr) then
                return
            end

            return pcall(vim.api.nvim_win_hide, winnr)
        end)
        :all(function(ok)
            ---@cast ok boolean
            return ok
        end)
end

---@return boolean ok
local function open_last_active_buf()
    local last_active_bufnr = vim.fn.bufnr("#")

    if
        last_active_bufnr ~= -1
        and vim.api.nvim_buf_is_valid(last_active_bufnr)
        and vim.bo[last_active_bufnr].buflisted
    then
        vim.api.nvim_set_current_buf(last_active_bufnr)
        return true
    end

    return false
end

function M.toggle()
    local winnrs = opened_term_winnrs()
    if #winnrs > 0 then
        return hide_term_wins(winnrs) or open_last_active_buf() or vim.cmd.new()
    end

    local term_bufnrs = term_buffers()

    if #term_bufnrs == 0 then
        create_then_open_term()
    elseif #term_bufnrs == 1 then
        open_term(term_bufnrs[1])
    else
        select_then_open_term(term_bufnrs)
    end

    vim.cmd.startinsert()
end

return M
