return {
	"ThePrimeagen/harpoon",
	config = function()
		local mark = require("harpoon.mark")
		local ui = require("harpoon.ui")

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

		vim.keymap.set("n", "<leader>a", add_current_file, { desc = "Harpoon: add this file" })
		vim.keymap.set("n", "<A-e>", ui.toggle_quick_menu, { desc = "Harpoon: open the file list" })

		vim.keymap.set("n", "<A-1>", function()
			ui.nav_file(1)
		end, { desc = "Harpoon: go to file 1" })
		vim.keymap.set("n", "<A-2>", function()
			ui.nav_file(2)
		end, { desc = "Harpoon: go to file 2" })
		vim.keymap.set("n", "<A-3>", function()
			ui.nav_file(3)
		end, { desc = "Harpoon: go to file 3" })
		vim.keymap.set("n", "<A-4>", function()
			ui.nav_file(4)
		end, { desc = "Harpoon: go to file 4" })
	end,
}
