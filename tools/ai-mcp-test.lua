-- AI plugin MCP bridge: verify schema translation and tool-call execution
-- against a small fake host.

local HERE = (arg and arg[0] or ""):match("^(.*)[/\\][^/\\]*$") or "."
package.path = HERE .. "/../plugins/ai/?.lua;" .. package.path

local mcp = require("mcp")

local function assert_true(value, message)
  if not value then
    error(message)
  end
end

local called = nil
local settings = { mcp_url = "http://127.0.0.1:3000/mcp" }
local fake = {
  settings = {
    get = function(key)
      return settings[key]
    end,
  },
  json = {
    decode = function()
      return { path = "note.md" }
    end,
    encode = function(value)
      return "{\"ok\":\"" .. tostring(value.ok) .. "\"}"
    end,
  },
  mcp = {
    tools = function()
      return {
        ok = true,
        tools = {
          {
            name = "files.read",
            description = "Read one file",
            inputSchema = { type = "object" },
          },
        },
      }
    end,
    call = function(url, name, args)
      called = { url = url, name = name, args = args }
      return { ok = true, result = { text = "hello" } }
    end,
  },
}

local plan = mcp.plan(fake)
assert_true(plan and #plan.definitions == 1, "MCP tool was not translated")
assert_true(plan.names["files_read"] == "files.read", "tool name mapping is wrong")
local result = mcp.execute(fake, plan, {
  id = "call-1",
  ["function"] = {
    name = "files_read",
    arguments = "{\"path\":\"note.md\"}",
  },
})
assert_true(result.role == "tool", "tool result role is wrong")
assert_true(result.tool_call_id == "call-1", "tool call id was lost")
assert_true(called and called.name == "files.read", "original MCP tool name was not restored")
assert_true(called.args.path == "note.md", "tool arguments were not decoded")

settings.mcp_url = ""
assert_true(mcp.plan(fake) == nil, "empty URL should disable MCP")

print("AI MCP bridge: ok")
