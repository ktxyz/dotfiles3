-- Built-in LSP, completion and plugin manager, plus a few small plugins.
-- Fuzzy search uses the vim script that ships with the fzf package.

local o, map = vim.o, vim.keymap.set
vim.g.mapleader = ' '
vim.g.maplocalleader = ',' -- grug-far: ,r replaces

--- Plugins. Installed on first start, at the versions in nvim-pack-lock.json.
--- Update with :packupdate, then :write to accept.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    -- Parsers have to match the plugin version.
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
      vim.cmd.packadd('nvim-treesitter')
      vim.cmd('TSUpdate')
    end
  end,
})
vim.pack.add({
  'https://github.com/lewis6991/gitsigns.nvim', -- changed lines
  'https://github.com/stevearc/oil.nvim', -- edit folders like text
  'https://github.com/MagicDuck/grug-far.nvim', -- search and replace in a project
  'https://github.com/nvim-treesitter/nvim-treesitter', -- parsers for highlighting
  'https://github.com/nvim-mini/mini.clue', -- shows what the next key does
  'https://github.com/nvim-mini/mini.surround', -- add, delete and replace brackets
  'https://github.com/nvim-mini/mini.ai', -- arguments and functions as text objects
  'https://github.com/nvim-treesitter/nvim-treesitter-textobjects', -- only its queries, for mini.ai
}, { confirm = false })

--- Options
o.termguicolors = true
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = 'yes'
o.scrolloff = 6
o.wrap = false
o.laststatus = 3
o.winborder = 'single'
o.splitright = true
o.splitbelow = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.clipboard = 'unnamedplus'
o.updatetime = 300
o.list = true
o.listchars = 'tab:  ,trail:·,nbsp:␣'
vim.cmd.colorscheme('vesper')

--- Keys
-- Esc also removes extra cursors (built in as Ctrl+L, which moves between windows here).
map('n', '<Esc>', function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
end)
map('n', '<leader>w', '<Cmd>write<CR>', { desc = 'Save' })

-- Ctrl+hjkl moves between windows and, at the edge, on to the next tmux pane.
-- @vim tells tmux to pass these keys to neovim (see tmux.conf).
local pane = vim.env.TMUX and vim.env.TMUX_PANE
for k, tmux in pairs({ h = { 'left', '-L' }, j = { 'bottom', '-D' }, k = { 'top', '-U' }, l = { 'right', '-R' } }) do
  map('n', '<C-' .. k .. '>', function()
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(k)
    if pane and win == vim.api.nvim_get_current_win() then
      vim.system({ 'tmux', 'if', '-F', '-t', pane, '#{pane_at_' .. tmux[1] .. '}', '', 'select-pane -t ' .. pane .. ' ' .. tmux[2] })
    end
  end)
end
if pane then
  vim.api.nvim_create_autocmd({ 'UIEnter', 'VimResume' }, {
    callback = function() vim.system({ 'tmux', 'set', '-p', '-t', pane, '@vim', '1' }) end,
  })
  vim.api.nvim_create_autocmd({ 'VimLeavePre', 'VimSuspend' }, {
    callback = function() vim.system({ 'tmux', 'set', '-pu', '-t', pane, '@vim' }):wait() end,
  })
end

--- Fuzzy search
vim.opt.rtp:append('/usr/share/vim/vimfiles')
vim.g.fzf_layout = { window = { width = 0.8, height = 0.7, border = 'sharp' } }

-- Hide the status line under the search window.
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'fzf',
  callback = function(ev)
    o.laststatus = 0
    o.showmode = false
    vim.api.nvim_create_autocmd('BufLeave', {
      buffer = ev.buf,
      once = true,
      callback = function()
        o.laststatus = 3
        o.showmode = true
      end,
    })
  end,
})

local function fzf(spec)
  vim.fn['fzf#run'](vim.fn['fzf#wrap'](spec))
end

map('n', '<leader>f', function()
  fzf({ options = { '--preview', 'bat --color=always --style=plain {}' } })
end, { desc = 'Find file' })

