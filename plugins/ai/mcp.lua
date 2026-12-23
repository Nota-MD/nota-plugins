-- Optional local MCP tool bridge for the AI assistant.
-- This module translates MCP tool schemas into OpenAI-compatible function
-- definitions and turns tool calls back into MCP requests. It does not keep
-- conversation state or call the model.

local util = require("util")

local M = {}

local MAX_TOOL_NAME = 64

local function model_name(name, used)
  local candidate = string.gsub(name, "[^%w_-]", "_")
  candidate = string.sub(candidate, 1, MAX_TOOL_NAME)
  if candidate == "" then
    candidate = "mcp_tool"
  end
  local base = candidate
  local index = 2
  while used[candidate] do
    local suffix = "_" .. index
    candidate = string.sub(base, 1, MAX_TOOL_NAME - #suffix) .. suffix
    index = index + 1
  end
  used[candidate] = true
  return candidate
end

function M.plan(nota)
  local url = util.read_setting(nota, util.KEY_MCP, "")
  if url == "" or not nota.mcp then
    return nil
  end
  local response
  local ok, err = pcall(function()
    response = nota.mcp.tools(url)
  end)
  if not ok or type(response) ~= "table" or response.ok ~= true then
    return {
      url = url,
      error = not ok
          and util.clean_error(err)
        or (response and response.error)
        or "MCP tool discovery failed",
    }
  end
  local definitions = {}
  local names = {}
  local used = {}
  for _, tool in ipairs(response.tools or {}) do
    if type(tool) == "table"
      and type(tool.name) == "string"
      and tool.name ~= ""
    then
      local function_name = model_name(tool.name, used)
      names[function_name] = tool.name
      definitions[#definitions + 1] = {
        type = "function",
        ["function"] = {
          name = function_name,
          description = type(tool.description) == "string" and tool.description or "",
          parameters = type(tool.inputSchema) == "table"
              and tool.inputSchema
            or { type = "object", properties = {} },
        },
      }
    end
  end
  if #definitions == 0 then
    return nil
  end
  return {
    url = url,
    definitions = definitions,
    names = names,
  }
end

function M.execute(nota, plan, call)
  local function_name = ""
  local call_id = ""
  local arguments = "{}"
  if type(call) == "table" then
    call_id = type(call.id) == "string" and call.id or ""
    if type(call["function"]) == "table" then
      function_name =
        type(call["function"].name) == "string" and call["function"].name or ""
      arguments =
        type(call["function"].arguments) == "string"
          and call["function"].arguments
        or "{}"
    end
  end
  local target = plan.names[function_name]
  local content
  if not target then
    content = nota.json.encode({
      ok = false,
      error = "Unknown MCP tool mapping: " .. function_name,
    })
  else
    local args, parse_error = nota.json.decode(arguments)
    if type(args) ~= "table" then
      content = nota.json.encode({
        ok = false,
        error = parse_error or "Tool arguments are not a JSON object",
      })
    else
      local ok, response = pcall(function()
        return nota.mcp.call(plan.url, target, args)
      end)
      content = nota.json.encode(
        ok and response
          or { ok = false, error = util.clean_error(response) }
      )
    end
  end
  return {
    role = "tool",
    tool_call_id = call_id,
    content = content,
  }
end

return M
