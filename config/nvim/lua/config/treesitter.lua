local ok, treesitter = pcall(require, "nvim-treesitter")
if not ok then
  return
end

treesitter.setup({
  install_dir = vim.fn.stdpath("data") .. "/site",
})

treesitter.install({
  "bash",
  "java",
  "json",
  "just",
  "markdown",
  "markdown_inline",
  "proto",
  "python",
  "toml",
  "typescript",
  "vim",
  "yaml",
})

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
  callback = function()
    pcall(vim.treesitter.start)
  end,
})

local function set_toml_highlights()
  vim.api.nvim_set_hl(0, "@markup.heading.toml", { link = "Title" })
  vim.api.nvim_set_hl(0, "@operator.toml", { fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg })
end

set_toml_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("treesitter_toml_highlights", { clear = true }),
  callback = set_toml_highlights,
})
