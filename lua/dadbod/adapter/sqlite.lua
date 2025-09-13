local M = {}

-- Assuming a url utility module will be created
-- local url_util = require('dadbod.db.url')

function M.canonicalize(url)
  -- return url_util.canonicalize_file(url)
  return url
end

function M.test_file(file)
  if vim.fn.getfsize(file) >= 100 and vim.fn.readfile(file, '', 1)[1]:match('^SQLite format 3\n') then
    return 1
  end
end

local session

local function path(url)
  -- local file_path = url_util.file_path(url)
  local file_path = url:gsub('sqlite://', '')
  if file_path:match('^[\]?= ?$') or file_path == '' then
    if not session then
      session = vim.fn.tempname() .. '.sqlite3'
    end
    return session
  end
  return file_path
end

function M.dbext(url)
  return { dbname = path(url) }
end

function M.command(url)
  return { 'sqlite3', path(url) }
end

function M.interactive(url)
  local cmd = M.command(url)
  table.insert(cmd, '-column')
  table.insert(cmd, '-header')
  return cmd
end

function M.tables(url)
  local cmd = M.command(url)
  table.insert(cmd, '-noheader')
  table.insert(cmd, '.tables')
  local output = vim.fn.systemlist(cmd)
  local tables = {}
  for _, line in ipairs(output) do
    for tbl in line:gmatch('%S+') do
      table.insert(tables, tbl)
    end
  end
  return tables
end

function M.massage(input)
  return input .. '\n;'
end

return M
