-- Pinned files, per project folder: Space a pins or unpins the current file,
-- Space 1..9 opens it. The pins show in the top line and survive a restart.

local M = {}
local store = vim.fn.stdpath('state') .. '/pins.json'

local function read()
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(store), '\n'))
  end)
  return ok and type(data) == 'table' and data or {}
end

local function current()
  return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':p')
end

local pins = {}

local function refresh()
  vim.o.showtabline = #pins > 0 and 2 or 1
  vim.cmd.redrawtabline()
end

function M.load()
  pins = read()[vim.fn.getcwd()] or {}
  refresh()
end

function M.toggle()
  local file = current()
  if vim.bo.buftype ~= '' or vim.api.nvim_buf_get_name(0) == '' then
    return
  end
  local at = vim.iter(ipairs(pins)):find(function(_, pin) return pin == file end)
  if at then
    table.remove(pins, at)
  else
    table.insert(pins, file)
  end
  -- Read again first: another neovim may have saved pins of its own project.
  local all = read()
  all[vim.fn.getcwd()] = #pins > 0 and pins or nil
  vim.fn.mkdir(vim.fs.dirname(store), 'p')
  vim.fn.writefile({ vim.json.encode(next(all) and all or vim.empty_dict()) }, store)
  refresh()
end

function M.open(n)
  if pins[n] and pins[n] ~= current() then
    vim.cmd.edit(vim.fn.fnameescape(pins[n]))
  end
end

function M.tabline()
  local file, out = current(), {}
  for i, pin in ipairs(pins) do
    local name = vim.fs.basename(pin):gsub('%%', '%%%%')
    out[#out + 1] = (pin == file and '%#TabLineSel#' or '%#TabLine#') .. ' ' .. i .. ' ' .. name .. ' '
  end
  local tabs = vim.fn.tabpagenr('$')
  local right = tabs > 1 and ('%=%#TabLine# tab ' .. vim.fn.tabpagenr() .. '/' .. tabs .. ' ') or ''
  return table.concat(out) .. '%#TabLineFill#' .. right
end

vim.o.tabline = "%!v:lua.require'pins'.tabline()"
vim.api.nvim_create_autocmd('DirChanged', { callback = M.load })
vim.api.nvim_create_autocmd('BufEnter', { callback = function() vim.cmd.redrawtabline() end })

return M
