# Order totals: a tool on a custom entity

`ZI_AIB_DemoCustomerTotal` returns the number of orders and the net amount of a customer for each currency. Its class `ZCL_AIB_DEMO_QUERY` calculates them. Nothing in it is made for the AI Bridge, it would also work in a Fiori app.

You need the [order demo](../README.md#order-demo) for the data and the toolset `DEMO`, and the [maintenance app](https://github.com/abap-ai-bridge/ai-bridge-fiori/blob/main/docs/maintenance-app.md).

1. Open the list of tools, choose *Create from Service* and enter toolset `DEMO` and service definition `ZUI_AIB_DEMOQUERY`. The app warns that the query class must be confirmed.
2. Open the new tool `demo_customer_total` and choose *Edit*. Tick *Leading Zeros* for `SOLDTOPARTY`, write a better description, for example `Number of orders and net amount of a sold-to party for each currency.`, and save.
3. Look at `ZCL_AIB_DEMO_QUERY`: it reads through the view `ZC_AIB_DemoOrder`, whose access control checks the sales organization, and it changes nothing.
4. Choose *Confirm Query Class*, enter `ZCL_AIB_DEMO_QUERY` and tick both boxes.
5. Choose *Release*. The access point `DEMO` offers the tool at once.

| Question | Sales organizations 1000 and 2000 | Only 2000 |
| --- | --- | --- |
| What is the order value of customer 17? | 2 orders with 1,349.50 EUR, 1 order with 120,000 JPY | 1 order with 120,000 JPY |

The different answers show why the confirmation matters: a custom entity has no access control, here the class takes it from the view.
