vim.g.mapleader = " "
vim.opt.clipboard = "unnamedplus"
-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
local uv = vim.uv or vim.loop
-- Auto-install lazy.nvim if not present
if not uv.fs_stat(lazypath) then
	print('Installing lazy.nvim....')
	vim.fn.system({
		'git',
		'clone',
		'--filter=blob:none',
		'https://github.com/folke/lazy.nvim.git',
		'--branch=stable', -- latest stable release
		lazypath,
	})
	print('Done.')
end
vim.opt.rtp:prepend(lazypath)

-- Lazy's list of plugins
require('lazy').setup({
	{ 'plasticboy/vim-markdown',      ft = 'markdown' },
	{ 'iamcco/markdown-preview.nvim', build = 'cd app && npm install', ft = 'markdown' },
	{ 'folke/zen-mode.nvim' },
	{ 'folke/tokyonight.nvim' },
	{ 'VonHeikemen/lsp-zero.nvim',    branch = 'v3.x' },
	{ 'neovim/nvim-lspconfig' },
	{ 'hrsh7th/cmp-nvim-lsp' },
	{ 'hrsh7th/nvim-cmp' },
	{
		"nvimtools/none-ls.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		config = function()
			local null_ls = require("null-ls")
			null_ls.setup({
				sources = {
					null_ls.builtins.diagnostics.markdownlint.with({
						command = vim.fn.stdpath("data") .. "/mason/bin/markdownlint",
						filetypes = { "markdown" },
						extra_args = { "--disable", "MD013" },
					}),
					null_ls.builtins.formatting.markdownlint.with({
						command = vim.fn.stdpath("data") .. "/mason/bin/markdownlint",
					}),
				},
			})
		end,
	},
	{ 'L3MON4D3/LuaSnip' },
	{ 'ellisonleao/gruvbox.nvim' },
	{
		'nvim-treesitter/nvim-treesitter',
		build = ':TSUpdate'
	},
	-- Add Telescope
	{
		'nvim-telescope/telescope.nvim',
		tag = '0.1.5',
		dependencies = { 'nvim-lua/plenary.nvim' }
	},
	-- Add Harpoon
	{
		'ThePrimeagen/harpoon',
		dependencies = { 'nvim-lua/plenary.nvim' }
	},
	{ 'williamboman/mason.nvim',           config = true },
	{ 'williamboman/mason-lspconfig.nvim', config = true },
	--log highlihgting
	{ 'mtdl9/vim-log-highlighting' },
})

-- Basic settings
vim.opt.termguicolors = true
vim.cmd('syntax enable')
vim.cmd('filetype plugin indent on')

-- Markdown settings for better folding and wrapping
vim.g.vim_markdown_folding_disabled = 0
vim.g.vim_markdown_folding_level = 6
vim.g.vim_markdown_frontmatter = 1
vim.g.vim_markdown_new_list_item_indent = 2
vim.g.markdown_folding = 1
vim.cmd [[setlocal spell wrap linebreak]]

function ToggleSpellCheck()
	if vim.wo.spell then
		vim.wo.spell = false
		print("Spellcheck Off")
	else
		vim.wo.spell = true
		print("Spellcheck On")
	end
end

vim.keymap.set('n', '<leader>sp', ':lua ToggleSpellCheck()<CR>', { noremap = true, silent = true })

-- Markdown preview keybind
vim.keymap.set('n', '<leader>mp', function()
	vim.cmd('MarkdownPreview')
end, { noremap = true, silent = true })

--zen mode
local lsp_clients = {}

vim.keymap.set('n', '<leader>z', function()
	if vim.g.zen_mode_active then
		-- Exiting Zen Mode: Restart stopped LSP clients
		vim.cmd('ZenMode')
		for _, client_config in pairs(lsp_clients) do
			vim.lsp.start_client(client_config)
		end
		lsp_clients = {} -- Clear the stored clients
		vim.g.zen_mode_active = false
	else
		-- Entering Zen Mode: Stop LSP and clear diagnostics
		vim.cmd('ZenMode')
		local bufnr = vim.api.nvim_get_current_buf()
		for _, client in pairs(vim.lsp.get_clients({ bufnr = bufnr })) do
			table.insert(lsp_clients, client.config)
			vim.lsp.stop_client(client.id)
		end
		vim.diagnostic.reset(nil, bufnr)
		vim.g.zen_mode_active = true
	end
end, { noremap = true, silent = true })

-- Set colorscheme
vim.cmd [[colorscheme gruvbox]]

-- LSP setup
local lsp_zero = require('lsp-zero').preset({})
require("mason").setup()
require('mason-lspconfig').setup({
	ensure_installed = { 'bashls', 'pyright', 'ts_ls', 'lua_ls', 'rust_analyzer' },
	handlers = {
		lsp_zero.default_setup,
		lua_ls = function()
			local lua_opts = lsp_zero.nvim_lua_ls()
			require('lspconfig').lua_ls.setup(lua_opts)
		end,
	}
})


