-- Vesper: grey keywords, peach names, mint strings. No background, so the
-- terminal's transparency shows through.
vim.cmd.highlight('clear')
vim.g.colors_name = 'vesper'

local fg, soft, dim, line, bg = '#ffffff', '#a0a0a0', '#7e7e7e', '#282828', '#101010'
local peach, mint, red, blue = '#ffc799', '#99ffe4', '#ff8080', '#aca1cf'

local groups = {
  -- editor
  Normal = { fg = fg },
  NormalFloat = { fg = fg, bg = bg },
  FloatBorder = { fg = peach, bg = bg },
  LineNr = { fg = '#505050' },
  CursorLineNr = { fg = peach },
  CursorLine = { bg = '#1c1c1c' },
  ColorColumn = { bg = '#1c1c1c' },
  MCursor = { fg = bg, bg = mint },
  Visual = { bg = '#3a3a3a' },
  Search = { fg = bg, bg = '#e6b99d' },
  CurSearch = { fg = bg, bg = peach },
  IncSearch = { link = 'CurSearch' },
  MatchParen = { fg = peach, bold = true },
  NonText = { fg = '#505050' },
  EndOfBuffer = { fg = line },
  WinSeparator = { fg = line },
  StatusLine = { fg = soft, bg = line },
  StatusLineNC = { fg = dim, bg = line },
  TabLine = { fg = dim },
  TabLineFill = {},
  TabLineSel = { fg = bg, bg = peach },
  Folded = { fg = dim, bg = '#1c1c1c' },
  Directory = { fg = peach },
  Title = { fg = peach, bold = true },
  Question = { fg = mint },
  MoreMsg = { fg = mint },
  ErrorMsg = { fg = red },
  WarningMsg = { fg = peach },
  Pmenu = { fg = soft, bg = '#1c1c1c' },
  PmenuSel = { fg = fg, bg = '#3a3a3a' },
  PmenuMatch = { fg = peach },
  PmenuMatchSel = { fg = peach },
  PmenuThumb = { bg = '#505050' },

  QuickFixLine = { bg = line },
  qfFileName = { fg = peach },
  qfLineNr = { fg = dim },

  -- code
  Comment = { fg = dim },
  Keyword = { fg = soft },
  Statement = { fg = soft },
  PreProc = { fg = soft },
  Operator = { fg = soft },
  Delimiter = { fg = soft },
  Function = { fg = peach },
  Type = { fg = peach },
  Constant = { fg = peach },
  Special = { fg = peach },
  String = { fg = mint },
  Identifier = { fg = fg },
  Error = { fg = red },
  Todo = { fg = bg, bg = peach },
  Underlined = { fg = blue, underline = true },
  ['@variable'] = { fg = fg },
  ['@variable.builtin'] = { fg = soft },
  ['@module'] = { fg = fg },
  ['@constructor'] = { fg = peach },
  ['@function.builtin'] = { fg = peach },
  ['@type.builtin'] = { fg = peach },
  ['@markup.raw'] = { fg = mint },
  ['@markup.link.url'] = { fg = blue, underline = true },

  -- diagnostics and diffs
  DiagnosticError = { fg = red },
  DiagnosticWarn = { fg = '#e6b99d' },
  DiagnosticInfo = { fg = blue },
  DiagnosticHint = { fg = dim },
  DiagnosticOk = { fg = mint },
  Added = { fg = mint },
  Changed = { fg = peach },
  Removed = { fg = red },
  GitSignsAdd = { fg = mint },
  GitSignsChange = { fg = peach },
  GitSignsDelete = { fg = red },
  DiffAdd = { bg = '#16302a' },
  DiffChange = { bg = '#2b241d' },
  DiffDelete = { fg = red, bg = '#331d1d' },
  DiffText = { bg = '#4d3d2e' },
}
for name, hl in pairs(groups) do
  vim.api.nvim_set_hl(0, name, hl)
end
