-- init.lua - Full Neovim setup (lazy.nvim, Mason, LSP, cmp, autopairs, formatting)
-- Place this at ~/.config/nvim/init.lua

vim.g.mapleader = " "

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)
vim.keymap.set("n", "<Tab>", ":bn<CR>", { silent = true })
vim.keymap.set("n", "<S-Tab>", ":bp<CR>", { silent = true })

-- Plugins
require("lazy").setup({
  -- essentials
  { "nvim-lua/plenary.nvim" },

  -- mason + lsp
  { "williamboman/mason.nvim" },
  { "williamboman/mason-lspconfig.nvim" },
  { "neovim/nvim-lspconfig" },

  -- completion & snippets
  { "hrsh7th/nvim-cmp" },
  { "hrsh7th/cmp-nvim-lsp" },
  { "hrsh7th/cmp-buffer" },
  { "hrsh7th/cmp-path" },
  { "saadparwaiz1/cmp_luasnip" },
  { "L3MON4D3/LuaSnip" },

  -- autopairs
  { "windwp/nvim-autopairs" },

  -- formatting & linting
  { "stevearc/conform.nvim" },
  { "mfussenegger/nvim-lint" },
})

-- Basic UI/options
local o = vim.opt
o.number = true
o.relativenumber = false
o.clipboard = "unnamedplus"
o.mouse = "a"
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.swapfile = false
o.backup = false
o.undodir = vim.fn.stdpath("data") .. "/undo"
o.undofile = true
o.termguicolors = true
o.signcolumn = "yes"

-- Keymap helper
local map = vim.keymap.set
local opts = { noremap = true, silent = true }

-- ========== CMP (completion) ==========
local ok_cmp, cmp = pcall(require, "cmp")
local ok_luasnip, luasnip = pcall(require, "luasnip")
if ok_cmp then
  cmp.setup({
    mapping = {
      ["<C-Space>"] = cmp.mapping.complete(),
      ["<CR>"] = cmp.mapping.confirm({ select = true }),
      ["<Tab>"] = cmp.mapping(function(fallback) if cmp.visible() then cmp.select_next_item() elseif ok_luasnip and luasnip.expand_or_jumpable() then luasnip.expand_or_jump() else fallback() end end, { "i", "s" }),
      ["<S-Tab>"] = cmp.mapping(function(fallback) if cmp.visible() then cmp.select_prev_item() elseif ok_luasnip and luasnip.jumpable(-1) then luasnip.jump(-1) else fallback() end end, { "i", "s" }),
    },

    sources = cmp.config.sources({
      { name = "nvim_lsp" },
      (ok_luasnip and { name = "luasnip" } or nil),
    }, {
      { name = "buffer" },
      { name = "path" },
    }),
  })
end

-- ========== nvim-autopairs ==========
pcall(function()
  local npairs_ok, npairs = pcall(require, "nvim-autopairs")
  if npairs_ok then
    npairs.setup({ check_ts = true })
    if ok_cmp then
      -- integrate with nvim-cmp so parentheses are added on confirm
      local cmp_autopairs = require("nvim-autopairs.completion.cmp")
      cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
    end
  end
end)

-- ========== Mason + LSP ==========
pcall(require, "mason").setup()
local mason_lsp_ok, mason_lsp = pcall(require, "mason-lspconfig")
if mason_lsp_ok then
  mason_lsp.setup({ ensure_installed = { "pyright" } })
end

