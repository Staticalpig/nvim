-- ~/.config/nvim/lua/plugins/run.lua
--
-- A JetBrains-style "Run" button for LazyVim.
--   <leader>rr  run the current project/file as a background task (output in a panel)
--   <leader>rt  run it in an interactive terminal (use this when the program reads stdin)
--   <leader>rT  pick from Overseer's auto-detected templates (cargo, go, make, npm, ...)
--   <leader>rc  run an arbitrary shell command as a task
--   <leader>ro  toggle the task list
--   <leader>rq  quick action on a task (restart, stop, open output, ...)
--
-- Requires the `editor.overseer` extra (:LazyExtras).
--
-- Per-project override: create a `.lazy.lua` or `.nvim.lua` in the project root with
--   vim.g.run_cmd = { "go", "run", "./cmd/server" }
--   return {}

local function root()
  local ok, dir = pcall(function()
    return LazyVim.root()
  end)
  return (ok and dir) or vim.uv.cwd()
end

local function has_file(name)
  return vim.fn.filereadable(root() .. "/" .. name) == 1
end

local function is_compose()
  local ft = vim.bo.filetype
  local name = vim.fn.expand("%:t")
  return ft:match("docker%-compose") ~= nil
    or (ft == "yaml" and name:match("compose") ~= nil)
    or (ft == "yaml" and name:match("^docker%-compose") ~= nil)
end

--- What does "run" mean for the current buffer? Returns a command list, or nil.
local function run_cmd()
  -- project-level override wins
  if vim.g.run_cmd then
    return vim.g.run_cmd
  end

  local ft = vim.bo.filetype
  local file = vim.fn.expand("%:p")

  if is_compose() then
    return { "docker", "compose", "-f", file, "up", "--build" }
  end

  if ft == "go" then
    -- go run on the package of the current file; swap for { "go", "run", "./cmd/app" }
    return { "go", "run", vim.fn.expand("%:p:h") }
  elseif ft == "rust" then
    return { "cargo", "run" }
  elseif ft == "python" then
    if has_file("pyproject.toml") and vim.fn.executable("uv") == 1 then
      return { "uv", "run", file }
    end
    local venv = os.getenv("VIRTUAL_ENV")
    return { venv and (venv .. "/bin/python") or "python3", file }
  elseif ft == "java" then
    if has_file("gradlew") then
      return { "./gradlew", "run" }
    elseif has_file("pom.xml") then
      return { "mvn", "-q", "compile", "exec:java" }
    end
    return nil -- single-file / no build tool: use the debugger instead (<leader>dc)
  elseif ft == "dockerfile" then
    return { "docker", "build", "-f", file, "-t", vim.fn.fnamemodify(root(), ":t"):lower(), root() }
  elseif ft == "sh" or ft == "bash" or ft == "zsh" then
    return { "bash", file }
  elseif ft == "lua" then
    return { "nvim", "-l", file }
  end
  return nil
end

--- Filetypes whose plugin owns the build. Returns true if it took care of things,
--- in which case no Overseer task / terminal should be started.
local function handled_by_plugin()
  local ft = vim.bo.filetype

  if ft == "tex" or ft == "plaintex" then
    -- :VimtexCompile toggles continuous mode; :VimtexCompileSS is a single run.
    -- Swap the command below if you prefer one-shot builds.
    if vim.fn.exists(":VimtexCompile") ~= 2 then
      vim.notify(
        ("VimTeX is not active in this buffer (filetype=%q).\nCheck :set ft? and :checkhealth vimtex."):format(ft),
        vim.log.levels.WARN,
        { title = "Run" }
      )
      return true
    end
    vim.cmd.VimtexCompile()
    -- No VimtexView here: the PDF does not exist yet on a first compile.
    -- vim.g.vimtex_view_automatic (on by default) opens the viewer once a
    -- compile succeeds. Use <localleader>lv to open it manually.
    return true
  end

  return false
end

local function no_cmd()
  vim.notify(
    ("No run command for filetype %q.\nSet vim.g.run_cmd in a project .lazy.lua, or use <leader>rT."):format(
      vim.bo.filetype
    ),
    vim.log.levels.WARN,
    { title = "Run" }
  )
end

--- Run as an Overseer task: output in the task panel, non-blocking, restartable.
local function run_task()
  if handled_by_plugin() then
    return
  end
  local cmd = run_cmd()
  if not cmd then
    return no_cmd()
  end
  local overseer = require("overseer")
  local task = overseer.new_task({
    name = table.concat(cmd, " "),
    cmd = cmd,
    cwd = root(),
    components = { "default" },
  })
  task:start()
  overseer.open({ enter = false, direction = "bottom" })
end

--- Run in a real terminal: use when the program is interactive or needs a TTY.
local function run_terminal()
  if handled_by_plugin() then
    return
  end
  local cmd = run_cmd()
  if not cmd then
    return no_cmd()
  end
  local parts = {}
  for _, arg in ipairs(cmd) do
    parts[#parts + 1] = vim.fn.shellescape(arg)
  end
  Snacks.terminal.open(table.concat(parts, " "), {
    cwd = root(),
    interactive = true,
    win = { position = "bottom", height = 0.4 },
  })
end

return {
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>r", group = "run", icon = " " },
      },
    },
  },

  {
    "stevearc/overseer.nvim",
    optional = true,
    keys = {
      { "<leader>rr", run_task, desc = "Run (task)" },
      { "<leader>rt", run_terminal, desc = "Run (terminal)" },
      { "<leader>rT", "<cmd>OverseerRun<cr>", desc = "Run template..." },
      { "<leader>rc", "<cmd>OverseerRunCmd<cr>", desc = "Run shell command..." },
      { "<leader>ro", "<cmd>OverseerToggle<cr>", desc = "Toggle task list" },
      { "<leader>rq", "<cmd>OverseerQuickAction<cr>", desc = "Task quick action" },
    },
  },

  -- JetBrains/VS Code-ish debugger keys on top of LazyVim's <leader>d mappings.
  -- Shift-F11 only works in terminals that send modified function keys (kitty, ghostty, wezterm).
  {
    "mfussenegger/nvim-dap",
    optional = true,
    keys = {
      {
        "<F5>",
        function()
          require("dap").continue()
        end,
        desc = "Debug: Start/Continue",
      },
      {
        "<F9>",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Debug: Toggle Breakpoint",
      },
      {
        "<F10>",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: Step Over",
      },
      {
        "<F11>",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: Step Into",
      },
      {
        "<S-F11>",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: Step Out",
      },
      {
        "<S-F5>",
        function()
          require("dap").terminate()
        end,
        desc = "Debug: Stop",
      },
    },
  },
}
