return {
	"ThePrimeagen/harpoon",
	config = function()
		local harpoon = require("harpoon")
		local mark = require("harpoon.mark")
		local ui = require("harpoon.ui")

		-- harpoon v1 reads its data file only at startup, then writes this folder's list from
		-- memory on every change, file switch and quit. With two Neovims in one folder, the one
		-- opened first wrote its old list over the files the other one added. Reading the file
		-- again before each use and each save keeps the file the one source of truth.
		-- harpoon.setup() is that read; pass the same options here if the spec ever gives it any.
		local function with_reload(fn)
			return function()
				harpoon.setup()
				return fn()
			end
		end

		-- harpoon's own BufLeave and VimLeave autocmd saves without reading first; replace it.
		vim.api.nvim_clear_autocmds({ group = "THE_PRIMEAGEN_HARPOON", event = { "BufLeave", "VimLeave" } })
		vim.api.nvim_create_autocmd({ "BufLeave", "VimLeave" }, {
			group = vim.api.nvim_create_augroup("HarpoonSharedList", {}),
			callback = with_reload(mark.store_offset),
		})

		-- harpoon adds a file without a word, so say what happened
		local function add_current_file()
			local existing = mark.get_current_index()
			if mark.valid_index(existing) then
				vim.notify(("Harpoon: %s is already file %d"):format(mark.get_marked_file_name(existing), existing))
				return
			end
			mark.add_file()
			local added = mark.get_current_index()
			vim.notify(("Harpoon: added %s as file %d"):format(mark.get_marked_file_name(added), added))
		end

		local function nav_file(index)
			return with_reload(function()
				ui.nav_file(index)
			end)
		end

		vim.keymap.set("n", "<leader>a", with_reload(add_current_file), { desc = "Harpoon: add this file" })
		vim.keymap.set("n", "<A-e>", with_reload(ui.toggle_quick_menu), { desc = "Harpoon: open the file list" })

		vim.keymap.set("n", "<A-1>", nav_file(1), { desc = "Harpoon: go to file 1" })
		vim.keymap.set("n", "<A-2>", nav_file(2), { desc = "Harpoon: go to file 2" })
		vim.keymap.set("n", "<A-3>", nav_file(3), { desc = "Harpoon: go to file 3" })
		vim.keymap.set("n", "<A-4>", nav_file(4), { desc = "Harpoon: go to file 4" })
	end,
}
