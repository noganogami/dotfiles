-- org ファイルのソースブロックを nvim-orgmode の tangle で書き出す。
--
--   ORG_FILES="org/a.org org/b.org" nvim --headless --clean -n -u scripts/tangle-init.lua -c "luafile scripts/tangle.lua"
--
-- まず全部の書き出し先について org から作る内容を求め、ファイルはいったん元に戻す。
-- そのうえで、書き出し先が前回書き出した内容から直接書き換えられていれば、何も書かずに止まる
-- （終了コード 1）。ORG_TANGLE_FORCE=1 のときは書き換えを捨てて書き出す。
-- 前回書き出した内容は .git/org-tangle-state.json に記録し、記録がなければ HEAD の版と比べる。
--
-- ORG_TANGLE_CHECK=1 のときは書き出さず、org と一致しないファイルの差分を表示する。
-- 一致しないファイルがあれば終了コード 1 で終わる。
--
-- nvim-orgmode の tangle は書き出し先を「今開いているバッファ」基準で解決するため、
-- org ファイルを 1 つずつ開いてから実行する。
-- また末尾の改行を付けず :shebang にも対応していないので、書き出した後に補う。

local files = vim.split(vim.env.ORG_FILES or '', '%s+', { trimempty = true })
local check = vim.env.ORG_TANGLE_CHECK == '1'
local force = vim.env.ORG_TANGLE_FORCE == '1'

local function say(msg)
  io.stdout:write(msg, '\n')
end

local function git(args, stdin)
  local result = vim.system(vim.list_extend({ 'git' }, args), { stdin = stdin, text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  return vim.trim(result.stdout)
end

local function read(path)
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  return { lines = vim.fn.readfile(path, 'b'), perm = vim.fn.getfperm(path) }
end

local function text(content)
  return table.concat(content.lines, '\n')
end

local function blob_id(content)
  return git({ 'hash-object', '--stdin' }, text(content))
end

local function write(path, content)
  vim.fn.mkdir(vim.fn.fnamemodify(path, ':h'), 'p')
  vim.fn.writefile(content.lines, path, 'b')
  vim.fn.setfperm(path, content.perm)
end

local function restore(path, before)
  if before then
    write(path, before)
  else
    vim.fn.delete(path)
  end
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

local function normalized_output(path)
  local lines = vim.fn.readfile(path, 'b')
  if lines[#lines] ~= '' then
    table.insert(lines, '')
  end
  local perm = vim.fn.getfperm(path)
  if (lines[1] or ''):match('^#!') then
    perm = 'rwxr-xr-x'
  end
  return { lines = lines, perm = perm }
end

local root = git({ 'rev-parse', '--show-toplevel' })
local state_path = vim.fn.fnamemodify(git({ 'rev-parse', '--git-path', 'org-tangle-state.json' }) or '', ':p')

local function load_state()
  if vim.fn.filereadable(state_path) == 0 then
    return {}
  end
  local ok, decoded = pcall(vim.json.decode, table.concat(vim.fn.readfile(state_path), '\n'))
  return ok and decoded or {}
end

local function relative(path)
  return path:sub(#root + 2)
end

-- 前回書き出した内容の blob id。記録がなければ HEAD の版を使う。
local function baseline_id(state, path)
  return state[relative(path)] or git({ 'rev-parse', '--verify', '--quiet', 'HEAD:' .. relative(path) })
end

local function show_diff(entry, label)
  local old = entry.before and text(entry.before) or ''
  say(('--- %s（%s。-: 現在のファイル、+: %s から生成した内容）'):format(relative(entry.path), label, entry.org))
  local diff = vim.diff(old, text(entry.output), { ctxlen = 2 })
  if diff ~= '' then
    say(diff)
  end
  if entry.before and entry.before.perm ~= entry.output.perm then
    say(('権限: %s -> %s'):format(entry.before.perm, entry.output.perm))
  end
end

-- いくつもの org が同じファイルへ書き出すときは、ORG_FILES の順に空行 1 行をはさんでつなげる。
local function merge_by_path(entries)
  local merged, by_path = {}, {}
  for _, entry in ipairs(entries) do
    local first = by_path[entry.path]
    if first then
      vim.list_extend(first.output.lines, entry.output.lines)
      first.org = first.org .. '、' .. entry.org
    else
      by_path[entry.path] = entry
      table.insert(merged, entry)
    end
  end
  table.sort(merged, function(a, b)
    return a.path < b.path
  end)
  return merged
end

local function compute_outputs()
  local Tangle = require('orgmode.babel.tangle')
  local entries = {}
  for _, org in ipairs(files) do
    vim.cmd.edit(vim.fn.fnameescape(org))
    local file = require('orgmode').files:get(vim.fn.fnamemodify(org, ':p'))
    local targets = collect_targets(file)
    local before = {}
    for target in pairs(targets) do
      before[target] = read(target)
    end
    local ok, err = pcall(function()
      Tangle:new({ file = file }):tangle()
      for target in pairs(targets) do
        table.insert(entries, { path = target, org = org, before = before[target], output = normalized_output(target) })
      end
    end)
    for target in pairs(targets) do
      restore(target, before[target])
    end
    if not ok then
      error(err, 0)
    end
  end
  return merge_by_path(entries)
end

local function run()
  if #files == 0 then
    error('ORG_FILES が空です')
  end
  if not root then
    error('git リポジトリの中で実行してください')
  end

  local state = load_state()
  local changed, edited = {}, {}
  for _, entry in ipairs(compute_outputs()) do
    entry.output_id = blob_id(entry.output)
    local same = entry.before and text(entry.before) == text(entry.output) and entry.before.perm == entry.output.perm
    if not same then
      table.insert(changed, entry)
      if entry.before and blob_id(entry.before) ~= baseline_id(state, entry.path) then
        entry.edited = true
        table.insert(edited, entry)
      end
    end
    state[relative(entry.path)] = entry.output_id
  end

  if check then
    for _, entry in ipairs(changed) do
      show_diff(entry, entry.edited and 'ファイルが直接書き換えられている' or 'org の変更をまだ書き出していない')
    end
    if #changed > 0 then
      say('org と一致しないファイルがあります。')
      if #edited > 0 then
        say('直接の書き換えは org に反映してから just tangle してください（捨てるなら just tangle-force）。')
      end
      return 1
    end
    say('すべての書き出し先が org と一致しています。')
    return 0
  end

  if #edited > 0 and not force then
    for _, entry in ipairs(edited) do
      show_diff(entry, 'ファイルが直接書き換えられている')
    end
    say('前回の書き出しの後に直接書き換えられたファイルがあるので、何も書き出していません。')
    say('書き換えを org に反映してから just tangle してください。書き換えを捨てるなら just tangle-force を使ってください。')
    return 1
  end

  for _, entry in ipairs(changed) do
    write(entry.path, entry.output)
    say((entry.edited and '上書き（直接の書き換えを破棄）: ' or '更新: ') .. relative(entry.path))
  end
  vim.fn.writefile({ vim.json.encode(state) }, state_path)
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
