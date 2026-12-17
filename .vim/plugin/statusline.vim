function! StatusLine()
	let is_curwin = "g:actual_curwin == win_getid()"
	let has_reeval = has("nvim") || (v:version >= 900 || has("patch2854")) " %{%...%}

	if has_reeval
		let file_highlight = s:add_nc_hl('StatusLineFile', is_curwin)
		let restore_hl = s:add_nc_hl('StatusLine', is_curwin)
	else
		let file_highlight = ""
		let restore_hl = ''
	endif

	let s = ""

	let s .= " "
	let s .= "%<" " truncate here if too long
	let s .= file_highlight
		let s .= "%f" " filename
	let s .= restore_hl

	let s .= "%m" " 'modified'
	let s .= "%r" " 'readonly'
	let s .= "%h" " help buffer flag
	let s .= "%w" " preview window flag

	let s .= " "
	let s .= has_reeval ? s:add_nc_hl('StatusLineFlags', is_curwin) : ''
		let s .= "%y" " 'filetype'
		let s .= "%{StatusLineBuftype()}" " 'fileformat'
		let s .= "[%{&ff}]" " 'fileformat'
		let s .= "%{StatusLineEnc()}" " 'fileformat'
		let s .= "[%n%{StatusLineBufCount()}]" " buffer number
		if exists("*SuperSleuthIndicator")
			let s .= "[%{SuperSleuthIndicator()}]"
		endif
		let s .= "%{&spell ? 'S' : ''}"
		let s .= "%{exists('w:quickfix_title') ? ' ' . w:quickfix_title : ''}"
	let s .= restore_hl

	let exists_showcmdloc = exists('+showcmdloc')
	if has_reeval && exists_showcmdloc && &ch == 0
		let s .= '%{%' . is_curwin . ' ? "%#StatusLineMode#" .. StatusLineMode() : ""%}'
		let s .= restore_hl
	endif

	let s .= has_reeval ? s:add_nc_hl('StatusLinePadding', is_curwin) : ''
		let s .= "%=" " left + right flex space
	let s .= restore_hl

	let s .= " "

	let s .= file_highlight
		" must be called via %{...} to be in the context of the statusline's window
		let s .= "%{StatusLineAltFile()}"
	let s .= restore_hl

	let s .= has_reeval ? s:add_nc_hl('StatusLineRuler', is_curwin) : ''
		let s .= "%{&winfixwidth ? 'W' : ''}"
		let s .= "%{&winfixheight ? 'H' : ''}"
		let s .= "[%{winnr()}]"

		if exists_showcmdloc
			let s .= "%{%" . is_curwin . " ? '%S' : '' %}"
		endif

		if &ruler
			if empty(&rulerformat)
				let s .= "[%l/%L]" " line number / total
			else
				let s .= "[" . &rulerformat . "]"
			endif
		endif
	let s .= restore_hl

	return s
endfunction

function! StatusLineBufCount()
	let bufnr = bufnr("")

	let nwin_tab = 0
	for b in tabpagebuflist()
		if b is# bufnr
			let nwin_tab += 1
		endif
	endfor

	let nwin = len(win_findbuf(bufnr))
	return nwin > 1
	\ ? '(' . nwin_tab . (nwin > nwin_tab ? 'w/' . nwin . 'a' : '') . ')'
	\ : ''
endfunction

function! StatusLineEnc()
	let ff = &fileencoding
	if !&bomb && (empty(ff) || ff == "utf-8")
		return ""
	endif

	let parts = []
	if !empty(ff) | let parts += [ff] | endif
	if &bomb | let parts += ["BOM"] | endif
	return "[" . join(parts, ",") . "]"
endfunction

function! StatusLineBuftype()
	let bt = &buftype
	if empty(bt) || bt ==# "help" || bt ==# "terminal"
		return ""
	endif

	return "[" . bt . "]"
endfunction