map('n', '<leader>g', function()
  local rg = 'rg --column --line-number --no-heading --color=always --smart-case -- {q} || true'
  fzf({
    source = 'true',
    options = {
      '--ansi', '--disabled', '--delimiter', ':', '--prompt', 'grep> ',
      '--bind', 'change:reload:' .. rg,
      '--preview', 'bat --color=always --style=plain --highlight-line {2} {1}',
      '--preview-window', 'border-left,+{2}/2',
    },
    sink = function(line)
      local file, row, col = line:match('^(.-):(%d+):(%d+):')
      if file then
        vim.cmd.edit(vim.fn.fnameescape(file))
        vim.api.nvim_win_set_cursor(0, { tonumber(row), tonumber(col) - 1 })
      end
    end,
  })
end, { desc = 'Search text in project' })

map('n', '<leader>b', function()
  local names = {}
  for _, b in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
    if b.name ~= '' then
      names[#names + 1] = vim.fn.fnamemodify(b.name, ':~:.')
    end
  end
  fzf({ source = names, sink = 'edit' })
end, { desc = 'Switch buffer' })

--- Moving between files. See also lua/pins.lua.
local pins = require('pins')
pins.load()
map('n', '<leader>a', pins.toggle, { desc = 'Pin or unpin this file' })
for n = 1, 9 do
  map('n', '<leader>' .. n, function() pins.open(n) end, { desc = 'Open pinned file ' .. n })
end

map('n', '<leader><leader>', function()
  local cwd, here = vim.fn.getcwd() .. '/', vim.api.nvim_buf_get_name(0)
  local bufs = vim.fn.getbufinfo({ buflisted = 1 })
  table.sort(bufs, function(a, b) return a.lastused > b.lastused end)
  local files, seen = {}, { [here] = true }
  for _, file in ipairs(vim.list_extend(vim.tbl_map(function(b) return b.name end, bufs), vim.v.oldfiles)) do
    if not seen[file] and vim.startswith(file, cwd) and vim.fn.filereadable(file) == 1 then
      files[#files + 1] = file:sub(#cwd + 1)
    end
    seen[file] = true
  end
  fzf({ source = files, sink = 'edit', options = { '--no-sort', '--prompt', 'recent> ' } })
end, { desc = 'Recent files in this project' })
map('n', '<BS>', '<C-^>', { desc = 'Back to the previous file' })

require('oil').setup({
  columns = {},
  delete_to_trash = true,
  view_options = { show_hidden = true },
  keymaps = { ['<C-h>'] = false, ['<C-l>'] = false, ['<C-s>'] = false },
})
map('n', '-', '<Cmd>Oil<CR>', { desc = 'Open the folder of this file' })

--- Changing many places. grn renames a symbol everywhere.
-- Both match case: with 'ignorecase' they would also hit Buffer and BUFFER, and
-- in Neovim 0.13.0 many cursors even damage words that contain capitals.
map('n', '<leader>c', function()
  local word = vim.fn.expand('<cword>')
  if word == '' then
    return ''
  end
  vim.fn.setreg('/', [[\C\V\<]] .. vim.fn.escape(word, [[\]]) .. [[\>]])
  return 'cgn'
end, { expr = true, desc = 'Change word, then . repeats on the next one' })
map('n', '<leader>m', '<Cmd>set noignorecase<CR>zq*<Cmd>set ignorecase<CR>gvc', { desc = 'Change this word everywhere in the file, with many cursors' })
map('n', '<leader>r', function()
  require('grug-far').open({ prefills = { search = vim.fn.expand('<cword>') } })
end, { desc = 'Replace in project' })
map('x', '<leader>r', function()
  require('grug-far').with_visual_selection()
end, { desc = 'Replace selection in project' })
require('grug-far').setup({ icons = { enabled = false } })

-- saiw) adds brackets, sd) deletes them, sr)] replaces them. s alone is now cl.
require('mini.surround').setup()

