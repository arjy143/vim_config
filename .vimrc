"init stuff
set nocompatible

set clipboard=unnamedplus

"load plugins from the repo's .vim dir (~/.vimrc is a symlink into the repo)
let s:vimdir = fnamemodify(resolve(expand('<sfile>:p')), ':h') . '/.vim'
let &runtimepath = s:vimdir . ',' . &runtimepath . ',' . s:vimdir . '/after'
let &packpath = s:vimdir . ',' . &packpath
"filetype and syntax are enabled by plug#end()

"no swap files (undo extension is good enough)
set noswapfile

"leader key
let mapleader = " "
nnoremap <Space> <Nop>

"mouse
"set mouse=a

"highlight trailing whitespace
"match ErrorMsg '\s\+$'

"code folding
set foldmethod=marker

"line numbers
set number
set relativenumber

"highlight the current line
set cursorline
set t_Co=256

"status line: file, flags | ALE problems, filetype, line:column, percentage
function! StatuslineAle() abort
	if !get(g:, 'loaded_ale', 0)
		return ''
	endif
	let l:count = ale#statusline#Count(bufnr(''))
	let l:errors = l:count.error + l:count.style_error
	return l:count.total ? printf('E:%d W:%d  ', l:errors, l:count.total - l:errors) : ''
endfunction
set laststatus=2
set statusline=\ %f\ %h%m%r%=%{StatuslineAle()}%{&filetype}\ \ %l:%c\ \ %p%%\ 

"keep context when scrolling
set scrolloff=5
set sidescrolloff=5

"tab and indent stuff
set expandtab
set shiftwidth=4
set tabstop=4
set softtabstop=4
set autoindent
set smartindent

"searching
set incsearch
set hlsearch
set ignorecase
set smartcase

"making undo better
if has('persistent_undo')
	set undofile
endif

"files over 10 MB: no marker folding, undo file or ALE
"foldmethod is window-local, so restore it when another buffer enters the window
function! s:LargeFileFolds() abort
	if get(b:, 'large_file', 0)
		setlocal foldmethod=manual
		let w:large_file_folds = 1
	elseif get(w:, 'large_file_folds', 0)
		let &l:foldmethod = &g:foldmethod
		unlet w:large_file_folds
	endif
endfunction
augroup LargeFile
	autocmd!
	autocmd BufReadPre * if getfsize(expand('<afile>')) > 10 * 1024 * 1024
		\ | let b:large_file = 1 | setlocal foldmethod=manual noundofile | let b:ale_enabled = 0 | endif
	autocmd BufWinEnter * call s:LargeFileFolds()
augroup END

"<leader>? opens the cheatsheet, read-only, in a new tab
let s:cheatsheet = fnamemodify(resolve(expand('<sfile>:p')), ':h') . '/CHEATSHEET.md'
function! s:OpenCheatsheet() abort
	if filereadable(s:cheatsheet)
		execute 'tabedit ' . fnameescape(s:cheatsheet)
		setlocal readonly nomodifiable
	else
		echohl WarningMsg | echo 'Cheatsheet not found: ' . s:cheatsheet | echohl None
	endif
endfunction
nnoremap <silent> <leader>? :call <SID>OpenCheatsheet()<CR>

"--------------------------------WINDOWS & TABS-------------------------------
"pane navigation
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

"tabs
nnoremap <silent> <F9> :tabprevious<CR>
nnoremap <silent> <F10> :tabnext<CR>
inoremap <silent> <F9> <Esc>:tabprevious<CR>
inoremap <silent> <F10> <Esc>:tabnext<CR>
nnoremap <silent> <leader>t :tabnew<CR>

"zoom: show the current pane in its own tab, close it to restore
function! s:ZoomToggle() abort
	if exists('t:zoom_origin')
		let l:origin = t:zoom_origin
		tabclose
		execute 'tabnext ' . l:origin
	elseif winnr('$') > 1
		let l:origin = tabpagenr()
		tab split
		let t:zoom_origin = l:origin
	endif
endfunction
nnoremap <silent> <leader>z :call <SID>ZoomToggle()<CR>

"--------------------------------FILE TREE (netrw, built in)-------------------------------
let g:netrw_banner = 0
let g:netrw_liststyle = 3       "tree view
let g:netrw_winsize = 20        "width (%)
let g:netrw_browse_split = 4    "open files in the previous window
nnoremap <silent> <C-t> :Lexplore<CR>
"netrw maps ctrl-l to refresh; keep it for pane navigation
augroup NetrwMaps
	autocmd!
	autocmd FileType netrw nnoremap <buffer> <C-l> <C-w>l
