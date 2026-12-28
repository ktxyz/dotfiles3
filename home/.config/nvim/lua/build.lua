-- Space o: save and build the project of the current file. Errors go to the
-- quickfix list: ]q and [q jump between them.

local M = {}

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

-- The outermost folder with a CMakeLists.txt around a file.
function M.cmake_root(path)
  local top
  for dir in vim.fs.parents(path) do
    if dir == vim.env.HOME then
      break
    end
    if exists(dir .. '/CMakeLists.txt') then
      top = dir
    end
  end
  return top
end

-- The build folder used last: the one with the newest `name` file in it.
-- Looks in the project, build/ and build/<preset>/.
function M.build_dir(root, name)
  local best, newest = nil, 0
  for _, glob in ipairs({ '/', '/build/', '/build/*/' }) do
    for _, file in ipairs(vim.fn.glob(root .. glob .. name, false, true)) do
      local time = vim.fn.getftime(file)
      if time > newest then
        best, newest = vim.fs.dirname(file), time
      end
    end
  end
  return best
end

-- Returns the command, the folder to run it in, and folders that relative
-- paths in the errors may start from.
local function command(path)
  for dir in vim.fs.parents(path) do
    if exists(dir .. '/build.zig') then
      return { 'zig', 'build' }, dir, { dir }
    elseif exists(dir .. '/CMakeLists.txt') then
      local root = M.cmake_root(path)
      local out = M.build_dir(root, 'CMakeCache.txt')
      if not out then
        return nil, 'Not configured yet. Run once in ' .. root .. ': cmake -B build -G Ninja'
      end
      return { 'cmake', '--build', out }, root, { out, root }
    elseif exists(dir .. '/Makefile') then
      return { 'make' }, dir, { dir }
    end
  end
  return nil, 'No build.zig, CMakeLists.txt or Makefile above this file'
end

function M.parse(output, bases)
  local items, seen, slang = {}, {}, nil
  local function add(file, line, col, kind, msg)
    for _, base in ipairs(file:sub(1, 1) == '/' and { '' } or bases) do
      local full = vim.fs.normalize(base == '' and file or base .. '/' .. file)
      local key = table.concat({ full, line, col, msg }, ':')
      if exists(full) then
        if not seen[key] then
          seen[key] = true
          items[#items + 1] = { filename = full, lnum = tonumber(line), col = tonumber(col), type = kind, text = msg }
        end
        return
      end
    end
  end
  for l in vim.gsplit(output:gsub('\27%[[%d;]*m', ''), '\n') do
    -- clang, gcc and zig: file:line:col: error: message
    local file, line, col, kind, msg = l:match('^(.-):(%d+):(%d+): ([%a ]+): (.+)')
    if file and (kind == 'error' or kind == 'fatal error' or kind == 'warning') then
      add(file, line, col, kind == 'warning' and 'W' or 'E', msg)
    end
    -- glslang: ERROR: file:line: message
    file, line, msg = l:match('^ERROR: (.-):(%d+): (.+)')
    if file then
      add(file, line, 0, 'E', msg)
    end
    -- slangc: the message, then " --> file:line:col" on the next line
    file, line, col = l:match('^%s*%-%-> (.-):(%d+):(%d+)')
    if file and slang then
      add(file, line, col, slang[1], slang[2])
    end
    kind, msg = l:match('^(%a+)%[[EW]?%d+%]: (.+)')
    slang = kind and { kind == 'warning' and 'W' or 'E', msg } or nil
  end
  table.sort(items, function(a, b) return a.type < b.type end) -- errors first
  return items
end

local running = false

-- after(tool, dir, out) is called when the build succeeds.
function M.run(after)
  if running then
    return vim.notify('Still building')
  end
  local name = vim.api.nvim_buf_get_name(0)
  local cmd, dir, bases = command(name ~= '' and name or vim.fn.getcwd() .. '/x')
  if not cmd then
    return vim.notify(dir, vim.log.levels.WARN)
  end
  vim.cmd('silent! wall')
  local title, start = table.concat(cmd, ' '), vim.uv.hrtime()
  vim.notify(title .. ' ...')
  running = true
  local ok, err = pcall(vim.system, cmd, { cwd = dir, text = true }, vim.schedule_wrap(function(res)
    running = false
    local output = (res.stdout or '') .. (res.stderr or '')
    local items = M.parse(output, bases)
    if res.code ~= 0 and #items == 0 then
      -- Nothing recognised: show the raw output instead of hiding it.
      vim.fn.setqflist({}, ' ', { title = title, lines = vim.split(vim.trim(output), '\n') })
    else
      vim.fn.setqflist({}, ' ', { title = title, items = items })
    end
    local took = (' (%.1f s)'):format((vim.uv.hrtime() - start) / 1e9)
    if res.code == 0 then
      vim.cmd.cclose()
      vim.notify('Build done' .. took .. (#items > 0 and ', ' .. #items .. ' warnings, see :copen' or ''))
      if after then
        after(cmd[1], dir, bases[1])
      end
    else
      local rows = math.min(math.max(#vim.fn.getqflist(), 2), 10)
      vim.cmd('botright copen ' .. rows .. ' | wincmd p')
      vim.notify('Build failed' .. took, vim.log.levels.ERROR)
    end
  end))
  if not ok then
    running = false
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

return M
