-- [nfnl] fnl/codeboomer/input.fnl
vim = vim
local M = {}
local config = require("codeboomer.config")
local function close_win(win)
  if vim.api.nvim_win_is_valid(win) then
    return vim.api.nvim_win_close(win, true)
  else
    return nil
  end
end
local function submit_keys()
  local lhs
  do
    local t_2_ = config
    if (nil ~= t_2_) then
      t_2_ = t_2_.config
    else
    end
    if (nil ~= t_2_) then
      t_2_ = t_2_.keybindings
    else
    end
    if (nil ~= t_2_) then
      t_2_ = t_2_.input_submit
    else
    end
    lhs = t_2_
  end
  if not lhs then
    return {}
  elseif ("string" == type(lhs)) then
    return {lhs}
  else
    return lhs
  end
end
local function open(_7_)
  local on_submit = _7_["on-submit"]
  local alt_on_submit = _7_.on_submit
  local title = _7_.title
  local prefill = _7_.prefill
  local on_submit0 = (on_submit or alt_on_submit)
  local buf = vim.api.nvim_create_buf(false, true)
  local bo = vim.bo[buf]
  local width = math.floor((vim.o.columns * 0.6))
  local height = math.floor((vim.o.lines * 0.3))
  local win = vim.api.nvim_open_win(buf, true, {relative = "editor", row = math.floor(((vim.o.lines - height) / 2)), col = math.floor(((vim.o.columns - width) / 2)), width = width, height = height, style = "minimal", border = "rounded", title = (title or " Input "), title_pos = "center"})
  local submitted_3f = false
  if (prefill and ("" ~= prefill)) then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(prefill, "\n", {plain = true}))
  else
  end
  bo.bufhidden = "wipe"
  local function finish()
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    submitted_3f = true
    close_win(win)
    if on_submit0 then
      return on_submit0(lines)
    else
      return nil
    end
  end
  local function _10_()
    if not submitted_3f then
      return finish()
    else
      return nil
    end
  end
  vim.api.nvim_create_autocmd("WinClosed", {pattern = tostring(win), once = true, callback = _10_})
  local function submit_from_key()
    vim.cmd.stopinsert()
    return finish()
  end
  do
    local map_opts = {buffer = buf, silent = true, nowait = true, desc = "codeboomer: submit input"}
    for _, lhs in ipairs(submit_keys()) do
      vim.keymap.set({"i", "n", "v"}, lhs, submit_from_key, map_opts)
    end
  end
  vim.cmd.startinsert()
  return win
end
M.open = open
return M