augroup END

"--------------------------------YANK HISTORY-------------------------------
"yanks are stored newest first in ~/.vim_yank_history (JSON, shared between
"instances). <leader>p opens a picker: j/k and <CR>, or 1-9. <Esc> cancels.
"yanks larger than s:yank_max_bytes are skipped, capping the file at ~2 MB.
let s:yank_file = expand('~/.vim_yank_history')
let s:yank_max = 20
let s:yank_max_bytes = 100 * 1024

function! s:YankHistoryRead() abort
	"ignore a missing or oversized file
	if !filereadable(s:yank_file) || getfsize(s:yank_file) > 2 * s:yank_max * s:yank_max_bytes
		return []
	endif
	try
		let l:history = json_decode(join(readfile(s:yank_file), ''))
		return type(l:history) == v:t_list ? l:history : []
	catch
		return []    "invalid JSON
	endtry
endfunction

function! s:YankHistorySave(event) abort
	if a:event.operator !=# 'y' || join(a:event.regcontents, '') =~# '^\s*$'
		return
	endif
	let entry = {'text': a:event.regcontents, 'type': a:event.regtype}
	if strlen(json_encode(entry)) > s:yank_max_bytes
		echo 'Yank too big for the yank history (over 100 KB), not saved'
		return
	endif
	"a repeated yank moves to the top
	let history = [entry] + filter(s:YankHistoryRead(), {_, old -> old != entry})
	call writefile([json_encode(history[: s:yank_max - 1])], s:yank_file)
	call setfperm(s:yank_file, 'rw-------')
endfunction

"one line per entry, truncated to 70 characters
function! s:YankPreview(index, entry) abort
	let l:text = substitute(trim(join(a:entry.text, ' ⏎ ')), '\s\+', ' ', 'g')
	let l:text = strchars(l:text) > 70 ? strcharpart(l:text, 0, 69) . '…' : l:text
	return printf('%2d  %s', a:index + 1, l:text)
endfunction

"1-9 select directly; other keys go to the default menu filter
function! s:YankHistoryFilter(id, key) abort
	if a:key =~# '^[1-9]$'
		call popup_close(a:id, str2nr(a:key))
		return 1
	endif
	return popup_filter_menu(a:id, a:key)
endfunction

function! s:YankHistoryPut(history, choice) abort
	if a:choice < 1 || a:choice > len(a:history)
		return
	endif
	let l:entry = a:history[a:choice - 1]
	call setreg('"', l:entry.text, l:entry.type)
	normal! ""p
endfunction

function! s:YankHistoryPaste() abort
	let history = s:YankHistoryRead()
	if empty(history)
		echo 'Yank history is empty'
		return
	endif
	call popup_menu(map(copy(history), function('s:YankPreview')), {
	\   'title': ' Yank history ',
	\   'filter': function('s:YankHistoryFilter'),
	\   'callback': {_, choice -> s:YankHistoryPut(history, choice)},
	\ })
endfunction

augroup YankHistory
	autocmd!
	autocmd TextYankPost * call s:YankHistorySave(v:event)
augroup END
nnoremap <silent> <leader>p :call <SID>YankHistoryPaste()<CR>

"--------------------------------GIT-------------------------------
"sign column marks lines changed since the last `git add` (+ added, ~ changed,
"_ deleted), refreshed on entering a buffer and on save. ]c / [c jump between them.
call sign_define('GitAdd', {'text': '+', 'texthl': 'GitSignAdd'})
call sign_define('GitChange', {'text': '~', 'texthl': 'GitSignChange'})
call sign_define('GitDelete', {'text': '_', 'texthl': 'GitSignDelete'})

