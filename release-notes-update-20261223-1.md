# update-20261223-1

This rolling update targets Nota extension API v2.8.

## Official signatures

The updated package is signed by the official extension key:

```text
b2a70b4312f0ea92
```

Nota does not bundle trusted signers. Verify that fingerprint against the
official publishing channel, then explicitly trust it before packages signed
with this key become `Verified`.

## Updated packages

- AI assistant `0.1.11`

## Inherited packages

All other plugin entries are unchanged and keep their previous
`update-20261213-2` download URLs, sizes and checksums.

## Changes

- AI assistant adds optional local Streamable HTTP MCP server support through
  a `Local MCP server URL` setting (`mcp_url`). Tool schemas are exposed to
  OpenAI-compatible endpoints, returned tool calls are bridged to the local MCP
  server, and the new `mcp.client` capability gates access.
- The AI plugin now targets host extension API v2.8 and allows plain HTTP only
  for configured localhost MCP endpoints.
