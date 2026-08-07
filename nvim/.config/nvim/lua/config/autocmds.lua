-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Autoformat + Autosave when exiting Insert mode (pressing Escape)
-- NOTE: Merged into a single autocmd to avoid a race condition where save
-- would fire before the async formatter finished, causing double LSP triggers.
vim.api.nvim_create_autocmd("InsertLeave", {
  group = vim.api.nvim_create_augroup("FormatAndSaveOnInsertLeave", { clear = true }),
  callback = function()
    -- Format first (synchronously so save always captures the formatted output)
    if LazyVim and LazyVim.format and LazyVim.format.enabled() then
      LazyVim.format({ async = false })
    end

    -- Then save, if the buffer is a real file and was modified
    local buf = vim.api.nvim_get_current_buf()
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= "" and vim.bo[buf].modified then
      vim.cmd("silent! write")
    end
  end,
})

-- Autosave after normal-mode edits (dd, dw, ciw, p, u, etc.)
-- Uses a debounce timer so rapid operations (e.g. 5dd) don't hammer the disk.
-- No formatting here — format only runs on InsertLeave to avoid reformatting mid-workflow.
local _autosave_timer = nil
vim.api.nvim_create_autocmd("TextChanged", {
  group = vim.api.nvim_create_augroup("AutoSaveOnTextChanged", { clear = true }),
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    local name = vim.api.nvim_buf_get_name(buf)
    if name == "" or not vim.bo[buf].modified then
      return
    end

    -- Cancel any pending save and schedule a fresh one
    if _autosave_timer then
      _autosave_timer:stop()
      _autosave_timer:close()
    end
    _autosave_timer = vim.uv.new_timer()
    _autosave_timer:start(300, 0, vim.schedule_wrap(function()
      -- Re-check: buffer might have been saved or closed in the interim
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].modified then
        vim.cmd("silent! write")
      end
      _autosave_timer:close()
      _autosave_timer = nil
    end))
  end,
})