lsp_zero.on_attach(function(client, bufnr)
	lsp_zero.default_keymaps({ buffer = bufnr })

	-- Formatting on save (skip HTML)
	if client.server_capabilities.documentFormattingProvider and vim.bo[bufnr].filetype ~= 'html' then
		vim.api.nvim_create_autocmd("BufWritePre", {
			buffer = bufnr,
			callback = function() vim.lsp.buf.format({ async = false }) end
		})
	end

	-- Keybinding for manual formatting
	vim.api.nvim_buf_set_keymap(bufnr, "n", "<leader>f", "<cmd>lua vim.lsp.buf.format({ async = true })<CR>",
		{ noremap = true, silent = true })
end)

lsp_zero.setup()

-- Lazy install an LSP when requested
local function install_lsp(lsp_name)
	vim.cmd('MasonInstall ' .. lsp_name)
end

-- Function to check and install LSP on request
local function request_lsp_install(lsp_name)
	local present, lspconfig = pcall(require, 'lspconfig')

	if present and lspconfig[lsp_name] then
		lspconfig[lsp_name].setup({})
	else
		print('LSP not found. Installing ' .. lsp_name .. '...')
		install_lsp(lsp_name)
	end
end

-- Command to install LSP dynamically (e.g., `:LspInstall bashls`)
vim.api.nvim_create_user_command('LspInstall', function(opts)
	request_lsp_install(opts.args)
end, {
	nargs = 1,
	complete = function()
		-- Return a list of available LSPs for autocompletion
		return vim.tbl_keys(require('mason-lspconfig.mappings.server').package_to_lspconfig)
	end,
})

-- Example keybinding to install LSPs (optional)
vim.api.nvim_set_keymap('n', '<leader>li', ':LspInstall<Space>', { noremap = true, silent = false })

-- Enable line wrapping for log files
vim.cmd [[ autocmd BufRead,BufNewFile *.log setlocal wrap ]]

-- nvim-cmp setup
local cmp = require('cmp')
local cmp_action = require('lsp-zero').cmp_action()

cmp.setup({
	mapping = cmp.mapping.preset.insert({
		['<C-Space>'] = cmp.mapping.complete(),
		['<C-f>'] = cmp_action.luasnip_jump_forward(),
		['<C-b>'] = cmp_action.luasnip_jump_backward(),
		['<CR>'] = cmp.mapping.confirm({ select = false }),
		['<Tab>'] = cmp_action.tab_complete(),
		['<S-Tab>'] = cmp_action.select_prev_or_fallback(),
	})
})
-- Toggle "document mode" on and off
vim.api.nvim_set_keymap('n', '<leader>d', ':lua ToggleDocumentMode()<CR>', { noremap = true, silent = true })

-- Function to toggle between document mode and normal mode
function ToggleDocumentMode()
	if vim.opt.wrap:get() then
		-- Disable document mode
		vim.opt.wrap = false
		vim.opt.linebreak = false
		vim.opt.colorcolumn = ""
		vim.opt.number = true -- Turn line numbers back on
	else
		-- Enable document mode
		vim.opt.wrap = true
		vim.opt.linebreak = true
		vim.opt.textwidth = 80
		vim.opt.colorcolumn = "80"
		vim.opt.number = false
	end
end

-- Treesitter setup
require 'nvim-treesitter.configs'.setup {
	ensure_installed = { "javascript", "typescript", "lua", "bash", "html", "css", "go" },
	highlight = {
		enable = true
	},
	fold = { enable = true },
	indent = { enable = true }
}

-- Folding settings
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "nvim_treesitter#foldexpr()"
vim.opt.foldenable = false -- Disable folding at startup.
vim.opt.foldlevel = 99

-- Keymaps for folding
vim.keymap.set('n', '<space>f', 'za', { noremap = true, silent = true, desc = "Toggle fold under cursor" })
vim.keymap.set('n', '<space>F', 'zA', { noremap = true, silent = true, desc = "Toggle all folds under cursor" })
vim.keymap.set('n', 'zR', 'zR', { noremap = true, silent = true, desc = "Open all folds" })
vim.keymap.set('n', 'zM', 'zM', { noremap = true, silent = true, desc = "Close all folds" })

-- Telescope setup
local builtin = require('telescope.builtin')
vim.keymap.set('n', '<leader>ff', builtin.find_files, {})
vim.keymap.set('n', '<leader>fg', builtin.live_grep, {})
vim.keymap.set('n', '<leader>fb', builtin.buffers, {})
vim.keymap.set('n', '<leader>fh', builtin.help_tags, {})

-- Harpoon setup
local mark = require("harpoon.mark")
local ui = require("harpoon.ui")

vim.keymap.set("n", "<leader>a", mark.add_file)
vim.keymap.set("n", "<C-e>", ui.toggle_quick_menu)

vim.keymap.set("n", "<C-h>", function() ui.nav_file(1) end)
vim.keymap.set("n", "<C-t>", function() ui.nav_file(2) end)
vim.keymap.set("n", "<C-n>", function() ui.nav_file(3) end)
vim.keymap.set("n", "<C-s>", function() ui.nav_file(4) end)