-- cia changes an argument, daa deletes it, daf deletes a whole function.
-- The built-in an, in, al and il keep working.
local ai = require('mini.ai')
ai.setup({
  mappings = { around_next = '', inside_next = '', around_last = '', inside_last = '' },
  custom_textobjects = { f = ai.gen_spec.treesitter({ a = '@function.outer', i = '@function.inner' }) },
})

--- Git
local git = require('gitsigns')
local bar = { text = '│' }
git.setup({
  signs = { add = bar, change = bar, delete = bar, topdelete = bar, changedelete = bar, untracked = { text = ' ' } },
  signs_staged_enable = false,
})
for key, dir in pairs({ [']c'] = 'next', ['[c'] = 'prev' }) do
  map('n', key, function()
    if vim.wo.diff then
      vim.cmd.normal({ key, bang = true }) -- built-in jump when comparing files
    else
      git.nav_hunk(dir)
    end
  end, { desc = dir == 'next' and 'Next change' or 'Previous change' })
end
map('n', '<leader>p', git.preview_hunk, { desc = 'Preview this change' })
map('n', '<leader>u', git.reset_hunk, { desc = 'Undo this change' })
map('n', '<leader>i', git.blame_line, { desc = 'Who changed this line' })

--- Open files where they were left.
vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function(ev)
    local line = vim.api.nvim_buf_get_mark(ev.buf, '"')[1]
    if line > 1 and line <= vim.api.nvim_buf_line_count(ev.buf) and vim.bo[ev.buf].filetype ~= 'gitcommit' then
      vim.cmd('normal! g`"zz')
    end
  end,
})

--- Highlighting: tree-sitter where a parser is installed, old syntax elsewhere.
--- Missing parsers are built in the background; reopen the file afterwards.
if vim.fn.executable('tree-sitter') == 1 then
  require('nvim-treesitter').install({ 'cpp', 'zig', 'slang', 'glsl', 'hlsl', 'python', 'rust', 'bash', 'cmake' })
end
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev)
    -- A parser without queries would only switch the old syntax off.
    local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
    local ok, query = pcall(vim.treesitter.query.get, lang, 'highlights')
    if ok and query then
      pcall(vim.treesitter.start, ev.buf)
    end
  end,
})

vim.api.nvim_create_autocmd('TextYankPost', {
  callback = function()
    vim.hl.hl_op({ timeout = 150 })
  end,
})

--- Completion: opens while typing. Up/Down choose, Tab accepts (the first one if
--- none is chosen), Ctrl+E closes the list.
o.autocomplete = true
o.complete = 'o,.,w,b'
o.completeopt = 'menuone,noselect,popup,fuzzy'
o.pumheight = 10
map({ 'i', 's' }, '<Tab>', function()
  if vim.fn.pumvisible() == 1 then
    return vim.fn.complete_info({ 'selected' }).selected == -1 and '<C-n><C-y>' or '<C-y>'
  elseif vim.snippet.active({ direction = 1 }) then
    return '<Cmd>lua vim.snippet.jump(1)<CR>' -- next argument of an accepted call
  end
  return '<Tab>'
end, { expr = true })

--- Language servers. Built-in keys: grn rename, gra action, grr references, K docs.
local build = require('build')
map('n', '<leader>o', build.run, { desc = 'Build the project' })
map('n', '<leader>e', function() require('run').run() end, { desc = 'Build and run in the pane next to this one' })
map('n', '<leader>E', function() require('run').run(true) end, { desc = 'Same, but choose the program again (CMake)' })

