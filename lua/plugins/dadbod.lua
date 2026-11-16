-- ~/.config/nvim/lua/plugins/dadbod.lua
--
-- Database tooling, roughly the DataGrip tool window inside Neovim.
-- Requires the `lang.sql` extra (:LazyExtras), which pulls in vim-dadbod,
-- vim-dadbod-ui and vim-dadbod-completion.
--
--   :DBUI          open the connection browser (saved queries, tables, schema)
--   :DBUIToggle    toggle it
--   :DB <url> ...  one-off query against a URL
--
-- In a .sql buffer opened from DBUI, <leader>S (or :w) executes the query and
-- opens the result; completion of table and column names comes from the live
-- connection, so it is schema-aware the way JetBrains is.
--
-- vim-dadbod shells out to the real CLI clients, so install what you need:
--   sudo pacman -S postgresql mariadb-clients sqlite
--
-- Connections. Prefer env vars or a project-local .lazy.lua over hardcoding
-- credentials here; this file is probably in a git repo.

vim.g.dbs = {
  { name = "local-pg", url = "postgresql://postgres:postgres@localhost:5432/postgres" },
  { name = "local-mysql", url = "mysql://root:root@localhost:3306/mysql" },
  -- { name = "dev", url = os.getenv("DATABASE_URL") or "" },
}

-- Filter out entries whose env var was unset.
vim.g.dbs = vim.tbl_filter(function(db)
  return db.url and db.url ~= ""
end, vim.g.dbs)

-- UI behaviour
vim.g.db_ui_use_nerd_fonts = 1
vim.g.db_ui_win_position = "left"
vim.g.db_ui_winwidth = 35
vim.g.db_ui_show_database_icon = 1
vim.g.db_ui_force_echo_notifications = 1
-- Where saved queries live. Keep them in a project folder if you want them in git.
vim.g.db_ui_save_location = vim.fn.stdpath("data") .. "/db_ui"
-- Set to 1 if you want :w in a query buffer to execute it.
vim.g.db_ui_execute_on_save = 0

return {
  {
    "kristijanhusak/vim-dadbod-ui",
    optional = true,
    keys = {
      { "<leader>D", "<cmd>DBUIToggle<cr>", desc = "Database UI" },
    },
  },

  -- Treat .sql files inside a project's migrations/queries dirs as sql (usually
  -- automatic, but sqlc/goose files sometimes land as plain text).
  {
    "nvim-treesitter/nvim-treesitter",
    optional = true,
    opts = { ensure_installed = { "sql" } },
  },
}
