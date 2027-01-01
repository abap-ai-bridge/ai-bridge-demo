@EndUserText.label: 'AI Bridge Demo: Order Totals of a Customer'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_AIB_DEMO_QUERY'
define custom entity ZI_AIB_DemoCustomerTotal
{
      @EndUserText.label: 'Sold-to Party'
  key SoldToParty    : abap.char( 10 );
      @EndUserText.label: 'Currency'
  key Currency       : abap.cuky;
      @EndUserText.label: 'Number of Orders'
      NumberOfOrders : abap.int4;
      @EndUserText.label: 'Net Amount'
      NetAmount      : abap.dec( 23, 3 );
}
