@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Expense Totals'
define view entity ZC_AIB_DemoExpenseTotal
  as select from ZC_AIB_DemoExpense
{
  key CostCenter,
  key Period,
  key ExpenseType,
  key Currency,
      count( * )    as PostingCount,
      sum( Amount ) as TotalAmount
}
group by
  CostCenter,
  Period,
  ExpenseType,
  Currency
