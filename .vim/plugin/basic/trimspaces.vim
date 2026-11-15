if !exists("g:trim_spaces")
	let g:trim_spaces = 1
endif
if !exists("g:trim_spaces_ignore")
	let g:trim_spaces_ignore = []
endif

" newline - ensure this message is seen/not overwritten by the :w message
" ... except for ui2 pager, where all are visible
function! s:nl() abort
	if !exists('s:nl_str')
		let s:nl_str = has('nvim') && luaeval("require'vim._core.ui2'.wins.pager") != 0
		\ ? ''
		\ : "\n"
	endif
	return s:nl_str
endfunction

function! TrimSpaces() range
	if g:trim_spaces == 0 || get(b:, 'trim_spaces', 1) == 0 || get(w:, 'trim_spaces', 1) == 0
		return
	endif

	let full = expand("%:p")
	for path in g:trim_spaces_ignore
		if stridx(full, path) == 0
			if &verbose > 0
				echo "Not stripping spaces - ignore path matches" . s:nl()
			endif
			return
		endif
	endfor

	if a:firstline == a:lastline
		" no way to detect missing range,
		" so assume this instead
		let range = '%'
	else
		let range = a:firstline .. ',' .. a:lastline
	endif

	let where = getcurpos()
	exe 'keeppatterns' range 's/\s\+$//e'
	let jumped = getcurpos()

	let lnum = 1
	let col = 2
	let off = 3

	if where[lnum] != jumped[lnum] || where[col] != jumped[col]
		echo "Stripped whitespace" . s:nl()
	endif
	call cursor(where[lnum], where[col], where[off])
endfunction

augroup TrimSpaces
	autocmd!
	autocmd BufWritePre * call TrimSpaces()
	autocmd BufNewFile *.org let b:trim_spaces = 0
augroup END

command! -bar -complete=command -nargs=+ NoTrim
			\ let s:save = g:trim_spaces |
			\ let g:trim_spaces = 0 |
			\ <args> |
			\ let g:trim_spaces = s:save
