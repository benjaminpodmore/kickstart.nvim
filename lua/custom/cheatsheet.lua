local M = {}

local path = vim.fn.stdpath 'config' .. '/cheatsheet.md'

local groups = {
  {
    title = 'File Navigation (Telescope)',
    match = function(k)
      local c = vim.fn.keytrans(k)
      return c:match '^<Space>s' ~= nil or c == '<Space><Space>' or c == '<Space>/'
    end,
  },
  {
    title = 'Windows & Splits',
    match = function(k)
      return vim.fn.keytrans(k):match '^<C%-[hjkl]>$' ~= nil
    end,
  },
  {
    title = 'Misc',
    match = function(k)
      return vim.fn.keytrans(k):match '^<Space>' ~= nil
    end,
  },
}

local static = [[
---

## LSP

| Key | Action |
|-----|--------|
| `grd` | Go to definition |
| `grr` | Find all references |
| `gri` | Go to implementation |
| `grt` | Go to type definition |
| `grn` | Rename symbol |
| `gra` | Code action |
| `grD` | Go to declaration |
| `gO` | Symbols in file |
| `gW` | Symbols in workspace |
| `[d` / `]d` | Prev / next diagnostic |
| `<leader>th` | Toggle inlay hints |
| `K` | Hover documentation |
| `<C-t>` | Jump back after goto |

---

## Completion (blink.cmp)

| Key | Action |
|-----|--------|
| `<C-n>` / `<C-p>` | Next / prev suggestion |
| `<C-y>` | Accept |
| `<C-e>` | Dismiss |
| `<C-space>` | Open menu / docs |
| `<C-k>` | Toggle signature help |

---

## Surround (mini.surround)

| Key | Action |
|-----|--------|
| `saiw)` | Add `()` around word |
| `sd'` | Delete surrounding `'` |
| `sr)'` | Replace `)` with `'` |

---

## Text Objects

`v`/`c`/`d`/`y` + `i`/`a` + delimiter:

| Object | Meaning |
|--------|---------|
| `i(` / `a(` | Inside / around `()` |
| `i"` / `a"` | Inside / around `""` |
| `i{` / `a{` | Inside / around `{}` |
| `if` / `af` | Inside / around function (mini.ai) |

---

## Useful Vim

| Key | Action |
|-----|--------|
| `*` / `#` | Search word under cursor fwd / back |
| `<C-o>` / `<C-i>` | Jump back / forward in jump list |
| `gf` | Open file under cursor |
| `%` | Jump to matching bracket |
| `J` | Join line below |
| `zz` | Centre cursor on screen |
| `gu` / `gU` | Lowercase / uppercase selection |
]]

local function fmt_key(lhs)
  return vim.fn.keytrans(lhs):gsub('<Space>', '<leader>')
end

local function build_section(title, maps)
  local lines = { '## ' .. title, '', '| Key | Action |', '|-----|--------|' }
  for _, m in ipairs(maps) do
    lines[#lines + 1] = ('| `%s` | %s |'):format(fmt_key(m.lhs), m.desc)
  end
  lines[#lines + 1] = ''
  return table.concat(lines, '\n')
end

function M.generate()
  local raw = vim.api.nvim_get_keymap 'n'
  for _, m in ipairs(vim.api.nvim_get_keymap 'v') do
    local dup = false
    for _, n in ipairs(raw) do
      if n.lhs == m.lhs then
        dup = true
        break
      end
    end
    if not dup then
      raw[#raw + 1] = m
    end
  end

  local maps = vim.tbl_filter(function(m) return m.desc and m.desc ~= '' end, raw)

  local used = {}
  local parts = { '# Neovim Cheat Sheet', '', '**Leader = `<leader>`**', '', '---', '' }

  for _, group in ipairs(groups) do
    local matched = {}
    for _, m in ipairs(maps) do
      if not used[m.lhs] and group.match(m.lhs) then
        matched[#matched + 1] = m
        used[m.lhs] = true
      end
    end
    if #matched > 0 then
      table.sort(matched, function(a, b) return a.lhs < b.lhs end)
      parts[#parts + 1] = build_section(group.title, matched)
      parts[#parts + 1] = '---'
      parts[#parts + 1] = ''
    end
  end

  parts[#parts + 1] = static

  local f = io.open(path, 'w')
  if not f then
    vim.notify('cheatsheet: cannot write ' .. path, vim.log.levels.ERROR)
    return
  end
  f:write(table.concat(parts, '\n'))
  f:close()
end

function M.show()
  if vim.fn.filereadable(path) == 0 then
    M.generate()
  end

  local buf = vim.api.nvim_create_buf(false, true)
  local width = math.floor(vim.o.columns * 0.85)
  local height = math.floor(vim.o.lines * 0.85)

  vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = 'minimal',
    border = 'rounded',
  })

  local function load()
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn.readfile(path))
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = 'markdown'
  end

  load()

  vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = buf, silent = true })
  vim.keymap.set('n', 'r', function()
    M.generate()
    load()
    vim.notify('Cheatsheet refreshed', vim.log.levels.INFO)
  end, { buffer = buf, silent = true })
end

return M
