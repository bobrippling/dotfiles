if has('win32')
	if executable('grep')
		let &grepprg = 'grep -HInr $*'
	endif

	if executable('bash')
		set shell=bash
		set shellcmdflag=-c
	endif

	set shellslash
endif

if has("win32") || has("win32unix")
	" fix bug from:
	" https://github.com/git-for-windows/git/issues/3662
	" https://github.com/vim/vim/issues/6040
	tnoremap <S-space> <space>
endif
