-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

vim.pack.add {
  { src = 'https://github.com/nvim-neo-tree/neo-tree.nvim', version = vim.version.range '*' },
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/MunifTanjim/nui.nvim',
}

vim.keymap.set('n', '<leader>e', '<Cmd>Neotree reveal<CR>', { desc = 'File [E]xplorer', silent = true })

require('neo-tree').setup {
  filesystem = {
    filtered_items = {
      visible = true,
    },
    window = {
      mappings = {
        ['<leader>e'] = 'close_window',
        ['<space>'] = 'none',
      },
    },
  },
}

-- Always open the tree on startup (but not for git commit messages)
vim.api.nvim_create_autocmd('VimEnter', {
  callback = function()
    if vim.bo.filetype:match '^git' then return end
    vim.cmd(vim.fn.argc() == 0 and 'Neotree focus' or 'Neotree show')
  end,
})
