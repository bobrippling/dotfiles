let s:root = "."

function! s:bggrep_cmd(mode)
	if a:mode == 0
		let search = expand("<cword>")
	elseif a:mode == 1
		let boundary = '\b'
		let search = boundary . expand("<cword>") . boundary
	elseif a:mode == 2
		let search = substitute(@/, '\\<\|\\>', '\\b', 'g')
	endif

	" we shellescape as this is a mapping,
	" not where the user is typing a shell command:
	let search = shellescape(search)
	" and avoid the usual vim :... bits:
	let search = escape(search, "%# ")

	let type = qf#loc_list_open() ? "l" : ""

	let dir = shellescape(fileprops#dirname(v:count))

	if has('win32')
		" hack around unexpected cmdline arg parsing (when unix is expected)
		let search = shellescape(search)
	endif

	" can't use ^R^W - this does a partial complete, so if we have "\b" and the
	" word starts with "b", it'll fill in the rest, e.g. "\buffer\b"
	"                                                       ^~~~~
	return ":\<C-U>Bg" . type . "grep " . search . " " . dir . "\<CR>"
endfunction

function! s:bggrep_populate()
	if v:count == 0
		let dir = "."
	else
		" 1g/ --> Bggrep '<cursor>' %:h
		" 2g/ --> Bggrep '<cursor>' %:h:h
		let dir = "%" . repeat(":h", v:count)
	endif

	return ":\<C-U>Bggrep -i ' " . dir . repeat("\<Left>", len(dir) + 2) . "'"
endfunction

function! s:bggrep_curmove(cmdline, off)
  " move cursor between end-of-search-str and end-of-options (`-i`)
	try
		let [first_arg, start, end] = matchstrpos(a:cmdline, '\vBg\S+\s+\zs\S+\ze\s*')
		"                                                     Bggrep     arg-or-flag
		"                                                                ^ \zs
	catch /^E688/
		" no match
		return 0
	endtry
	if start is -1 && end is -1
		return 0
	endif
	let start += a:off
	let end += a:off

	let cursor = getcmdpos() - 1

	if first_arg !~ '^-'
		let post_cmd_idx = start - 1
		let s:save_cmdpos = cursor + 2 " +2 for the " -"

		" want to move the cursor to post_cmd_idx and insert the option hyphen
		return repeat("\<Left>", cursor - post_cmd_idx) . " -"
	endif

	if cursor >= end + 1
		let s:save_cmdpos = cursor
		let whitespace = len(matchstr(first_arg, '\v\s+$'))
		return repeat("\<Left>", cursor - end + whitespace)
	else
		let saved = get(s:, 'save_cmdpos', -1)
		if saved == -1 || saved < cursor
			return
		endif
		return repeat("\<Right>", saved - cursor)
	endif
endfunction

function! s:bggrep_moreslash()
	" add another `/` on the pinpoint path (`:Fs %:h:h/a/xyz.vim` + C-Q -> `:Fs %:h:h/a//xyz.vim`)
	" or with a * if it's not pinpoint
	let cmdline = getcmdline()
	let p = getcmdpos() - 1

	let slash = strridx(cmdline[:p], '/')
	if slash == -1
		" add ./ at the start of the term
		let anchor = p
		let p -= 1
		while p > 0 && cmdline[p] =~ '\S'
			let p -= 1
		endwhile
		if p == 0
			return ''
		endif
		" cmdline[p] is a space, add a './' here
		let off = anchor - p - 1
		let ins = "./"
	else
		let off = p - slash
		if cmdline[:p] =~ '\C\v<[A-Z][a-z]+\s'
			" assume pinpoint
			let ins = "/"
		else
			let ins = "/*"
		endif
	endif

	return repeat("\<Left>", off) . ins . repeat("\<Right>", off)
endfunction

nnoremap <silent> <expr> <leader>g <SID>bggrep_cmd(1)
nnoremap <silent> <expr> <leader>G <SID>bggrep_cmd(0)
nnoremap <silent> <expr> g<leader>g <SID>bggrep_cmd(2)

vnoremap g/ <Esc>'</\%V
nnoremap <expr> g/ <SID>bggrep_populate()

cnoremap <expr> <C-Q> <SID>bggrep_moreslash()

if !exists('g:ctrlb_handlers')
	let g:ctrlb_handlers = []
endif
if index(g:ctrlb_handlers, function('s:bggrep_curmove')) is -1
	let g:ctrlb_handlers += [function('s:bggrep_curmove')]
endif
