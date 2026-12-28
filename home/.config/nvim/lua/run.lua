-- Space e: build, then run the program in a tmux pane next to neovim. Pressing it
-- again restarts the program there. The pane stays open when the program ends.

local M = {}
local state = vim.fn.stdpath('state') .. '/run.json' -- chosen program of each CMake project

local function tmux(...)
  local res = vim.system({ 'tmux', ... }, { text = true }):wait()
  return res.code == 0 and vim.trim(res.stdout) or nil, vim.trim(res.stderr or '')
end

local function start(cmd, dir)
  local here, pane = vim.env.TMUX_PANE, nil
  -- @run marks the pane made here, so that no other pane is ever restarted.
  for line in vim.gsplit(tmux('list-panes', '-t', here, '-F', '#{pane_id} #{@run}') or '', '\n') do
    local id, owner = line:match('^(%S+) (%S+)$')
    if owner == here then
      pane = id
    end
  end
  local err
  if not pane then
    pane, err = tmux('split-window', '-h', '-d', '-t', here, '-P', '-F', '#{pane_id}', 'cat')
    if not pane then
      return vim.notify(err, vim.log.levels.ERROR)
    end
    tmux('set', '-p', '-t', pane, '@run', here)
    tmux('set', '-p', '-t', pane, 'remain-on-exit', 'on')
    -- tmux's own message would push the first line of output out of view.
    tmux('set', '-p', '-t', pane, 'remain-on-exit-format', '')
  end
  local script = [["$@"; code=$?; printf '\n[ended, code %s]\n' $code]]
  local ok
  ok, err = tmux('respawn-pane', '-k', '-t', pane, '-c', dir, '-e', 'PATH=' .. vim.env.PATH, '--', 'sh', '-c', script, 'sh', unpack(cmd))
  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

-- Programs in a CMake build folder, relative to it.
local function programs(out)
  local found = {}
  for name, kind in vim.fs.dir(out, {
    depth = 8,
    skip = function(dir) return not (dir:find('CMakeFiles', 1, true) or dir:find('_deps', 1, true)) end,
  }) do
    local path = out .. '/' .. name
    if kind == 'file' and vim.fn.executable(path) == 1 and not name:find('%.so[%.%d]*$') then
      local file = io.open(path, 'rb')
      if file then
        if file:read(4) == '\127ELF' then
          found[#found + 1] = name
        end
        file:close()
      end
    end
  end
  table.sort(found)
  return found
end

local function load()
  local ok, saved = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(state), '\n')) end)
  return ok and saved or {}
end

local function run_cmake(root, out, choose)
  local saved = load()[root]
  if saved and not choose and vim.fn.executable(out .. '/' .. saved) == 1 then
    return start({ out .. '/' .. saved }, root)
  end
  local found = programs(out)
  local function use(name)
    local all = load()
    all[root] = name
    vim.fn.writefile({ vim.json.encode(all) }, state)
    start({ out .. '/' .. name }, root)
  end
  if #found == 0 then
    vim.notify('No program in ' .. out, vim.log.levels.WARN)
  elseif #found == 1 then
    use(found[1])
  else
    vim.fn['fzf#run'](vim.fn['fzf#wrap']({ source = found, sink = use, options = { '--prompt', 'run> ' } }))
  end
end

function M.run(choose)
  if not (vim.env.TMUX and vim.env.TMUX_PANE) then
    return vim.notify('Space e needs tmux', vim.log.levels.WARN)
  end
  require('build').run(function(tool, dir, out)
    if tool == 'cmake' then
      run_cmake(dir, out, choose)
    else
      start(tool == 'zig' and { 'zig', 'build', 'run' } or { 'make', 'run' }, dir)
    end
  end)
end

return M
