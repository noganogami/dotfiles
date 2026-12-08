set autoindent
set number
set confirm
set clipboard=unnamed
set cursorline

set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
autocmd! BufNewFile,BufRead *.vim,*.ts,*.tsx,*.js,*.vue setlocal tabstop=2 shiftwidth=2 softtabstop=2

set wildmenu
set history=5000

set list
set listchars=tab:>-

set hlsearch
set ignorecase
set smartcase

nnoremap [b <Cmd>bprev<CR>
nnoremap ]b <Cmd>bnext<CR>

nnoremap <C-l> gt
nnoremap <C-h> gT

nnoremap j gj
nnoremap k gk
vnoremap j gj
vnoremap k gk

inoremap <C-a> <Home>
inoremap <C-e> <End>
inoremap <C-f> <Right>
inoremap <C-b> <Left>

cnoremap <C-a> <Home>
cnoremap <C-u> <C-e><C-u>
cnoremap <C-b> <Space><BS><Left>
cnoremap <C-f> <Space><BS><Right>

let mapleader = "\<Space>"

autocmd! TextYankPost * :call yankukku#Yank()

let g:use_dpp = 1 " Change to 1 to use dpp.vim
let g:denops#plugin#wait_timeout = 60000
let g:denops#server#wait_timeout = 60000
let g:denops#debug = 0
let g:denops_server_deno_args = ['--no-check']
if get(g:, 'use_dpp', 0)
  execute 'source' $"{'<sfile>'->expand()->fnamemodify(':h')}/dpp.vim"
else
  execute 'source' $"{'<sfile>'->expand()->fnamemodify(':h')}/dein.vim"
endif

lua require('config.treesitter')

filetype plugin indent on
syntax enable

" /dev/null は他プロセスの書き込みで更新時刻が変わるため、変更確認(W11)の対象から外す
augroup ignore_devnull_change
  autocmd!
  autocmd FileChangedShell /dev/null let v:fcs_choice = ''
augroup END
