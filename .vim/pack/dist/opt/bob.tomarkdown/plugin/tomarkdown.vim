command! -bar ToMarkdown call s:to_markdown()

function! s:to_markdown() abort
	%s;><;>\r<;g

	" del empty tags
	%s;^<[^>]*>\n<\/[^>]*>\n

	" del attributes (except in <a>)
	v;^<a;s;<\S\+\zs [^>]*;;g
	" then delete pre- and post-href attrs
	%s;^<a \zs\(\(href\)\@!.\)\+;
	%s;href=\S*\zs [^>]*;

	" del tag-only lines
	g;^<[^>]*>$;d

	" lists
	%s;^<li>\(.*\)</li>;- \1;

	" headings
	%s;^<h\([0-9]\)>\(.*\)</h\S*>;\=repeat('#', submatch(1)) .. ' ' .. submatch(2);
	g;^<h;norm O

	" links
	%s;<a href="\([^"]\+\)">\([^<]\+\)</a>;[\2](\1);g
endfunction