function! s:GitSigns() abort
	let buf = bufnr('')
	call sign_unplace('gitsigns', {'buffer': buf})
	let b:git_hunks = []
	let file = expand('%:p')
	if &buftype !=# '' || !filereadable(file) || get(b:, 'large_file', 0)
		return
	endif
	let diff = systemlist('git -C ' . shellescape(fnamemodify(file, ':h'))
		\ . ' diff -U0 --no-color --no-ext-diff -- ' . shellescape(file))
	"not in a repository
	if v:shell_error
		return
	endif
	for hunk in filter(diff, 'v:val =~# "^@@"')
		"@@ -start[,count] +start[,count] @@
		let m = matchlist(hunk, '^@@ -\d\+\%(,\(\d\+\)\)\= +\(\d\+\)\%(,\(\d\+\)\)\= @@')
		let old = m[1] ==# '' ? 1 : str2nr(m[1])
		let start = str2nr(m[2])
		let new = m[3] ==# '' ? 1 : str2nr(m[3])
		if new == 0
			let [name, lines] = ['GitDelete', [max([start, 1])]]
		else
			let name = old == 0 ? 'GitAdd' : 'GitChange'
			let lines = range(start, start + new - 1)
		endif
		call add(b:git_hunks, lines[0])
		call sign_placelist(map(lines, {_, lnum -> {'buffer': buf, 'group': 'gitsigns',
			\ 'name': name, 'lnum': lnum, 'priority': 5}}))
	endfor
endfunction

"]c / [c: next / previous change (the built-in diff-mode jumps in diff mode)
function! s:GitHunkJump(forward) abort
	if &diff
		execute 'normal! ' . (a:forward ? ']c' : '[c')
		return
	endif
	let here = line('.')
	let hunks = filter(copy(get(b:, 'git_hunks', [])), {_, l -> a:forward ? l > here : l < here})
	if empty(hunks)
		echo 'No more changes'
		return
	endif
	normal! m'
	execute a:forward ? hunks[0] : hunks[-1]
endfunction

augroup GitSigns
	autocmd!
	autocmd BufEnter,BufWritePost,FocusGained * call s:GitSigns()
