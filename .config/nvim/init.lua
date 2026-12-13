-- Shared editor settings live in ~/.vimrc.
vim.cmd('source ' .. vim.fn.fnameescape(vim.fn.expand('~/.vimrc')))
local opt = vim.opt
opt.signcolumn = 'yes'
opt.complete = { '.', 'w', 'b' }
opt.completeopt = { 'menuone', 'noselect' }
if vim.fn.exists('+autocomplete') == 1 then
  opt.autocomplete = true
end
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('dotfiles_yank', { clear = true }),
  callback = function()
    if vim.hl and vim.hl.hl_op then
      vim.hl.hl_op({ timeout = 200 })
    elseif vim.hl and vim.hl.on_yank then
      vim.hl.on_yank({ timeout = 200 })
    elseif vim.highlight and vim.highlight.on_yank then
      vim.highlight.on_yank({ timeout = 200 })
    end
  end,
})
