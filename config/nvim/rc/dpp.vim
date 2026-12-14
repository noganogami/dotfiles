let s:default_runtimepath = &runtimepath

let s:dpp_dir = expand('~/.cache/dpp')
if !isdirectory(s:dpp_dir)
  call mkdir(s:dpp_dir, 'p')
endif

function! s:clone(repo)
  let l:dir = s:dpp_dir . '/repos/github.com/' . a:repo
  if !isdirectory(l:dir)
    execute '!git clone https://github.com/' . a:repo l:dir
  endif
  execute 'set runtimepath^=' . l:dir
endfunction

call s:clone('vim-denops/denops.vim')
call s:clone('Shougo/dpp.vim')
call s:clone('Shougo/dpp-protocol-git')
call s:clone('Shougo/dpp-ext-installer')
call s:clone('Shougo/dpp-ext-toml')
call s:clone('Shougo/dpp-ext-lazy')

let s:dpp_config_path = expand('<sfile>:h:h') . '/dpp/config.ts'

function! s:dpp_ready() abort
  let l:not_installed = dpp#sync_ext_action('installer', 'getNotInstalled')
  if !empty(l:not_installed)
    echomsg 'dpp: installing missing plugins...'
    call dpp#async_ext_action('installer', 'install')
    return
  endif

  try
    call config#ddu#init()
    echomsg 'dpp: ddu initialized.'
  catch /^Vim\%((\a\+)\)\=:E117: Unknown function: config#ddu#init$/
    echomsg 'dpp: ddu is not ready yet (config#ddu#init not found).'
  catch
    echomsg 'dpp: error during ddu initialization: ' . v:exception
  endtry
endfunction

if dpp#min#load_state(s:dpp_dir)
  autocmd User DenopsReady
  \ echomsg 'dpp: making state...' |
  \ call dpp#make_state(s:dpp_dir, s:dpp_config_path)
else
  autocmd User DenopsReady call s:on_denops_ready()
endif

function! s:on_denops_ready() abort
  if !empty(dpp#check_files(s:dpp_dir))
    echomsg 'dpp: config changed, making state...'
    call dpp#make_state(s:dpp_dir, s:dpp_config_path)
    return
  endif
  call s:dpp_ready()
endfunction

for s:path in split(s:default_runtimepath, ',')
  if index(split(&runtimepath, ','), s:path) < 0
    execute 'set runtimepath+=' . fnameescape(s:path)
  endif
endfor

autocmd User Dpp:makeStatePost call s:dpp_ready()
autocmd User Dpp:extActionPost:installer:install call s:dpp_ready()

command! DppInstall call dpp#async_ext_action('installer', 'install')
command! DppUpdate call dpp#async_ext_action('installer', 'update')
command! DppCache call system('deno cache ' . s:dpp_config_path)
execute 'command! DppMakeState call dpp#make_state("' . s:dpp_dir . '", "' . s:dpp_config_path . '")'
