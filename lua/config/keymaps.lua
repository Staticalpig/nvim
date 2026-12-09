-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local map = vim.keymap.set

--- CUSTOM NAVIGATION KEYMAPS ----

-- 'dgl` (delete to end) or 'ygh' (yank to start)
map({ "n", "v", "o" }, "gh", "^", { desc = "Go to start of line" })
map({ "n", "v", "o" }, "gl", "$", { desc = "Go to end of line" })

-- Command mode on "ö"
map({ "n", "v" }, "ö", ":", { desc = "Command mode" })

-- Forward search on ä
map({ "n", "v" }, "ä", "/", { desc = "Search forward" })

-- Exit Insert mode with jk
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })

--- CUSTOM BUFFER NAVIGATION KEYMAPS ---

-- Cycle through open files like browser tabs
map("n", "<C-Tab>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next Buffer" })
map("n", "<C-S-Tab>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Previous Buffer" })

-- NOTE: <C-w> is remapped to "close window" further down, so nothing here may
-- use `remap = true` with a <C-w>... right-hand side, or it will hit that mapping
-- instead of Vim's built-in window commands. Use :split/:vsplit etc. directly.

-- Split and MOVE the current buffer into the new window (VS Code style),
-- instead of showing the same file twice. The original window switches to the
-- most recently used buffer that isn't already on screen, or an empty buffer.
local function split_move(cmd)
  local buf = vim.api.nvim_get_current_buf()
  local old_win = vim.api.nvim_get_current_win()

  -- Pick a replacement for the old window before splitting
  local infos = vim.fn.getbufinfo({ buflisted = 1 })
  table.sort(infos, function(a, b)
    return a.lastused > b.lastused
  end)
  local repl
  for _, info in ipairs(infos) do
    if info.bufnr ~= buf and #info.windows == 0 then
      repl = info.bufnr
      break
    end
  end

  if not repl then
    -- Empty placeholder that wipes itself once it's no longer shown,
    -- so these don't pile up in the bufferline
    repl = vim.api.nvim_create_buf(true, false)
    vim.bo[repl].bufhidden = "wipe"
  end

  vim.cmd(cmd) -- new window is now current and shows `buf`
  vim.api.nvim_win_set_buf(old_win, repl)
end

-- Horizontal split
map("n", "<leader>-", function()
  split_move("belowright split")
end, { desc = "Move Buffer to Split Below" })

-- Vertical split (Nordic-friendly: single quote next to ä/æ)
-- Swap "'" for "_" if you prefer Shift + -
map("n", "<leader>'", function()
  split_move("belowright vsplit")
end, { desc = "Move Buffer to Split Right" })
map("n", "<leader>|", function()
  split_move("belowright vsplit")
end, { desc = "Move Buffer to Split Right" })

-- LazyVim's defaults for these use `remap = true` on <C-w>..., which would
-- close the buffer because of the <C-w> mapping below. Redefine them safely.
map("n", "<C-h>", "<cmd>wincmd h<cr>", { desc = "Go to Left Window" })
map("n", "<C-j>", "<cmd>wincmd j<cr>", { desc = "Go to Lower Window" })
map("n", "<C-k>", "<cmd>wincmd k<cr>", { desc = "Go to Upper Window" })
map("n", "<C-l>", "<cmd>wincmd l<cr>", { desc = "Go to Right Window" })
map("n", "<leader>wd", "<cmd>close<cr>", { desc = "Delete Window" })

-- Restore <Space>w for all other window commands (moving, resizing, etc.)
map("n", "<leader>w", "<C-w>", { desc = "Windows", remap = false })

-- Close the current WINDOW (the buffer stays open in the buffer list).
-- If this is the only editor window left (ignoring sidebars like neo-tree,
-- aerial, DBUI, overseer...), close the buffer instead so Neovim doesn't quit
-- or leave you staring at just a file tree.
map("n", "<C-w>", function()
  local cur = vim.api.nvim_get_current_win()
  local function is_editor(win)
    local cfg = vim.api.nvim_win_get_config(win)
    local b = vim.api.nvim_win_get_buf(win)
    return cfg.relative == "" and vim.bo[b].buftype == ""
  end

  local editors = vim.tbl_filter(is_editor, vim.api.nvim_tabpage_list_wins(0))
  if is_editor(cur) and #editors <= 1 then
    Snacks.bufdelete()
    return
  end
  if not pcall(vim.api.nvim_win_close, cur, false) then
    Snacks.bufdelete()
  end
end, { desc = "Close Window" })

-- Force close current buffer (discards unsaved changes)
map("n", "<C-S-w>", function()
  Snacks.bufdelete({ force = true })
end, { desc = "Force Close Buffer (Discard Changes)" })
