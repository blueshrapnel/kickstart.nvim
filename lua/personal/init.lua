-- Personal extras: LaTeX (vimtex, texlab, daily notes, BibTeX citations) and julia.
-- init.lua requires this module only where ~/Dropbox/phd exists.
local M = {}

-- [[ LaTeX ]]
-- Daily notes hard-wrap at 120 columns (lua/personal/daily-notes.lua).
require('personal.daily-notes').setup()

vim.pack.add { 'https://github.com/lervag/vimtex' }
vim.g.vimtex_view_method = 'zathura'
vim.g.vimtex_compiler_method = 'latexmk'

-- Keep vimtex's regex syntax (math, \cite, sections, conceal) alongside Treesitter in LaTeX
-- buffers. Starting Treesitter highlighting turns 'syntax' off, and Kickstart starts it in its
-- own FileType autocmd, or once a newly installed parser is ready, so turn it back on after.
-- Kickstart installs the latex and bibtex parsers when a file of that type is first opened.
local function keep_tex_syntax(buf)
  if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].syntax ~= 'tex' then vim.bo[buf].syntax = 'tex' end
end
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'tex',
  callback = function(args)
    vim.schedule(function() keep_tex_syntax(args.buf) end)
    -- First use: the parser is still being installed; Treesitter starts when it is ready.
    vim.defer_fn(function() keep_tex_syntax(args.buf) end, 5000)
  end,
})

-- Personal language servers (texlab, ltex for grammar and spelling, julia) are installed by
-- hand, :MasonInstall texlab ltex-ls julia-lsp, not in the shared tool list; each one that
-- is installed is started below.
--
-- texlab reports every \cite{key} it can't resolve as "Undefined reference" (code 11),
-- which is all of them when it can't link the file to its bibliography. Drop the ones
-- whose key is in the buffer's .bib files, so only genuinely unknown keys stay flagged.
vim.lsp.config('texlab', {
  handlers = {
    ['textDocument/publishDiagnostics'] = function(err, result, ctx)
      local bufnr = result and vim.uri_to_bufnr(result.uri)
      if bufnr and vim.api.nvim_buf_is_loaded(bufnr) then
        local encoding = vim.lsp.get_client_by_id(ctx.client_id).offset_encoding
        local keys
        result.diagnostics = vim.tbl_filter(function(d)
          local s, e = d.range.start, d.range['end']
          if tostring(d.code) ~= '11' or s.line ~= e.line then return true end
          keys = keys or require('personal.blink-bibtex').keys(bufnr)
          local line = vim.api.nvim_buf_get_lines(bufnr, s.line, s.line + 1, false)[1] or ''
          local from, to = vim.str_byteindex(line, encoding, s.character, false), vim.str_byteindex(line, encoding, e.character, false)
          return not keys[line:sub(from + 1, to)]
        end, result.diagnostics)
      end
      return vim.lsp.diagnostic.on_publish_diagnostics(err, result, ctx)
    end,
  },
})
-- ltex: British English. Words added with the "Add to dictionary" code action are kept per
-- project by ltex_extra.nvim (Neovim does not implement ltex's own dictionary commands), in
-- <root>/.ltex/ltex.dictionary.en-GB.txt, one word per line. The root is the nearest folder
-- with .ltex, .obsidian (a vault) or .git, so each vault and repository has its own list.
vim.lsp.config('ltex', { settings = { ltex = { language = 'en-GB' } } })
vim.pack.add { 'https://github.com/barreiroleo/ltex_extra.nvim' }
-- Set up once per root: re-running setup on every attach (e.g. after a rename in neo-tree)
-- schedules a reload for whatever buffer is current then, which may have no ltex client.
local ltex_roots = {}
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= 'ltex' then return end
    local root = vim.fs.root(args.buf, { '.ltex', '.obsidian', '.git' }) or vim.fn.getcwd()
    if ltex_roots[root] then return end
    ltex_roots[root] = true
    require('ltex_extra').setup { load_langs = { 'en-GB' }, init_check = true, path = root .. '/.ltex' }
  end,
})
for server, binary in pairs { texlab = 'texlab', ltex = 'ltex-ls', julials = 'julia-lsp' } do
  if vim.fn.executable(binary) == 1 or vim.uv.fs_stat(vim.fn.stdpath 'data' .. '/mason/bin/' .. binary) then vim.lsp.enable(server) end
end

-- Point texlab at a project's root file, e.g. :SetTexLabRootFile ~/Dropbox/daily/master.tex
vim.api.nvim_create_user_command('SetTexLabRootFile', function(args)
  local client = vim.lsp.get_clients({ name = 'texlab' })[1]
  if not client then return vim.notify('TexLab is not running', vim.log.levels.WARN) end
  client:notify('workspace/didChangeConfiguration', { settings = { texlab = { rootFile = vim.fn.expand(args.args) } } })
  vim.notify('TexLab root file: ' .. args.args)
end, { nargs = 1, complete = 'file', desc = 'Set the TexLab root file' })

-- [[ Julia ]]
vim.pack.add { 'https://github.com/JuliaEditorSupport/julia-vim' }

-- [[ Completion ]]
-- Called by init.lua with blink.cmp's options before setup: citation keys in tex buffers
-- where texlab can't see the bibliography (e.g. the daily notes), from the nearest .bib
-- files (lua/personal/blink-bibtex.lua). Only used when texlab returns nothing, so projects
-- where texlab finds the .bib itself don't list every key twice.
function M.blink(opts)
  opts.sources.per_filetype = opts.sources.per_filetype or {}
  opts.sources.per_filetype.tex = { inherit_defaults = true, 'bibtex' }
  opts.sources.providers = opts.sources.providers or {}
  opts.sources.providers.bibtex = { name = 'BibTeX', module = 'personal.blink-bibtex' }
  opts.sources.providers.lsp = vim.tbl_deep_extend('force', opts.sources.providers.lsp or {}, { fallbacks = { 'buffer', 'bibtex' } })
end

return M
