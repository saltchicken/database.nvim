-- dadbod.lua

if vim.g.loaded_dadbod or vim.o.cp then
  return
end
vim.g.loaded_dadbod = 1

vim.g.db_adapters = vim.g.db_adapters or {}

vim.tbl_extend('keep', vim.g.db_adapters, {
  sqlite3 = 'sqlite',
  postgres = 'postgresql',
  trino = 'presto',
})

vim.g['db_adapter_mongodb#srv'] = vim.g['db_adapter_mongodb#srv'] or 'db#adapter#mongodb#'
vim.g['db_adapter_rediss'] = vim.g['db_adapter_rediss'] or 'db#adapter#redis#'

vim.g.dbext_schemes = vim.g.dbext_schemes or {}

vim.tbl_extend('keep', vim.g.dbext_schemes, {
  ASA = 'sybase',
  MYSQL = 'mysql',
  ORA = 'oracle',
  PGSQL = 'postgresql',
  SQLITE = 'sqlite',
  SQLSRV = 'sqlserver',
})

local function manage_dbext()
  return vim.b.dadbod_manage_dbext or vim.g.dadbod_manage_dbext
end

vim.api.nvim_create_user_command('DB', function(opts)
  -- Assuming db#execute_command will be available in a Lua module
  -- local db = require('dadbod.db')
  -- local args = table.concat(opts.fargs, ' ')
  -- local result = db.execute_command(opts.mods, opts.bang, opts.line1, opts.count, args)
  -- vim.cmd(result)
  -- For now, we'll just print a message
  print("DB command is not fully implemented in Lua yet.")
end, {
  bang = true,
  nargs = '?',
  range = -1,
  complete = 'custom,v:lua.db_command_complete', -- Assuming a completion function will be created
})

local group = vim.api.nvim_create_augroup('dadbod', { clear = true })

vim.api.nvim_create_autocmd('User', {
  pattern = 'dbextPreConnection',
  group = group,
  callback = function()
    if manage_dbext() then
      -- Assuming db#clobber_dbext will be available in a Lua module
      -- require('dadbod.db').clobber_dbext()
    end
  end,
})

vim.api.nvim_create_autocmd('BufNewFile', {
  pattern = 'Result,Result-*',
  group = group,
  callback = function()
    if manage_dbext() and vim.fn.getbufvar('#', 'dbext_buffer_defaulted') then
      vim.fn.setbufvar('#', 'dbext_buffer_defaulted', '0-by-dadbod')
    end
  end,
})

vim.api.nvim_create_autocmd('BufReadPost', {
  pattern = '*.dbout',
  group = group,
  callback = function()
    vim.opt_local.tabstop = 8
  end,
})
