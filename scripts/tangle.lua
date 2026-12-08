-- org ファイルのソースブロックを nvim-orgmode の tangle で書き出す。
--
--   ORG_FILES="org/a.org org/b.org" nvim --headless -c "luafile scripts/tangle.lua"
--
-- ORG_TANGLE_CHECK=1 のときは書き出した結果を現在のファイルと比べ、差分を表示して元に戻す。
-- 差分があれば終了コード 1 で終わる。
--
-- nvim-orgmode の tangle は書き出し先を「今開いているバッファ」基準で解決するため、
-- org ファイルを 1 つずつ開いてから実行する。
-- また末尾の改行を付けず :shebang にも対応していないので、書き出した後に補う。

local files = vim.split(vim.env.ORG_FILES or '', '%s+', { trimempty = true })
local check = vim.env.ORG_TANGLE_CHECK == '1'

local function say(msg)
  io.stdout:write(msg, '\n')
end

local function read(path)
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  return { lines = vim.fn.readfile(path, 'b'), perm = vim.fn.getfperm(path) }
end

local function collect_targets(file)
  local targets = {}
  for _, block in ipairs(file:get_blocks()) do
    if block:is_src_block() then
      local info = block:get_tangle_info()
      if info.tangle then
        targets[vim.fn.resolve(vim.fn.fnamemodify(info.filename, ':p'))] = true
      end
    end
  end
  return targets
end

local function normalize(path)
  local lines = vim.fn.readfile(path, 'b')
  if lines[#lines] ~= '' then
    table.insert(lines, '')
  end
  vim.fn.writefile(lines, path, 'b')
  if (lines[1] or ''):match('^#!') then
    vim.fn.setfperm(path, 'rwxr-xr-x')
  end
end

local function restore(path, before)
  if before then
    vim.fn.writefile(before.lines, path, 'b')
    vim.fn.setfperm(path, before.perm)
  else
    vim.fn.delete(path)
  end
end

local function run()
  if #files == 0 then
    error('ORG_FILES が空です')
  end
  local Tangle = require('orgmode.babel.tangle')
  local drifted = {}

  for _, path in ipairs(files) do
    vim.cmd.edit(vim.fn.fnameescape(path))
    local file = require('orgmode').files:get(vim.fn.fnamemodify(path, ':p'))
    local targets = collect_targets(file)

    local before = {}
    for target in pairs(targets) do
      before[target] = read(target)
    end

    Tangle:new({ file = file }):tangle()

    for target in pairs(targets) do
      normalize(target)
      local after = read(target)
      local old = before[target]
      local changed = not old
        or table.concat(old.lines, '\n') ~= table.concat(after.lines, '\n')
        or old.perm ~= after.perm
      if changed then
        table.insert(drifted, target)
        if check then
          local old_text = old and table.concat(old.lines, '\n') or ''
          local diff = vim.diff(old_text, table.concat(after.lines, '\n'), { ctxlen = 2 })
          say(('--- %s（-: 現在のファイル、+: %s から生成した内容）'):format(target, path))
          if diff ~= '' then
            say(diff)
          end
          if old and old.perm ~= after.perm then
            say(('権限: %s -> %s'):format(old.perm, after.perm))
          end
        end
      end
      if check then
        restore(target, before[target])
      end
    end
  end

  if check then
    if #drifted > 0 then
      say('org と一致しないファイルがあります。org 側を直すか、just tangle で上書きしてください。')
      return 1
    end
    say('すべての書き出し先が org と一致しています。')
  else
    for _, target in ipairs(drifted) do
      say('更新: ' .. vim.fn.fnamemodify(target, ':~:.'))
    end
  end
  return 0
end

local ok, result = pcall(run)
if not ok then
  say('tangle に失敗しました: ' .. tostring(result))
  vim.cmd('cquit 2')
elseif result ~= 0 then
  vim.cmd('cquit ' .. result)
else
  vim.cmd('qa!')
end
