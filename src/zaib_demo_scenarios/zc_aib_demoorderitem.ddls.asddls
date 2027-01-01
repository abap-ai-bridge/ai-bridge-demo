@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Order Items to Deliver'
define view entity ZC_AIB_DemoOrderItem
  as select from zaib_demo_item
{
  key sales_order    as SalesOrder,
  key item           as Item,
      plant          as Plant,
      material       as Material,
      quantity       as Quantity,
      requested_date as RequestedDate
}