local servers = {
  clangd = {
    bin = 'clangd',
    filetypes = { 'c', 'cpp' },
    root_dir = function(buf, use)
      local name = vim.api.nvim_buf_get_name(buf)
      local root = build.cmake_root(name) or vim.fs.root(buf, { 'compile_commands.json', '.clangd', '.git' })
      -- A system header opened with gd belongs to the project it came from.
      local open = vim.lsp.get_clients({ name = 'clangd' })[1]
      use(root or open and open.root_dir or vim.fs.dirname(name))
    end,
    -- clangd does not look into build/<preset>/ by itself.
    cmd = function(dispatchers, config)
      local cmd = { 'clangd' }
      local dir = config.root_dir and build.build_dir(config.root_dir, 'compile_commands.json')
      if dir then
        cmd[2] = '--compile-commands-dir=' .. dir
      end
      return vim.lsp.rpc.start(cmd, dispatchers, { cwd = config.root_dir })
    end,
  },
  slangd = {
    cmd = { 'slangd' },
    filetypes = { 'slang', 'hlsl' },
    root_markers = { '.slangd.json', 'build.zig', 'CMakeLists.txt', '.git' },
    settings = { slang = { inlayHints = { deducedTypes = true, parameterNames = true } } },
    -- Defines passed by the build go in .slangd.json: { "predefinedMacros": ["USE_RT=1"] }
    before_init = function(_, config)
      local file = (config.root_dir or vim.fn.getcwd()) .. '/.slangd.json'
      if vim.fn.filereadable(file) == 1 then
        local ok, project = pcall(vim.json.decode, table.concat(vim.fn.readfile(file), '\n'))
        if ok then
          config.settings.slang = vim.tbl_deep_extend('force', config.settings.slang, project)
        else
          vim.notify('Cannot read ' .. file, vim.log.levels.WARN)
        end
      end
    end,
  },
  zls = {
    cmd = { 'zls' },
    filetypes = { 'zig' },
    root_markers = { 'build.zig', '.git' },
    -- Errors on save need a "check" step in build.zig.
    settings = { zls = { build_on_save_args = { '-fincremental' } } },
  },
  rust_analyzer = { cmd = { 'rust-analyzer' }, filetypes = { 'rust' }, root_markers = { 'Cargo.toml', '.git' } },
  pyright = {
    cmd = { 'pyright-langserver', '--stdio' },
    filetypes = { 'python' },
    root_markers = { 'pyproject.toml', 'setup.py', '.git' },
    -- Use the project's uv environment.
    before_init = function(_, config)
      local python = (config.root_dir or vim.fn.getcwd()) .. '/.venv/bin/python'
      if vim.fn.executable(python) == 1 then
        config.settings.python.pythonPath = python
      end
    end,
    settings = { python = { analysis = { autoSearchPaths = true, diagnosticMode = 'openFilesOnly' } } },
  },
  texlab = { cmd = { 'texlab' }, filetypes = { 'tex', 'bib' }, root_markers = { 'latexmkrc', '.latexmkrc', '.git' } },
  ruff = { cmd = { 'ruff', 'server' }, filetypes = { 'python' }, root_markers = { 'ruff.toml', '.ruff.toml', 'pyproject.toml', '.git' } },
}
for name, config in pairs(servers) do
  if vim.fn.executable(config.bin or config.cmd[1]) == 1 then
    config.bin = nil
    vim.lsp.config(name, config)
    vim.lsp.enable(name)
  end
end

map('n', '<leader>t', function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = 'Show or hide types in the code' })

-- Also finds names without the prefix: vk::ImageMemoryBarrier2, vk.cmdDraw.
map('n', '<leader>k', function()
  local word = vim.fn.expand('<cword>')
  if word == '' then
    return
  end
  if not (word:find('^[vV]k%u') or word:find('^VK_')) then
    word = (word:find('^%u') and 'Vk' or 'vk') .. word:sub(1, 1):upper() .. word:sub(2)
  end
  vim.ui.open('https://docs.vulkan.org/refpages/latest/refpages/source/' .. word .. '.html')
end, { desc = 'Vulkan docs for this word' })

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    map('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf, desc = 'Go to definition' })
    map('n', '<leader>=', vim.lsp.buf.format, { buffer = ev.buf, desc = 'Format file' })
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client.name == 'clangd' then
      map('n', '<leader>h', function()
        client:request('textDocument/switchSourceHeader', { uri = vim.uri_from_bufnr(ev.buf) }, function(_, uri)
          if uri and uri ~= '' then
            vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(uri)))
          else
            vim.notify('No matching header or source')
          end
        end, ev.buf)
      end, { buffer = ev.buf, desc = 'Switch between header and source' })
    end
  end,
})

