@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Supplier Invoice Items'
define view entity ZC_AIB_DemoInvoice
  as select from zaib_demo_inv
{
  key invoice             as Invoice,
  key item                as Item,
      plant               as Plant,
      supplier            as Supplier,
      invoice_date        as InvoiceDate,
      purchase_order      as PurchaseOrder,
      purchase_order_item as PurchaseOrderItem,
      quantity            as Quantity,
      cast( curr_to_decfloat_amount( net_price ) as abap.dec( 23, 3 ) ) as NetPrice,
      currency            as Currency
}
