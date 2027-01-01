@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Free Stock'
define view entity ZC_AIB_DemoStock
  as select from zaib_demo_stock
{
  key plant         as Plant,
  key material      as Material,
      material_text as MaterialText,
      free_quantity as FreeQuantity
}
