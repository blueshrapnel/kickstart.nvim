-- Markdown: write in nvim, preview beside it.
--
-- markdown-preview.nvim: live preview in a browser window, scroll-synced with the cursor, with KaTeX maths and
-- Mermaid. <leader>mp toggles it; put the browser window beside the terminal.
-- render-markdown.nvim: renders headings, lists, tables, code blocks and checkboxes inside nvim itself (raw text on
-- the cursor line and in insert mode). <leader>mr toggles it.

-- https://github.com/iamcco/markdown-preview.nvim
vim.pack.add { 'https://github.com/iamcco/markdown-preview.nvim' }
vim.g.mkdp_auto_close = 0 -- keep the preview open when switching buffers
vim.g.mkdp_refresh_slow = 0 -- update as you type
vim.g.mkdp_combine_preview = 1 -- one preview tab, reused for each Markdown buffer
vim.g.mkdp_theme = 'light'
vim.g.mkdp_page_title = '${name}'
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(ev)
    vim.keymap.set('n', '<leader>mp', '<cmd>MarkdownPreviewToggle<cr>', { buffer = ev.buf, desc = '[M]arkdown [P]review in browser' })
  end,
})
-- the preview server runs on the system's node (its prebuilt binary download proved fragile): install its node
-- packages the first time, in the background
local mkdp_app = vim.fn.stdpath 'data' .. '/site/pack/core/opt/markdown-preview.nvim/app'
if vim.fn.isdirectory(mkdp_app) == 1 and vim.fn.isdirectory(mkdp_app .. '/node_modules') == 0 and vim.fn.executable 'npm' == 1 then
  vim.system({ 'npm', 'install', '--no-audit', '--no-fund', '--loglevel=error' }, { cwd = mkdp_app }, function(r)
    vim.schedule(function() vim.notify('markdown-preview: npm install ' .. (r.code == 0 and 'done' or 'failed')) end)
  end)
end

-- https://github.com/MeanderingProgrammer/render-markdown.nvim
vim.pack.add { 'https://github.com/MeanderingProgrammer/render-markdown.nvim' }
require('render-markdown').setup {
  file_types = { 'markdown' },
}
vim.keymap.set('n', '<leader>mr', '<cmd>RenderMarkdown toggle<cr>', { desc = '[M]arkdown [R]ender in buffer' })
