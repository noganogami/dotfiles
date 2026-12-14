function! preserve#Preserve(command)
    let l:search = getreg('/')
    let l:view = winsaveview()
    execute 'keepjumps ' a:command
    call winrestview(l:view)
    call setreg('/', l:search)
endfunction