function! StatusLineAltFile()
	let alt = getreg("#")
	if empty(alt)
		return ""
	endif

	let cur = getreg("%")

	if alt[:6] == "term://"
		let b = bufnr(alt)
		let alt = "<#tty" . b . ">"
	else
		let alt = s:alt_common(cur, alt)
	endif

	" maybe don't show it
	let approx_len_rest = 33
	if len(cur) + approx_len_rest + len(alt) >= winwidth(0)
		return "#.."
	endif

	return alt . " "
endfunction

function! StatusLineMode()
	let m = mode()
	let n = m[0]

	if n ==# 'n'
		return ''
	elseif n ==? 'v' || n ==# "\<C-v>"
		return ' -- VISUAL ' .. (n == 'v' ? '' : n == 'V' ? 'LINE' : 'BLOCK') .. ' --'
	elseif n == 'i'
		return ' -- INSERT --'
	elseif n ==# 'R'
		return ' -- REPLACE --'
	elseif n ==# 't'
		return ' -- TERMINAL --'
	endif

	return ''
endfunction

function! s:alt_common(cur, alt)
	let cur = a:cur
	let alt = a:alt

	" replace common prefix with '&'
	let l = 0
	for l in range(min([len(alt), len(cur)]))
		if alt[l] !=# cur[l]
			break
		endif
	endfor
	let l -= 1
	while l > 0 && alt[l] !=# "/"
		let l -= 1
	endwhile

	if alt[l] ==# "/" && l > 3
		let alt = "&" . strpart(alt, l)
	endif

	return pathshorten(alt)
endfunction

function! s:add_nc_hl(hl, is_curwin_expr)
	let nc_append = ". (" . a:is_curwin_expr . " ? '' : 'NC') . "
	return "%{% '%#" . a:hl . "'" . nc_append . "'#' %}"
endfunction

set statusline=%!StatusLine()
if exists('+rulerformat')
	set rulerformat=%l/%L
endif

function! s:highlight()
	highlight default link StatusLineFile StatusLine
	highlight default link StatusLineFlags StatusLine
	highlight default link StatusLinePadding StatusLine
	highlight default link StatusLineRuler StatusLine

	highlight default link StatusLineFileNC StatusLineNC
	highlight default link StatusLineFlagsNC StatusLineNC
	highlight default link StatusLinePaddingNC StatusLineNC
	highlight default link StatusLineRulerNC StatusLineNC

	let hi_stl = join(split(execute('hi StatusLine'), ' \+')[2:], ' ')

	let parts = split(hi_stl, ' ')
	let parts_out = []
	for part in parts
		if part =~# '^\v(cterm|gui)\='
			let what = substitute(part, '=.*', '', '')
			let modes = split(substitute(part, '^[^=]*=', '', ''), ',')

			for target in ['reverse', 'bold']
				let i = index(modes, target)

				if i >= 0
					call remove(modes, i)
				else
					call add(modes, target)
				endif
			endfor

			let part = what .. '=' .. (len(modes) ? join(modes, ',') : 'none')
		endif

		call add(parts_out, part)
	endfor

	exec 'hi! StatusLineMode' join(parts_out, ' ')

	"highlight StatusLineFlags   cterm=underline ctermbg=7 ctermfg=green gui=bold,reverse guifg=#008f57 guibg=#e4e4e4
	"highlight StatusLinePadding cterm=underline ctermbg=7 ctermfg=12    gui=bold,reverse guifg=#005f87 guibg=#e4e4e4
	"highlight StatusLineRuler   cterm=underline ctermbg=7 ctermfg=blue  gui=bold,reverse guifg=#805f57 guibg=#e4e4e4
endfunction
call s:highlight()

augroup StatusLine
	autocmd!

	" we may need to redraw on new window creation, since the window numbers may change
	" same for mode change
	"
	" "modify" &ro because :redrawstatus[!] isn't lazy/queued and we don't want
	" redraws (of status and then some) on every listed event
	" see also https://github.com/tpope/vim-fugitive/commit/174fd6a39b7e162ca707c87582d1b7979fba95f4/
	autocmd WinNew,ModeChanged * let &l:ro = &l:ro

	autocmd ColorScheme * call s:highlight()
augroup END
