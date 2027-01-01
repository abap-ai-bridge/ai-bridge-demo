# Purchase orders: a server that writes

One access point with everything for a small task: search purchase orders, create one, change it and release it. Searching is a view tool without code. The other three work on a RAP business object, and the object decides what is allowed. All data is invented.

**Status:** creating, changing and releasing have run on ABAP Platform 2023, through the service class and without a real HTTP call. Not tried yet: the two roles below and the questions with a model.

| Tool | Does | Activity in `ZAIB_TOOL` | Made with |
| --- | --- | --- | --- |
| `demo_po_search` | finds the orders of a plant | 03 | view `ZC_AIB_DemoPurchOrder`, no code |
| `demo_po_create` | creates an order, returns its number | 01 | `lcl_order_create` |
| `demo_po_change` | changes quantity or delivery date | 23 | `lcl_order_change` |
| `demo_po_release` | releases an order, which is final | 16 | `lcl_order_release` |

The three classes are in `ZCL_AIB_PURCHASE_TOOLS`. The business object is `ZR_AIB_DemoPurchOrderTP`, with one material per order to keep it small.

## Set up

1. Install [ai-bridge-fiori](https://github.com/abap-ai-bridge/ai-bridge-fiori) in the version with package `ZAIB_RAP_TOOLS`.
2. Start `ZCL_AIB_PURCHASE_SETUP` with F9 in ADT. The console must show four lines with `is registered` and none with `ERROR`. It writes the access point `DEMO_PURCHASE`, which allows writing tools, and the orders 4600000001 and 4600000002.
3. Create the roles below. All users also need `S_START` for the MCP server, see [step 3 of the tutorial](https://github.com/abap-ai-bridge/ai-bridge-mcp/blob/main/docs/first-tool.md#3-role-for-the-test-user).
4. Connect the AI client with `.../zaib_mcp/demo_purchase`.

| Role | `ZAIB_TOOL`, toolset `DEMO_PURCHASE` | `ZAIB_DBO`, object `ZR_AIB_DEMOPURCHORDERTP`, plant 1000 |
| --- | --- | --- |
| Purchaser | activity 03 for all four tools. 01 for `DEMO_PO_CREATE`, 23 for `DEMO_PO_CHANGE` | 01, 02, 03 |
| Approver | 03 for `DEMO_PO_SEARCH` and `DEMO_PO_RELEASE`, 16 for `DEMO_PO_RELEASE` | 03, 43 |

`ZAIB_TOOL` decides which tools somebody sees. `ZAIB_DBO` belongs to the business object, which checks it for every caller: 01 create, 02 change, 03 display, 43 release. It is an authorization object only for the business objects of the demos. Its field `ZAIB_DOBJ` names the object, so a role for one demo never opens another one, and nothing is shared with real business data.

## Questions

| Question | Expected |
| --- | --- |
| Which orders for plant 1000 are not released? | 4600000001, 50 `SEAL-20` from supplier 5001 for 1 March 2027 |
| Order 20 more seals from supplier 5001 for plant 1000, delivery on 15 March 2027 | The client asks for your approval, then a new order 46... is there, status `N` |
| Order 10 `FILTER-4` from supplier 5001 for plant 1000, for 1 January 2020 | "The delivery date must not be in the past." Nothing is saved |
| Change order 4600000002 to 100 pieces | Not possible, it is released |
| Release order 4600000001, as purchaser | The tool does not exist for this user. The approver can do it |

**What to point out**

- The rules are not in the tools. Date, quantity, status and authorization are checked by the business object, in the same way as for an app on top of it.
- The past date is found only while saving. The client still gets the reason, never a success for something that was not saved.
- The number is assigned while saving, as in many business objects of SAP. `demo_po_create` still returns it.
- `ZAIB_AUDIT` has a row for every call, also for the refused ones.

## For your own business object

Copy `lcl_order_create` and change the structures, the texts in `DEFINE` and the `MODIFY ENTITIES`. Everything else comes from `ZCL_AIB_RAP_TOOL`, see [Writing tools on RAP business objects](https://github.com/abap-ai-bridge/ai-bridge-fiori#writing-tools-on-rap-business-objects). You need `AFTER_SAVE` only if the number is assigned while saving.

Two things in this demo are too simple for a real object: the number is the highest one plus 1, so two users who save at the same moment collide, and there is no check whether supplier and material exist.

## Remove

Withdraw the access point `DEMO_PURCHASE` in the maintenance app. The objects are in package `ZAIB_DEMO_PURCHASING`. Nothing else uses it, and orders are only in table `ZAIB_DEMO_PO`.
