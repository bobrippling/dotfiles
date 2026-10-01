if !has("nvim")
	" undotree is in plugs.vim
	finish
endif

function! s:lazy_pack(pack, cmd, args, bang, mods) abort
	execute 'delcommand' a:cmd
	execute 'packadd' a:pack
	execute a:mods a:cmd . a:bang a:args
endfunction

command! -bar -bang -nargs=* Undotree
\ call s:lazy_pack('nvim.undotree', 'Undotree', <q-args>, '<bang>', '<mods>')

" :DiffTool a/ b/
" :=require'difftool'.open('a', 'b', {['rename.detect'] = true})
command! -bar -bang -nargs=* -complete=file DiffTool
\ call s:lazy_pack('nvim.difftool', 'DiffTool', <q-args>, '<bang>', '<mods>')
