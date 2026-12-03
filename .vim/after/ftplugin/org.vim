" disable "first-only" "-" comment
" enable for -[], to mirror the orgzly app
setl comments-=fb:-
setl comments+=n:-,n:[,n:]

setl foldtext=OrgFoldText()
setl fillchars-=fold:-

function! OrgFoldText() abort
	let l = getline(v:foldstart)
	let stars = substitute(l, ' .*', '', '')
	let l = substitute(l, '^\*\+ *', '', '')

	let more = '     '

	for i in range(v:foldstart, v:foldend)
		if foldlevel(i) > v:foldlevel
			let more = ' ... '
			break
		endif
	endfor

	return stars . more . l
endfunction

function! OrgSearchNote() abort
	let t = getcmdtype()
	let sol = '^\*.*'

	if t ==# '/'
		let at = getcmdpos() - 1
		return "\<Home>" . sol . repeat("\<Right>", at)
	elseif t ==# ':'
		return sol
	endif
endfunction

function! OrgFixHl()
	" this doesn't get applied after org syntax load, so:
	hi clear orgStrikethrough
endfunction
call timer_start(1, {->OrgFixHl()})

iabbrev <buffer> <expr> DONE getline('.') =~ '^\*' ? "\<Esc>gzc2wXi" : 'DONE'
cnoremap <buffer> <expr> <C-o> OrgSearchNote()
" ^ can't cabbrev: C-O isn't a word

imap <buffer> <expr> * getpos('.')[2] == 1 ? "\<C-V>*\<Esc>gzia" : '*'
