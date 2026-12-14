-- tangle.lua を動かすための最小の init。
-- nvim の設定（config/nvim）も org から書き出すので、その設定を読まずに起動する。
-- orgmode は dpp がインストールした場所から読む。
-- org のパーサーは orgmode のディレクトリに置く（なければ orgmode が初回にビルドして入れる）。
-- dpp の state ごとに作り直される ~/.cache/dpp/nvim/.dpp のパーサーは使わない。

local dpp_dir = vim.fn.expand('~/.cache/dpp')
local orgmode_dir = dpp_dir .. '/repos/github.com/nvim-orgmode/orgmode'

if vim.fn.isdirectory(orgmode_dir) == 0 then
  io.stdout:write(('orgmode が見つかりません（%s）。先に nvim を起動して dpp にインストールさせてください。\n'):format(orgmode_dir))
  vim.cmd('cquit 2')
end

vim.opt.runtimepath:prepend(orgmode_dir)

require('orgmode').setup({})

-- tangle のたびに出る件数の表示を消す。警告とエラーはそのまま出す。
require('orgmode.utils').echo_info = function() end