--- Format on save, only in projects that say how: a style file, or Zig, which has
--- one official style. Skip it once with :noautocmd write.
local styles = {
  c = { '.clang-format', '_clang-format' },
  cpp = { '.clang-format', '_clang-format' },
  rust = { 'rustfmt.toml', '.rustfmt.toml' },
  python = { 'ruff.toml', '.ruff.toml' },
}
local function has_style(buf)
  local ft, dir = vim.bo[buf].filetype, vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  if ft == 'zig' then
    return true
  end
  if styles[ft] and #vim.fs.find(styles[ft], { upward = true, path = dir }) > 0 then
    return true
  end
  if ft == 'python' then
    local project = vim.fs.find('pyproject.toml', { upward = true, path = dir })[1]
    return project and table.concat(vim.fn.readfile(project), '\n'):find('[tool.ruff', 1, true) ~= nil
  end
  return false
end
vim.api.nvim_create_autocmd('BufWritePre', {
  callback = function(ev)
    if has_style(ev.buf) then
      vim.lsp.buf.format({ bufnr = ev.buf, timeout_ms = 2000 })
    end
  end,
})

--- LaTeX
vim.g.tex_flavor = 'latex' -- also for chapters without \documentclass
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'tex', 'bib' },
  callback = function(ev)
    vim.wo.wrap = true
    vim.wo.linebreak = true
    map('n', '<leader>l', function() require('latex').build() end, { buffer = ev.buf, desc = 'Build and show PDF' })
  end,
})

--- Shaders: check with glslang after opening and saving. Files without a stage
--- in their name (.glsl) are only included by others, so they are not checked.
vim.filetype.add({ extension = { slang = 'slang', mesh = 'glsl', task = 'glsl' } })
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'slang',
  callback = function()
    vim.bo.commentstring = '// %s'
  end,
})
local glsl = vim.api.nvim_create_namespace('glslang')
vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
  pattern = { '*.vert', '*.frag', '*.comp', '*.geom', '*.tesc', '*.tese', '*.mesh', '*.task', '*.rgen', '*.rchit', '*.rmiss' },
  callback = function(ev)
    if vim.fn.executable('glslangValidator') == 0 then
      return
    end
    local file = vim.api.nvim_buf_get_name(ev.buf)
    vim.system({ 'glslangValidator', '--target-env', 'vulkan1.4', '-l', file }, { text = true, cwd = vim.fs.dirname(file) }, vim.schedule_wrap(function(res)
      if not vim.api.nvim_buf_is_valid(ev.buf) then
        return
      end
      local found = {}
      for path, nr, msg in ((res.stdout or '') .. (res.stderr or '')):gmatch('ERROR: ([^\n]-):(%d+): ([^\n]+)') do
        if path == file and not msg:find('compilation terminated', 1, true) then
          found[#found + 1] = { lnum = math.max(tonumber(nr) - 1, 0), col = 0, message = msg, source = 'glslang' }
        end
      end
      vim.diagnostic.set(glsl, ev.buf, found)
    end))
  end,
})

-- Short messages at the end of lines. Resting on a line shows the full one in a
-- small window, because long C++ and Zig errors do not fit.
vim.diagnostic.config({
  virtual_text = { current_line = false },
  severity_sort = true,
  float = { scope = 'line', focus = false, header = '', max_width = 90 },
})
vim.api.nvim_create_autocmd('CursorHold', {
  callback = function()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_get_config(win).relative ~= '' then
        return -- keep an open window, such as the docs from K
      end
    end
    vim.diagnostic.open_float()
  end,
})

--- Key hints: wait after Space, g, s, [ or ] to see what can follow.
local clue = require('mini.clue')
clue.setup({
  triggers = {
    { mode = { 'n', 'x' }, keys = '<Leader>' },
    { mode = { 'n', 'x' }, keys = 'g' },
    { mode = { 'n', 'x' }, keys = 's' },
    { mode = 'n', keys = '[' },
    { mode = 'n', keys = ']' },
  },
  clues = { clue.gen_clues.g(), clue.gen_clues.square_brackets() },
  window = { delay = 400, config = { width = 'auto' } },
})