local lsp_ok, lspconfig = pcall(require, "lspconfig")
if lsp_ok then
  local on_attach = function(_, bufnr)
    local bufmap = function(mode, lhs, rhs) map(mode, lhs, rhs, { buffer = bufnr, silent = true }) end
    bufmap("n", "gd", vim.lsp.buf.definition)
    bufmap("n", "gD", vim.lsp.buf.declaration)
    bufmap("n", "gi", vim.lsp.buf.implementation)
    bufmap("n", "K", vim.lsp.buf.hover)
    bufmap("n", "<leader>rn", vim.lsp.buf.rename)
    bufmap("n", "<leader>ca", vim.lsp.buf.code_action)
    bufmap("n", "<leader>f", function() vim.lsp.buf.format({ async = true }) end)
  end

  local capabilities = {}
  local ok_cmp_nvim_lsp, cmp_nvim_lsp = pcall(require, "cmp_nvim_lsp")
  if ok_cmp_nvim_lsp then capabilities = cmp_nvim_lsp.default_capabilities() end

  pcall(function() lspconfig.pyright.setup({ on_attach = on_attach, capabilities = capabilities }) end)
end

-- ========== Conform (format on save) ==========
pcall(function()
  local conform = require("conform")
  conform.setup({
    formatters_by_ft = {
      python = { "ruff", "black" },
      lua = { "stylua" },
      javascript = { "prettier" },
      typescript = { "prettier" },
      go = { "gofmt" },
      rust = { "rustfmt" },
      ["*"] = { "trim_whitespace" },
    },
  })

  vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = { "*.py", "*.js", "*.ts", "*.go", "*.rs", "*.c", "*.cpp", "*.lua" },
    callback = function() require("conform").format({ async = false }) end,
  })
end)

-- ========== UI ==========
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
vim.cmd("colorscheme sorbet")
-- helpful message
vim.schedule(function()
  print("Config updated: autopairs integrated, LSP (pyright) configured, format-on-save via conform")
end)
-- lua/my/python_auto.lua
local lspconfig = require("lspconfig")
local mason_lsp = require("mason-lspconfig")
local cmp = require("cmp")

-- setup nvim-cmp
local luasnip = require("luasnip")
require("luasnip.loaders.from_vscode").lazy_load()  -- friendly-snippets

cmp.setup({
  snippet = {
    expand = function(args) luasnip.lsp_expand(args.body) end,
  },
  mapping = {
    ["<C-Space>"] = cmp.mapping.complete(),
    ["<C-e>"] = cmp.mapping.close(),
    ["<CR>"] = cmp.mapping.confirm({ select = true }),
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then cmp.select_next_item()
      elseif luasnip.expand_or_jumpable() then luasnip.expand_or_jump()
      else fallback() end
    end, {"i","s"}),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then cmp.select_prev_item()
      elseif luasnip.jumpable(-1) then luasnip.jump(-1)
      else fallback() end
    end, {"i","s"}),
  },
  sources = {
    { name = "nvim_lsp" },
    { name = "luasnip" },
    { name = "buffer" },
    { name = "path" },
  },
})

-- make LSP capabilities compatible with nvim-cmp
local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- install / ensure servers (mason-lspconfig helps)
mason_lsp.setup {
  ensure_installed = { "pyright" },
}

-- standard on_attach: keymaps for LSP
local on_attach = function(client, bufnr)
  local function buf_set_keymap(...) vim.api.nvim_buf_set_keymap(bufnr, ...) end
  local opts = { noremap=true, silent=true }

  buf_set_keymap("n", "gd", "<cmd>lua vim.lsp.buf.definition()<CR>", opts)
  buf_set_keymap("n", "K",  "<cmd>lua vim.lsp.buf.hover()<CR>", opts)
  buf_set_keymap("n", "gi", "<cmd>lua vim.lsp.buf.implementation()<CR>", opts)
  buf_set_keymap("n", "<leader>rn", "<cmd>lua vim.lsp.buf.rename()<CR>", opts)
  buf_set_keymap("n", "<leader>ca", "<cmd>lua vim.lsp.buf.code_action()<CR>", opts)
end

-- finally: setup pyright
lspconfig.pyright.setup{
  on_attach = on_attach,
  capabilities = capabilities,
  settings = {
    python = {
      analysis = {
        -- optional: tweak type checking level etc.
        typeCheckingMode = "basic",
      }
    }
  }
}
