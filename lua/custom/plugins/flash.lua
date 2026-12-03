-- https://github.com/folke/flash.nvim
-- Jump to any visible text: press S, type the first letters of the target, then the label
-- shown beside it. On S rather than flash's usual s, because mini.surround uses s as its
-- prefix (sa, sd, sr); S normally substitutes the line, which cc also does.
vim.pack.add { 'https://github.com/folke/flash.nvim' }
require('flash').setup {}
vim.keymap.set({ 'n', 'x', 'o' }, 'S', function() require('flash').jump() end, { desc = 'Flash jump' })
