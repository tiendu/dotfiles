" Shared Vim/Neovim workstation settings; native editing keys only.
set nocompatible
set number relativenumber cursorline nowrap
set autoindent backspace=indent,eol,start
set expandtab tabstop=2 shiftwidth=2 softtabstop=2
set ignorecase smartcase incsearch hlsearch
set scrolloff=4 sidescrolloff=8 splitright splitbelow
set wildmenu hidden showcmd ruler mouse=a
set list listchars=tab:▸\ ,trail:·,extends:>,precedes:<,eol:↴
set laststatus=2 statusline=%f\ %m%r%=%y\ %l/%L:%c
if exists('+termguicolors') | set termguicolors | endif
" Blink while typing; steady block in Normal/Visual mode.
if has('nvim') || has('gui_running')
  set guicursor=a:block-blinkon0,i-ci-r-cr:block-blinkwait300-blinkon500-blinkoff500
elseif exists('+t_SI') && exists('+t_EI') && $TERM =~# '^\(xterm\|screen\|tmux\)'
  let &t_SI = "\e[1 q"
  let &t_EI = "\e[2 q"
  if exists('+t_SR') | let &t_SR = "\e[1 q" | endif
endif
if has('clipboard') | set clipboard=unnamedplus | endif
if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case
  set grepformat=%f:%l:%c:%m
endif
if has('persistent_undo')
  if !has('nvim')
    let s:undo = expand('~/.vim/undo')
    if !isdirectory(s:undo) | silent! call mkdir(s:undo, 'p', 0700) | endif
    let &undodir = s:undo . '//'
  endif
  set undofile
endif
syntax enable
filetype plugin indent on
augroup dotfiles_filetypes
  autocmd!
  autocmd FileType python setlocal expandtab tabstop=4 shiftwidth=4 softtabstop=4
  autocmd FileType make,go setlocal noexpandtab tabstop=4 shiftwidth=4 softtabstop=0
  autocmd ColorScheme * highlight Normal ctermbg=NONE guibg=NONE
augroup END
highlight Normal ctermbg=NONE guibg=NONE
" Native whitespace display and bracket matching; no custom parser.
