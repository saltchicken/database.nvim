local M = {}

function M.decode(str)
  return (str:gsub('%%(%%x%%x)', function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

function M.parse(url_input)
  local url_str
  if type(url_input) == 'string' then
    url_str = url_input
  elseif type(url_input) == 'table' then
    if url_input.db_url then
      url_str = url_input.db_url
    elseif url_input.url then
      url_str = url_input.url
    elseif url_input.scheme and url_input.params then
      return vim.deepcopy(url_input)
    else
      error('DB: invalid URL')
    end
  else
    error('DB: invalid URL')
  end

  local fragment = url_str:match('#(.+)$')
  url_str = url_str:gsub('#.*', '')

  local params = {}
  local query_str = url_str:match('?(.+)$')
  if query_str then
    for item in query_str:gmatch('[^&;]+') do
      local k, v = item:match('^([^=]+)=(.*)$')
      if k and v then
        v = M.decode(v:gsub('+', ' '))
        if params[k] and params[k] ~= true then
          if type(params[k]) == 'table' then
            table.insert(params[k], v)
          else
            params[k] = {params[k], v}
          end
        else
          params[k] = v
        end
      elseif item:match('^[^=]+$') and not params[item] then
        params[item] = true
      end
    end
  end
  url_str = url_str:gsub('?.*', '')

  local scheme_pattern = '^([%w%.%+%-%_]+)'
  local authority_pattern = '//(([^@/:]*):?([^@/]*)@)?(%[[:xdigit:]:]+%]|[^:/;,]*)(:(%d+))?($|/.*)'

  local m = vim.fn.matchlist(url_str, scheme_pattern .. authority_pattern)

  if #m > 0 then
    local path = m[7] == '' and '/' or m[7]
    local host = m[4]:match('^\[(.*)\]$') or M.decode(m[4])
    return vim.tbl_filter(function(_, v) return v ~= '' and v ~= nil end, {
      scheme = m[2],
      user = M.decode(m[3]),
      password = M.decode(m[4]),
      host = host,
      port = m[6],
      path = M.decode(path),
      params = params,
      fragment = fragment,
    })
  end

  m = vim.fn.matchlist(url_str, scheme_pattern .. ':([^#]*)')
  if #m > 0 then
    return vim.tbl_filter(function(_, v) return v ~= '' and v ~= nil end, {
      scheme = m[2],
      opaque = m[3],
      params = params,
      fragment = fragment,
    })
  end

  error('DB: invalid URL ' .. url_str)
end

function M.format(url_tbl)
  if type(url_tbl) == 'string' then
    return url_tbl
  end

  local url = ''
  if url_tbl.opaque or not url_tbl.path then
    url = url_tbl.scheme .. ':' .. (url_tbl.opaque or '')
  else
    url = url_tbl.scheme .. '://'
  end

  if url_tbl.user then
    url = url .. M.encode(url_tbl.user)
  end
  if url_tbl.password then
    url = url .. ':' .. M.encode(url_tbl.password)
  end
  if url_tbl.user or url_tbl.password then
    url = url .. '@'
  end

  if url_tbl.host and url_tbl.host:match('^[[:xdigit:]:]*:[[:xdigit:]:]*$') then
    url = url .. '[' .. url_tbl.host .. ']'
  else
    url = url .. M.encode(url_tbl.host or '')
  end

  if url_tbl.port then
    url = url .. ':' .. url_tbl.port
  end

  if url_tbl.path then
    url = url .. M.path_encode(url_tbl.path)
  end

  if url_tbl.params and next(url_tbl.params) then
    url = url .. '?'
    local params_list = {}
    for k, v in pairs(url_tbl.params) do
      table.insert(params_list, M.encode_param(k, v))
    end
    table.sort(params_list)
    url = url .. table.concat(params_list, '&')
  elseif url_tbl.query then
    url = url .. '?' .. url_tbl.query
  end

  if url_tbl.fragment then
    url = url .. '#' .. url_tbl.fragment
  end

  return url
end

function M.path_encode(str, extra)
  return (str:gsub('[?@=&<>%%#%s' .. (extra or '') .. ']', function(c)
    return string.format('%%%%02X', string.byte(c))
  end))
end

function M.encode(str)
  return M.path_encode(str, '/:+')
end

function M.encode_param(key, value)
  if value == true or (type(value) == 'table' and #value == 0) then
    return key
  else
    local values = type(value) == 'table' and value or {value}
    local result = {}
    for _, v in ipairs(values) do
      table.insert(result, key .. '=' .. M.encode(tostring(v)):gsub('%%20', '+'))
    end
    return table.concat(result, '&')
  end
end

function M.safe_format(url)
  local url_tbl = M.parse(url)
  if url_tbl.password then
    url_tbl.password = nil
  end
  return M.format(url_tbl)
end

return M
