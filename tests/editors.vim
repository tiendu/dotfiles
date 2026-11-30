" Run with the respective dotfile loaded in an isolated HOME.
call assert_equal(2, &tabstop)
call assert_equal(2, &shiftwidth)
call assert_equal(1, &expandtab)
call assert_notequal('<Esc>ha', maparg('<C-H>', 'i'))
call assert_equal('', maparg('"', 'i'))
call assert_equal('', maparg("'", 'i'))
call assert_equal('<Esc>', maparg('jk', 'i'))
call assert_match('copen', maparg(' co', 'n'))
call assert_match('cnext', maparg(' cn', 'n'))
call assert_match('wq', maparg(' x', 'n'))
call assert_match('nohlsearch', maparg('<Esc>', 'n'))
call assert_match('m .+1', maparg('<A-j>', 'n'))
call assert_notequal('', synIDattr(hlID('MatchParen'), 'fg#', 'gui'))
set filetype=python
call assert_equal(4, &shiftwidth)
call assert_equal(1, &expandtab)
enew!
set filetype=make
call assert_equal(0, &expandtab)
call assert_equal(4, &tabstop)
if !empty(v:errors)
  for err in v:errors
    echomsg err
  endfor
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
qa!
