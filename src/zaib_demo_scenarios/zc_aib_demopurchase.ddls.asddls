@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Purchase Order Items'
define view entity ZC_AIB_DemoPurchase
  as select from zaib_demo_purch
{
  key purchase_order                     as PurchaseOrder,
  key item                               as Item,
      plant                              as Plant,
      material                           as Material,
      supplier                           as Supplier,
      order_quantity                     as OrderQuantity,
      received_quantity                  as ReceivedQuantity,
      order_quantity - received_quantity as OpenQuantity,
      confirmed_date                     as ConfirmedDate,
      -- see ZC_AIB_DemoOrder: the raw value would be wrong for currencies without decimals
      cast( curr_to_decfloat_amount( net_price ) as abap.dec( 23, 3 ) ) as NetPrice,
      currency                           as Currency
}
