# ABAP AI Bridge: Demos

Demos with invented data for [ABAP AI Bridge](https://github.com/abap-ai-bridge/ai-bridge): for presentations, for training, and to try out an installation. **Do not install this in a production system.** The product works without it.

| Package | Content |
| --- | --- |
| `ZAIB_DEMO_ORDERS` | order demo: tool `demo_order_search` on its own table with access control |
| `ZAIB_DEMO_SCENARIOS` | three [scenarios](docs/scenarios.md) with example questions and expected answers |
| `ZAIB_DEMO_PURCHASING` | [purchase orders](docs/purchase-orders.md): tools that create, change and release, on a RAP business object |
| `ZAIB_DEMO_QUERY` | [order totals](docs/custom-entity.md): a tool on a custom entity |
| `ZAIB_DEMO_AGENT` | processes in which ABAP asks a language model about these demos |

| Needs | For |
| --- | --- |
| [ai-bridge-base](https://github.com/abap-ai-bridge/ai-bridge-base) | everything |
| [ai-bridge-fiori](https://github.com/abap-ai-bridge/ai-bridge-fiori) | `ZAIB_DEMO_PURCHASING`, it contains the superclass for tools on RAP objects, and the tool on the custom entity |
| [ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp) | calls from an AI client such as Claude Code |
| [ai-bridge-agent](https://github.com/abap-ai-bridge/ai-bridge-agent) | only the processes. Without it everything can still be installed, `ZAIB_DEMO_AGENT` is just of no use. To run them, [ai-bridge-onprem](https://github.com/abap-ai-bridge/ai-bridge-onprem) is needed too |

## Installation

Start with [ai-bridge-demo-install](https://github.com/abap-ai-bridge/ai-bridge-demo-install). It installs only the demos. The bridge must be there already, see [ai-bridge-s4-install](https://github.com/abap-ai-bridge/ai-bridge-s4-install).

If the demos came with an older version of ai-bridge-base or ai-bridge-agent, see [Move from the product](#move-from-the-product) first.

## Order demo

Start `ZCL_AIB_DEMO_SETUP` with F9 in ADT. It writes four demo orders and the access point `DEMO` with the tool `demo_order_search`. A user needs `ZAIB_TOOL` (activity 03, toolset `DEMO`, tool `DEMO_ORDER_SEARCH`) and `ZAIB_DEMO` (activity 03, sales organization).

| Question | Sales organizations 1000 and 2000 | Only 2000 |
| --- | --- | --- |
| Which orders does customer 17 have? | 101 (1,250.50 EUR, completed), 102 (99.00 EUR, open) and 201 (120,000 JPY, partially processed) | only 201 |

The [tutorials of ai-bridge-mcp](https://github.com/abap-ai-bridge/ai-bridge-mcp/blob/main/docs/first-tool.md) build on these orders.

## Scenarios

Start `ZCL_AIB_SCENARIO_SETUP` with F9. Roles, questions and answers are in [docs/scenarios.md](docs/scenarios.md).

## Purchase orders

Start `ZCL_AIB_PURCHASE_SETUP` with F9. This demo changes data. Roles, questions and the code to copy are in [docs/purchase-orders.md](docs/purchase-orders.md).

## Order totals

A custom entity and its query class, to try out how a tool is made from them: [docs/custom-entity.md](docs/custom-entity.md).

## Ask from ABAP

Needs ai-bridge-agent with a connection and the model alias `STANDARD`, see [its setup](https://github.com/abap-ai-bridge/ai-bridge-agent#setup). Every run costs money at the model provider.

1. Start the setup classes of the demos above, then `ZCL_AIB_AGENT_SCENARIOS` with F9. It writes the processes `DEMO_AGENT`, `DEMO_SUPPLY_AGENT`, `DEMO_EXPENSE_AGENT` and `DEMO_INVOICE_AGENT`.
2. Start report `ZAIB_AGENT_RUN` with one of them and a question. The user needs `ZAIB_PROC` with activity 16 for the process, and the authorizations of the demo.

## Sales order example

`examples/sales-order` contains a tool on `I_SalesOrder`. It is a template for S/4HANA: an ABAP trial has no `I_SalesOrder`, so it cannot be activated there, and it has not run in an S/4HANA system yet. It is not installed. Create view, DCL and class in ADT, then start `ZCL_AIB_SD_SETUP` with F9.

## Move from the product

Until January 2027 the demos were part of ai-bridge-base and ai-bridge-agent. In a system that has them from there, move them **before** the next pull of these two repositories. Otherwise abapGit offers to delete them, with their tables and the data in them.

1. Create the package `ZAIB_DEMO` with the subpackages `ZAIB_DEMO_ORDERS`, `ZAIB_DEMO_SCENARIOS` and `ZAIB_DEMO_AGENT`.
2. Change the package of all objects, their names stay the same:

   | From | To |
   | --- | --- |
   | `ZAIB_BASE_DEMO` | `ZAIB_DEMO_ORDERS` |
   | `ZAIB_BASE_SCENARIO` | `ZAIB_DEMO_SCENARIOS` |
   | `ZCL_AIB_AGENT_SCENARIOS` in `ZAIB_AGENT_ONPREM` | `ZAIB_DEMO_AGENT` |

3. Connect `ZAIB_DEMO` with this repository in abapGit and pull.
4. Pull ai-bridge-base and ai-bridge-agent, and delete the two empty packages.

If nobody needs the demos any more, skip all this and let abapGit delete them. First withdraw their access points in the maintenance app.

## Development

Needs Node.js 24, no SAP system:

```
npm ci
npm run lint   # ABAP Cloud, against ai-bridge-base and the tools for RAP of ai-bridge-fiori
npm run unit   # ABAP Unit tests of the tools with their own code, transpiled to JavaScript
```

GitHub Actions runs both on every push. `ZCL_AIB_DEMO_ACCESS_TEST`, `ZCL_AIB_SCENARIO_TEST` and `ZCL_AIB_PURCHASE_TEST` need the system. The first two simulate role authorizations, the last one saves through RAP into test doubles.

## License

Apache License 2.0
