@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Purchase Order'
define root view entity ZR_AIB_DemoPurchOrderTP
  as select from zaib_demo_po
{
  key purchase_order  as PurchaseOrder,
      supplier        as Supplier,
      plant           as Plant,
      material        as Material,
      quantity        as Quantity,
      delivery_date   as DeliveryDate,
      -- N new, R released
      status          as Status,
      @Semantics.user.lastChangedBy: true
      last_changed_by as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt
}
