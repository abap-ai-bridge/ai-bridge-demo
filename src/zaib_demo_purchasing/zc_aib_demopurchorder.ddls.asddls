@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Purchase Orders'
define view entity ZC_AIB_DemoPurchOrder
  as select from zaib_demo_po
{
  key purchase_order as PurchaseOrder,
      supplier       as Supplier,
      plant          as Plant,
      material       as Material,
      quantity       as Quantity,
      delivery_date  as DeliveryDate,
      status         as Status
}