augroup END
nnoremap <silent> ]c :<C-u>call <SID>GitHunkJump(1)<CR>
nnoremap <silent> [c :<C-u>call <SID>GitHunkJump(0)<CR>

"<leader>G: gitui (its own window) in the file's repository, or git status in a
"split if gitui isn't installed
function! s:GitUI() abort
	let dir = expand('%:p:h')
	let dir = isdirectory(dir) ? dir : getcwd()
	let root = systemlist('git -C ' . shellescape(dir) . ' rev-parse --show-toplevel')
	let dir = v:shell_error ? dir : root[0]
	if executable('gitui')
		call job_start(['gitui'], {'cwd': dir, 'in_io': 'null', 'out_io': 'null',
			\ 'err_io': 'null', 'stoponexit': ''})
	else
		call term_start(['git', '-C', dir, 'status'], {'term_rows': 15})
	endif
endfunction
nnoremap <silent> <leader>G :call <SID>GitUI()<CR>

"--------------------------------PLUGINS-------------------------------
"ALE options that must be set before it loads
let g:ale_completion_enabled = 1
let g:ale_completion_autoimport = 1

"installed into .vim/plugged (git-ignored)
call plug#begin(s:vimdir . '/plugged')

"fuzzy finding (the hook installs the fzf binary)
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'

"auto close brackets
Plug 'jiangmiao/auto-pairs'

"linter / LSP client
Plug 'dense-analysis/ale'

Plug '~/code/Performance-Enhancer/editors/vim'
call plug#end()

"colour scheme: after plug#end(), which enables syntax and would reset highlights
colorscheme koehler
" if has("termguicolors")
"     set termguicolors
" endif
highlight cursorline cterm=NONE ctermbg=236 guibg=#2a2e36
highlight GitSignAdd ctermfg=2 guifg=#5faf5f
highlight GitSignChange ctermfg=3 guifg=#d7af5f
highlight GitSignDelete ctermfg=1 guifg=#d75f5f


"--------------------------------PLUGIN CONFIGS-------------------------------

"fzf: <leader>f open, g new tab, v vsplit, s split; b buffers; / ripgrep
function! s:FzfFiles(open_cmd) abort
	call fzf#vim#files('', fzf#vim#with_preview({'sink': a:open_cmd}))
endfunction
nnoremap <silent> <leader>f :Files<CR>
nnoremap <silent> <leader>g :call <SID>FzfFiles('tabedit')<CR>
nnoremap <silent> <leader>v :call <SID>FzfFiles('vsplit')<CR>
nnoremap <silent> <leader>s :call <SID>FzfFiles('split')<CR>
nnoremap <silent> <leader>b :Buffers<CR>
nnoremap <silent> <leader>/ :Rg<CR>

"comments: ctrl-/ toggles the line, [count] lines or the selection, using
"'commentstring' (most terminals send ctrl-/ as ctrl-_)
function! s:ToggleComment(first, last) abort
	let [left, right] = map(split(&commentstring, '%s', 1) + [''], 'trim(v:val)')[:1]
	if left ==# ''
		return
	endif
	let lines = getline(a:first, a:last)
	let code = filter(copy(lines), 'v:val =~ "\\S"')
	let commented = !empty(code)
		\ && empty(filter(copy(code), {_, l -> l !~# '^\s*\V' . escape(left, '\')}))
	let indent = min(map(copy(code), {_, l -> len(matchstr(l, '^\s*'))}))
	for i in range(len(lines))
		let l = lines[i]
		if l !~ '\S'
			continue
		elseif commented
			let l = substitute(l, '^\(\s*\)\V' . escape(left, '\') . '\m \?', '\1', '')
			if right !=# ''
				let l = substitute(l, ' \?\V' . escape(right, '\') . '\m\s*$', '', '')
			endif
		else
			let l = strpart(l, 0, indent) . left . ' ' . strpart(l, indent)
				\ . (right ==# '' ? '' : ' ' . right)
		endif
		let lines[i] = l
	endfor
	call setline(a:first, lines)
endfunction
command! -range ToggleComment call s:ToggleComment(<line1>, <line2>)
nnoremap <silent> <C-_> :ToggleComment<CR>
xnoremap <silent> <C-_> :ToggleComment<CR>
nnoremap <silent> <C-/> :ToggleComment<CR>
xnoremap <silent> <C-/> :ToggleComment<CR>

"surround the word or selection; the closing character goes in first
nnoremap <leader>" viw<Esc>`>a"<Esc>`<i"<Esc>
xnoremap <leader>" <Esc>`>a"<Esc>`<i"<Esc>
nnoremap <leader>' viw<Esc>`>a'<Esc>`<i'<Esc>
xnoremap <leader>' <Esc>`>a'<Esc>`<i'<Esc>
nnoremap <leader>( viw<Esc>`>a)<Esc>`<i(<Esc>
xnoremap <leader>( <Esc>`>a)<Esc>`<i(<Esc>
nnoremap <leader>[ viw<Esc>`>a]<Esc>`<i[<Esc>
xnoremap <leader>[ <Esc>`>a]<Esc>`<i[<Esc>
nnoremap <leader>{ viw<Esc>`>a}<Esc>`<i{<Esc>
xnoremap <leader>{ <Esc>`>a}<Esc>`<i{<Esc>

"blank line above / below, with optional count
nnoremap <silent> [<Space> :<C-u>call append(line('.') - 1, repeat([''], v:count1))<CR>
nnoremap <silent> ]<Space> :<C-u>call append(line('.'), repeat([''], v:count1))<CR>

"markdown: <leader>m glow preview, <leader>M toggle concealment
autocmd FileType markdown setlocal conceallevel=2
function! s:ToggleMarkdownConceal() abort
	let &l:conceallevel = &conceallevel == 0 ? 2 : 0
	echo "conceallevel=" . &conceallevel
endfunction

"glow preview in a terminal split, refreshed on save
let s:md_preview_buf = -1

"preview window id, or -1
function! s:MdPreviewWinId() abort
	if s:md_preview_buf != -1 && bufexists(s:md_preview_buf)
		return bufwinid(s:md_preview_buf)
	endif
	return -1
endfunction

function! s:MdRenderInNewSplit(file) abort
	rightbelow vertical new
	execute 'terminal ++curwin ++noclose glow ' . fnameescape(a:file)
	let s:md_preview_buf = bufnr('%')
	setlocal nonumber norelativenumber nocursorline nobuflisted nospell
endfunction

function! s:MdPreviewClose() abort
	let l:win = s:MdPreviewWinId()
	if l:win != -1
		call win_gotoid(l:win)
		close!
	endif
	if s:md_preview_buf != -1 && bufexists(s:md_preview_buf)
		execute 'bwipeout!' s:md_preview_buf
	endif
	let s:md_preview_buf = -1
endfunction

"doesn't write, so it's safe to call from BufWritePost
function! s:MdPreviewShow() abort
	let l:file = expand('%:p')
	let l:srcwin = win_getid()
	call s:MdPreviewClose()
	call s:MdRenderInNewSplit(l:file)
	call win_gotoid(l:srcwin)
endfunction

function! s:MdPreviewOpen() abort
	if &filetype !=# 'markdown'
		echohl WarningMsg | echo 'Not a markdown buffer' | echohl None | return
	endif
	if empty(expand('%'))
		echohl WarningMsg | echo 'Save the file first' | echohl None | return
	endif
	if !executable('glow')
		echohl WarningMsg | echo 'glow is not installed (apt install glow)' | echohl None | return
	endif
	silent update
	call s:MdPreviewShow()
	augroup MdPreviewRefresh
		autocmd! * <buffer>
		autocmd BufWritePost <buffer> call s:MdPreviewShow()
	augroup END
endfunction

function! s:MdPreviewToggle() abort
	if s:MdPreviewWinId() != -1
		call s:MdPreviewClose()
		augroup MdPreviewRefresh
			autocmd! * <buffer>
		augroup END
	else
		call s:MdPreviewOpen()
	endif
endfunction

augroup MarkdownMaps
	autocmd!
	autocmd FileType markdown nnoremap <buffer> <silent> <leader>m :call <SID>MdPreviewToggle()<CR>
	autocmd FileType markdown nnoremap <buffer> <silent> <leader>M :call <SID>ToggleMarkdownConceal()<CR>
augroup END

"--------------------------------ALE (linter + LSP client)-------------------------------
let g:ale_linters = {
\   'c':      ['clangd', 'perflens'],
\   'cpp':    ['clangd', 'perflens'],
\   'python': ['pylsp'],
\   'rust':   ['analyzer'],
\}
let g:ale_linters_explicit = 1

"clangd needs a compile_commands.json in the project
let g:ale_c_clangd_options = '--background-index --clang-tidy --header-insertion=never'
let g:ale_cpp_clangd_options = '--background-index --clang-tidy --header-insertion=never'

"pylsp: match black's line length
let g:ale_python_pylsp_config = {'pylsp': {'plugins': {'pycodestyle': {'maxLineLength': 88}}}}

"rust-analyzer: run clippy on save; needs a Cargo.toml
let g:ale_rust_analyzer_config = {'check': {'command': 'clippy'}}

"LSP completion for <C-x><C-o> (the ftplugins would set their own omnifunc)
autocmd FileType c,cpp,python,rust setlocal omnifunc=ale#completion#OmniFunc

"fixers run manually with <leader>lf ('*' covers file types not listed)
let g:ale_fixers = {
\   '*':      ['remove_trailing_lines', 'trim_whitespace'],
\   'python': ['black'],
\   'rust':   ['rustfmt'],
\}

"lint after normal-mode changes. lint_on_insert_leave is off: ALE implements it
"with ModeChanged, which auto-pairs and the completion menu trigger constantly.
let g:ale_lint_on_text_changed = 'normal'
let g:ale_lint_on_insert_leave = 0
let g:ale_lint_delay = 300

let g:ale_sign_column_always = 1
let g:ale_sign_error = 'E>'
let g:ale_sign_warning = 'W>'
let g:ale_hover_to_floating_preview = 1
let g:ale_detail_to_floating_preview = 1

"<leader>l:
"  l  toggle ALE           h  hover
"  d  definition           t  type definition
"  r  references           R  rename
"  n  next problem         p  previous problem
"  e  problem detail       f  fix
nnoremap <silent> <leader>ll :ALEToggle<CR>:echo 'ALE ' . (g:ale_enabled ? 'on' : 'off')<CR>
nnoremap <silent> <leader>lh :ALEHover<CR>
nnoremap <silent> <leader>ld :ALEGoToDefinition<CR>
nnoremap <silent> <leader>lt :ALEGoToTypeDefinition<CR>
nnoremap <silent> <leader>lr :ALEFindReferences<CR>
nnoremap <silent> <leader>lR :ALERename<CR>
nnoremap <silent> <leader>ln :ALENextWrap<CR>
nnoremap <silent> <leader>lp :ALEPreviousWrap<CR>
nnoremap <silent> <leader>le :ALEDetail<CR>
nnoremap <silent> <leader>lf :ALEFix<CR>

"actions relating to perflens
nnoremap <silent> <leader>la :ALECodeAction<CR>
nnoremap <silent> <leader>lx :PerfLensExplain<CR>

"completion menu: <Tab>/<S-Tab> cycle, <CR> accepts (newline if nothing selected).
"auto-pairs wraps this <CR> mapping.
inoremap <expr> <Tab> pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"
inoremap <expr> <CR> pumvisible() ? (complete_info(['selected']).selected >= 0 ? "\<C-y>" : "\<C-e>\<CR>") : "\<CR>"


"llm completion mappings
let g:llm_complete_context_lines = 50
let g:llm_complete_suffix_lines = 20
let g:llm_complete_max_tokens = 128
let g:llm_complete_debounce = 80
let g:llm_complete_project_file = 'MODEL.md'
