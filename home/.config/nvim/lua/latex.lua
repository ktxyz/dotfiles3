-- Space l: save, build with latexmk, then show the current line in Okular.
-- Uses the project's latexmkrc if there is one. Errors go to the quickfix list.

local M = {}

local function show(root, file, line)
  -- The document is the newest PDF that has synctex data next to it.
  local pdf, newest = nil, 0
  for _, dir in ipairs({ root, root .. '/build', root .. '/out' }) do
    for _, sync in ipairs(vim.fn.glob(dir .. '/*.synctex.gz', false, true)) do
      local time = vim.fn.getftime(sync)
      if time > newest then
        pdf, newest = sync:gsub('%.synctex%.gz$', '.pdf'), time
      end
    end
  end
  if pdf then
    vim.system({ 'okular', '--unique', pdf .. '#src:' .. line .. file }, { detach = true })
  end
end

function M.build()
  vim.cmd.update()
  local file, line = vim.api.nvim_buf_get_name(0), vim.fn.line('.')
  local rc = vim.fs.find({ 'latexmkrc', '.latexmkrc' }, { upward = true, path = vim.fs.dirname(file) })[1]
  local root = vim.fs.dirname(rc or file)
  local cmd = { 'latexmk' }
  if not rc then
    vim.list_extend(cmd, { '-pdf', '-interaction=nonstopmode', '-file-line-error', '-synctex=1', file })
  end

  vim.notify('latexmk: building...')
  vim.system(cmd, { cwd = root, text = true }, vim.schedule_wrap(function(res)
    local items = {}
    for l in vim.gsplit(res.stdout or '', '\n') do
      local name, nr, msg = l:match('^(.-%.%a+):(%d+): (.+)')
      if name then
        local path = name:sub(1, 1) == '/' and name or vim.fs.joinpath(root, name)
        items[#items + 1] = { filename = vim.fs.normalize(path), lnum = tonumber(nr), text = msg }
      end
    end
    vim.fn.setqflist({}, ' ', { title = 'latexmk', items = items })
    if res.code == 0 then
      vim.cmd.cclose()
      vim.notify('latexmk: done')
      show(root, file, line)
    else
      vim.notify('latexmk: failed', vim.log.levels.ERROR)
      if #items > 0 then vim.cmd('botright copen 6 | wincmd p') end
    end
  end))
end

return M
