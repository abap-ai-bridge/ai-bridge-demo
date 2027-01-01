@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge Demo: Expense Postings'
define view entity ZC_AIB_DemoExpense
  as select from zaib_demo_exp
{
  key posting        as Posting,
      cost_center    as CostCenter,
      posting_period as Period,
      expense_type   as ExpenseType,
      cast( curr_to_decfloat_amount( amount ) as abap.dec( 23, 3 ) ) as Amount,
      currency       as Currency,
      posting_text   as PostingText
}
