local M = {}
local queries = require("nvim-treesitter.query")
local prepare = queries.iter_prepared_matches

-- Neovim 0.13 removed all=false, which returned the last node for each capture.
local function single_nodes(match)
  local result = {}
  for id, nodes in pairs(match) do
    result[id] = nodes[#nodes]
  end
  return result
end

local function legacy_registration(register)
  return function(name, handler, opts)
    if type(opts) ~= "table" or opts.all ~= false then
      return register(name, handler, opts)
    end
    return register(name, function(match, ...)
      return handler(single_nodes(match), ...)
    end, opts)
  end
end

function M.setup()
  -- Lazy loads the plugin's predicates before config runs. Re-register only
  -- those handlers, restoring the native API even if the module fails to load.
  local query = vim.treesitter.query
  local predicate, directive = query.add_predicate, query.add_directive
  query.add_predicate = legacy_registration(predicate)
  query.add_directive = legacy_registration(directive)
  package.loaded["nvim-treesitter.query_predicates"] = nil
  local ok, err = pcall(require, "nvim-treesitter.query_predicates")
  query.add_predicate, query.add_directive = predicate, directive
  if not ok then
    error(err)
  end

  -- The plugin's locals queries also request all=false from iter_matches.
  queries.iter_prepared_matches = function(original, ...)
    local proxy = { captures = original.captures, info = original.info }
    function proxy:iter_matches(...)
      local next_match = original:iter_matches(...)
      return function()
        local pattern, match, metadata = next_match()
        if pattern then
          return pattern, single_nodes(match), metadata
        end
      end
    end
    return prepare(proxy, ...)
  end
end

return M
