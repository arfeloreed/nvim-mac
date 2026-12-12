-- nvim-lspconfig only ships the server configs (lsp/*.lua) here; servers are configured
-- and started with Neovim 0.11's vim.lsp.config / vim.lsp.enable (:h lspconfig-nvim-0.11).
return {
	"neovim/nvim-lspconfig",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = {
		"hrsh7th/cmp-nvim-lsp",
		{ "antosha417/nvim-lsp-file-operations", config = true },
	},
	config = function()
		local cmp_nvim_lsp = require("cmp_nvim_lsp")

		local keymap = vim.keymap -- for conciseness

		-- what the `float = true` jump option did before Neovim 0.12 deprecated it
		local function show_float_on_jump(diagnostic, bufnr)
			if diagnostic then
				vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
			end
		end

		-- Copilot sends every file it attaches to to GitHub, so it never attaches to env files,
		-- where secrets live (.env, .env.local, .envrc, prod.env)
		local function is_env_file(bufnr)
			local name = vim.fs.basename(vim.api.nvim_buf_get_name(bufnr))
			return name:match("^%.env") ~= nil or name:match("%.env$") ~= nil
		end

		local function set_copilot_keys(bufnr)
			local opts = { buffer = bufnr, silent = true }

			opts.desc = "Accept the Copilot suggestion"
			keymap.set("i", "<A-l>", vim.lsp.inline_completion.get, opts)

			opts.desc = "Show the next Copilot suggestion"
			keymap.set("i", "<A-j>", function()
				vim.lsp.inline_completion.select({ count = 1 })
			end, opts)

			opts.desc = "Show the previous Copilot suggestion"
			keymap.set("i", "<A-k>", function()
				vim.lsp.inline_completion.select({ count = -1 })
			end, opts)
		end

		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("UserLspConfig", {}),
			callback = function(ev)
				-- Copilot attaches to every file and only writes suggestions, so it gets its own keys;
				-- the code keys below stay with the real language servers (gt, gi and K keep their
				-- Vim meaning in files that have none)
				local client = vim.lsp.get_client_by_id(ev.data.client_id)
				if client and client.name == "copilot" then
					set_copilot_keys(ev.buf)
					return
				end

				-- ruff's hover only explains noqa codes; K shows pyright's instead (Ruff's Neovim docs)
				if client and client.name == "ruff" then
					client.server_capabilities.hoverProvider = false
				end

				-- Buffer local mappings.
				-- See `:help vim.lsp.*` for documentation on any of the below functions
				local opts = { buffer = ev.buf, silent = true }

				-- set keybinds
				opts.desc = "Show LSP references"
				keymap.set("n", "gR", "<cmd>Telescope lsp_references<CR>", opts) -- show definition, references

				opts.desc = "Go to declaration"
				keymap.set("n", "gD", vim.lsp.buf.declaration, opts) -- go to declaration

				opts.desc = "Show LSP definitions"
				keymap.set("n", "gd", "<cmd>Telescope lsp_definitions<CR>", opts) -- show lsp definitions

				opts.desc = "Show LSP implementations"
				keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts) -- show lsp implementations

				opts.desc = "Show LSP type definitions"
				keymap.set("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", opts) -- show lsp type definitions

				opts.desc = "See available code actions"
				keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, opts) -- see available code actions, in visual mode will apply to selection

				opts.desc = "Smart rename"
				keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts) -- smart rename

				opts.desc = "Show buffer diagnostics"
				keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts) -- show  diagnostics for file

				opts.desc = "Show line diagnostics"
				keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts) -- show diagnostics for line

				opts.desc = "Go to previous diagnostic"
				keymap.set("n", "[d", function()
					vim.diagnostic.jump({ count = -1, on_jump = show_float_on_jump })
				end, opts) -- jump to previous diagnostic in buffer

				opts.desc = "Go to next diagnostic"
				keymap.set("n", "]d", function()
					vim.diagnostic.jump({ count = 1, on_jump = show_float_on_jump })
				end, opts) -- jump to next diagnostic in buffer

				opts.desc = "Show documentation for what is under cursor"
				keymap.set("n", "K", vim.lsp.buf.hover, opts) -- show documentation for what is under cursor

				opts.desc = "Restart LSP"
				-- Neovim 0.12's own :lsp command; nvim-lspconfig no longer defines :LspRestart there
				keymap.set("n", "<leader>rs", "<cmd>lsp restart<CR>", opts)
			end,
		})

		-- Change the Diagnostic symbols in the sign column (gutter)
		local severity = vim.diagnostic.severity
		vim.diagnostic.config({
			signs = {
				text = {
					[severity.ERROR] = " ",
					[severity.WARN] = " ",
					[severity.HINT] = "󰠠 ",
					[severity.INFO] = " ",
				},
			},
		})

		-- used to enable autocompletion (applies to every server)
		vim.lsp.config("*", {
			capabilities = cmp_nvim_lsp.default_capabilities(),
		})

		-- lua server: make the language server recognize the "vim" global
		vim.lsp.config("lua_ls", {
			settings = {
				Lua = {
					diagnostics = {
						globals = { "vim" },
					},
				},
			},
		})

		-- pyright gives Python go to definition, references, rename, hover and completion. Its own
		-- problems and import sorting are off, so ruff stays the one Python reporter (Ruff's
		-- Neovim docs: https://docs.astral.sh/ruff/editors/setup/#neovim)
		vim.lsp.config("pyright", {
			settings = {
				pyright = {
					disableOrganizeImports = true,
				},
				python = {
					analysis = {
						ignore = { "*" },
					},
				},
			},
		})

		vim.lsp.config("copilot", {
			root_dir = function(bufnr, on_dir)
				if not is_env_file(bufnr) then
					on_dir(vim.fs.root(bufnr, { ".git" }))
				end
			end,
		})

		-- the only servers that start; mason-lspconfig's automatic_enable is off (see mason.lua)
		vim.lsp.enable({
			"ruff", -- python problems and formatting
			"pyright", -- python go to definition, hover and completion
			"ts_ls", -- js/ts
			"html",
			"cssls",
			"lua_ls",
			"tailwindcss",
			"copilot", -- suggestions for every file; sign in once with :LspCopilotSignIn
		})

		-- Copilot's suggestions show as grey text after the cursor in Insert mode
		vim.lsp.inline_completion.enable()
	end,
}
