" Basic Settings
set number                          " Show line numbers
set relativenumber                  " Show relative line numbers
set hlsearch                        " Highlight search results
set incsearch                       " Incremental search
set ignorecase                      " Ignore case in search patterns
set smartcase                       " Override ignorecase if search pattern contains uppercase
set expandtab                       " Default to spaces; filetypes may override
set tabstop=2 shiftwidth=2 softtabstop=2
set backspace=indent,eol,start
set nowrap                          " Disable line wrapping
set cursorline                      " Highlight the current line
if has('clipboard')
  set clipboard=unnamedplus         " Use system clipboard when supported
endif

" Enable list mode to show whitespace characters
set list

" Customize list characters
set listchars=tab:▸\ ,trail:·,extends:>,precedes:<,eol:↴

" Key Mappings
" Set the leader key to space
let mapleader=" "

" Save, quit, clear search, and navigate quickfix.
nnoremap <leader>w :w<CR>
nnoremap <leader>q :q<CR>
nnoremap <leader>x :wq<CR>
nnoremap <silent> <Esc> :nohlsearch<CR>
nnoremap <silent> <leader>co :copen<CR>
nnoremap <silent> <leader>cc :cclose<CR>
nnoremap <silent> <leader>cn :cnext<CR>
nnoremap <silent> <leader>cp :cprev<CR>
if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case
  set grepformat=%f:%l:%c:%m
endif

" Move lines up and down
nnoremap <A-j> :m .+1<CR>==
nnoremap <A-k> :m .-2<CR>==
inoremap <A-j> <Esc>:m .+1<CR>==gi
inoremap <A-k> <Esc>:m .-2<CR>==gi
xnoremap <A-j> :m '>+1<CR>gv=gv
xnoremap <A-k> :m '<-2<CR>gv=gv

" Map keys to Esc; keep native Insert-mode control keys.
inoremap jk <Esc>

" Enable the status line
set laststatus=2
set statusline=%f\ %y\ %m\ %r\ %l/%L\ %c

" Set color for line numbers
set termguicolors
highlight LineNr guifg=#FF0000        " Red color for line numbers
highlight CursorLineNr guifg=#00FF00  " Green color for the current line number

" Customize the highlight groups for list characters
highlight Whitespace guifg=#808080    " Grey color for whitespace
highlight TabLine guifg=#808080       " Grey color for tab line
highlight EndOfLine guifg=#808080     " Grey color for end of line
highlight CursorLine cterm=underline  " Underline the current line

" Explicit saves, persistent undo outside the project.
set timeoutlen=250
set splitright splitbelow wildmenu scrolloff=3
if has('persistent_undo')
  let s:undo_dir = expand('~/.vim/undo')
  if !isdirectory(s:undo_dir) | call mkdir(s:undo_dir, 'p', 0700) | endif
  let &undodir = s:undo_dir . '//'
  set undofile
endif
syntax on
filetype plugin indent on
augroup dotfiles_indentation
  autocmd!
  autocmd FileType python setlocal expandtab tabstop=4 shiftwidth=4 softtabstop=4
  autocmd FileType make,go setlocal noexpandtab tabstop=4 shiftwidth=4 softtabstop=0
augroup END

" Native matchparen: visual feedback only; no automatic insertion.
highlight MatchParen ctermfg=Green ctermbg=NONE cterm=bold,underline guifg=#00FF00 guibg=NONE gui=bold,underline
augroup dotfiles_matchparen
  autocmd!
  autocmd ColorScheme * highlight MatchParen ctermfg=Green ctermbg=NONE cterm=bold,underline guifg=#00FF00 guibg=NONE gui=bold,underline
augroup END
