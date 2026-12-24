[![License](https://img.shields.io/github/license/christianjianelli/yaai_mcp)](LICENSE)
![ABAP 7.52+](https://img.shields.io/badge/ABAP-7.52%2B-blue)

# ABAP AI tools - MCP tools

Let AI assistants such as GitHub Copilot, Claude Code and Codex work directly with your SAP development system: read and write ABAP code, manage dictionary objects, compare versions, handle transports and more.

This repository is the SAP side of the solution. It exposes the [ABAP AI tools - Function Calling Library](https://github.com/christianjianelli/yaai_fc) as REST endpoints, which the [abap-mcp-server](https://github.com/christianjianelli/abap-mcp-server) makes available to any client that supports the Model Context Protocol (MCP). It is part of the [ABAP AI tools](https://github.com/christianjianelli/yaai) ecosystem.

Once it is set up, you can ask your assistant things like:

- "Read class `ZCL_ORDER_API` and explain what it does."
- "Create a domain and a data element for the order status, with the fixed values Open, Released and Closed."
- "What changed in program `ZORDER_REPORT` between the active version and the previous one?"
- "Activate all objects in my transport request."
- "Which runtime errors occurred today, and what caused the last one?"

> [!WARNING]
> These tools can change code, delete objects, modify table data and release transport requests. Use them in development systems only, and read [Security](#security) before you start.

## Contents

- [How it works](#how-it-works)
- [Available tools](#available-tools)
- [Getting started](#getting-started)
- [Security](#security)
- [Help and feedback](#help-and-feedback)
- [License](#license)

## How it works

```mermaid
flowchart LR
    A[MCP client] -->|stdio| B[abap-mcp-server]
    B -->|HTTP| C

    subgraph SAP[SAP system]
        C[yaai<br/>ICF service and routing] --> D[yaai_mcp<br/>REST endpoints]
        D --> E[yaai_fc<br/>tool logic]
        E --> F[ABAP objects<br/>and data]
    end
```

| Component | Role |
|---|---|
| [abap-mcp-server](https://github.com/christianjianelli/abap-mcp-server) | Python MCP server that runs on your computer and is started by the MCP client |
| [yaai](https://github.com/christianjianelli/yaai) | Base package, with the ICF service `/sap/yaai` and the REST handler |
| **yaai_mcp** (this repository) | One REST class per tool area |
| [yaai_fc](https://github.com/christianjianelli/yaai_fc) | Classes that carry out the work in the SAP system |

The REST handler finds the endpoint classes by name, so they need no registration. For example, `/sap/yaai/domain_mcp` is handled by the class `YCL_AAI_REST_DOMAIN_MCP`.

## Available tools

**✓** available to MCP clients  
**○** available, but not exposed by the abap-mcp-server

### ABAP code

| Object | Read | Search | Create | Update | Check | Activate |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Class | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Interface | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Program | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Include | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Function group | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Function module | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

### ABAP Dictionary and CDS

| Object | Read | Search | Create | Update | Delete | Translate | Check | Activate |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Domain, including fixed values | ✓ | ✓ | ✓ | ✓ | ○ | ✓ | | ✓ |
| Data element | ✓ | ✓ | ✓ | ✓ | ○ | ✓ | | ✓ |
| Structure | ✓ | ✓ | ✓ | ✓ | ○ | | | ✓ |
| Database table, including technical settings | ✓ | ✓ | ✓ | ✓ | ○ | | | ✓ |
| Table type | ✓ | ✓ | ✓ | ✓ | ○ | | | ✓ |
| CDS view | ✓ | ✓ | ✓ | ✓ | ○ | | ○ | ✓ |

### Messages and transactions

| Object | Read | Search | Create | Update | Delete | Translate |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Message class | ✓ | ✓ | ✓ | ✓ | | |
| Message | ✓ | | ✓ | ✓ | ○ | ✓ |
| Transaction (report or dialog) | ✓ | ✓ | ✓ | | ○ | ✓ |
| Transaction (parameter or variant) | ✓ | ✓ | | | ○ | ✓ |

Only transactions in the customer namespaces `Z*` and `Y*` can be created or translated. The program must exist and, for report transactions, be executable. The existence of the screen of a dialog transaction is not checked. For parameter and variant transactions, only the description and the type are shown, not the called transaction and its parameters. Object-oriented transactions are not supported.

### Runtime errors

| Object | Read | Search |
|---|:-:|:-:|
| Runtime error (short dump) | ✓ | ✓ |

Shows the runtime errors of the logon client, as in transaction `ST22`: error, exception, position, error analysis, correction hints, source code extract and ABAP call stack. If an SAP program was terminated, the source code of the last customer program in the call stack is shown as well. The contents of the variables are not shown as a separate section, but the error texts can contain values.

### Activation, versions, transports and SQL

| Area | What you can do |
|---|---|
| Mass activation | Activate a list of objects or all objects in a transport request, and list the supported object types |
| Version history | List the versions of an object and read any of them. The abap-mcp-server can also compare two versions. Supports programs, includes, classes, interfaces, function modules, tables, structures, data elements, domains and table types |
| Transport requests | Create, read, search, change the description, release, and find the current request of an object |
| SQL | SELECT, INSERT, UPDATE and DELETE on [whitelisted tables](#sql-whitelists) |

## Getting started

### 1. Check the requirements

- An SAP development system with ABAP 7.52 or higher
- [abapGit](https://docs.abapgit.org/)
- Developer authorizations in that system

### 2. Install the ABAP packages

Install the packages with abapGit in this order:

1. [yaai](https://github.com/christianjianelli/yaai) - ABAP AI tools
2. [yaai_fc](https://github.com/christianjianelli/yaai_fc) - Function Calling Library
3. yaai_mcp - this repository, see the [installation guide](docs/installation.md)

### 3. Check the REST service

In transaction `SICF`, make sure the service `/sap/yaai` is active. Your SAP user also needs the [authorization for the tools](#authorizations). Then open this URL in a browser, with your own host and port, and log on with your SAP user:

```text
https://<host>:<port>/sap/yaai/domain_mcp?name=MANDT
```

If everything is in place, you see the definition of the domain `MANDT`.

| Response | Likely cause |
|---|---|
| 401 | Wrong user or password |
| 403 with "No authorization for the ABAP MCP tools" | The user has no authorization for the object `YAAI_MCP`, see [Authorizations](#authorizations) |
| Other 403 | The ICF service is not active |
| 404 | The URL is wrong, or yaai_mcp is not installed or not active |

### 4. Connect your MCP client

Install the [abap-mcp-server](https://github.com/christianjianelli/abap-mcp-server#installation) on your computer, then [configure your MCP client](https://github.com/christianjianelli/abap-mcp-server#configure-your-mcp-client). Its README has instructions for GitHub Copilot for Eclipse, Claude Code and Codex.

To test the connection, ask your assistant: "Read the domain `MANDT`."

## Security

- **Use development systems only.** Never transport these packages to a production system.
- **Use a user with limited authorizations.** All requests run with the SAP user configured in the abap-mcp-server. Grant only the activities it needs, see [Authorizations](#authorizations).
- **Restrict access to the service.** Anyone who can log on to `/sap/yaai` and has the required authorization can call the endpoints directly, without an MCP client. This includes the endpoints that delete objects.
- **Keep approval prompts on.** Let your MCP client ask before it runs tools that change the system, especially SQL changes and transport releases.

### Authorizations

All endpoints of this repository require an authorization for the authorization object `YAAI_MCP`, which is part of the [yaai](https://github.com/christianjianelli/yaai) package. The check is done centrally in the REST handler, class `YCL_AAI_REST_HANDLER`.

The object has only the field `ACTVT` (activity). It applies to all endpoints and cannot be restricted to single ones:

| Activity | Description | Operations |
|---|---|---|
| `01` | Create | Create objects, messages and transport requests, SQL INSERT |
| `02` | Change | Update, translate, delete and activate objects, change and release transport requests, SQL UPDATE and DELETE |
| `03` | Display | Read and search, syntax check, version history, runtime errors, SQL queries |

Add the object to a role in transaction `PFCG`, generate the profile and assign the role to the user. Without the required activity, the endpoints return the error 403.

This check does not replace the standard SAP authorizations (e.g. `S_DEVELOP` and `S_TRANSPRT`), which the user still needs. Exception: the authorization for transaction `ST22` is not checked, so users with activity `03` can also read the runtime errors of other users.

### SQL whitelists

The SQL tools don't accept raw SQL, and they can only access tables that you have whitelisted. Without a whitelist, access is denied.

There is one whitelist per operation. Maintain them as selection options in transaction `STVARV`:

| Operation | Selection option |
|---|---|
| SELECT | `YAAI_MCP_SQL_READ_WHITELIST` |
| INSERT | `YAAI_MCP_SQL_INSERT_WHITELIST` |
| UPDATE | `YAAI_MCP_SQL_UPDATE_WHITELIST` |
| DELETE | `YAAI_MCP_SQL_DELETE_WHITELIST` |

For example, an entry with sign `I`, option `EQ` and low value `SFLIGHT` allows the table `SFLIGHT`. For patterns, exclusions and row limits, see [SQL Tools Security](https://github.com/christianjianelli/abap-mcp-server#sql-tools-security).

## Help and feedback

Found a bug, have a question or want to suggest an improvement? Please open a [GitHub issue](https://github.com/christianjianelli/yaai_mcp/issues). Describe what you were trying to do and what happened instead.

## License

Released under the [MIT License](LICENSE). The software is provided "as is", without warranty of any kind.
