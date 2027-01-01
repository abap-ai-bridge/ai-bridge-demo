"! The rules of the invoice check with rows handed over. The database part is in ZCL_AIB_SCENARIO_TEST.
CLASS ltcl_rules DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    DATA purchase TYPE lcl_invoice_rules=>ty_purchase.
    DATA item TYPE lcl_invoice_rules=>ty_invoice_item.
    DATA earlier TYPE lcl_invoice_rules=>tt_invoice_item.
    METHODS setup.
    METHODS findings RETURNING VALUE(result) TYPE lcl_invoice_rules=>tt_finding.
    "! Exactly one finding is expected
    METHODS assert_finding
      IMPORTING rule        TYPE string
                expected    TYPE string
                actual      TYPE string
                explanation TYPE string.
    METHODS correct_invoice FOR TESTING.
    METHODS price_within_tolerance FOR TESTING.
    METHODS price_too_high FOR TESTING.
    METHODS lower_price_is_fine FOR TESTING.
    METHODS other_currency FOR TESTING.
    METHODS more_than_received FOR TESTING.
    METHODS invoiced_twice FOR TESTING.
    METHODS second_part_of_delivery FOR TESTING.
    METHODS later_invoice_does_not_count FOR TESTING.
    METHODS same_order_item_twice FOR TESTING.
    METHODS price_and_quantity FOR TESTING.
    METHODS unknown_purchase_order FOR TESTING.
ENDCLASS.
CLASS ltcl_rules IMPLEMENTATION.
  METHOD setup.
    purchase = VALUE #( purchaseorder = '4500000001' item = '000010' receivedquantity = 100 netprice = '10.00'
                        currency = 'EUR' ).
    item = VALUE #( invoice = '0000000500' item = '000010' purchaseorder = '4500000001' purchaseorderitem = '000010'
                    quantity = 100 netprice = '10.00' currency = 'EUR' ).
  ENDMETHOD.
  METHOD findings.
    DATA(all_items) = earlier.
    APPEND item TO all_items.
    result = NEW lcl_invoice_rules( )->check( items     = VALUE #( ( item ) )
                                              purchases = VALUE #( ( purchase ) )
                                              all_items = all_items ).
  ENDMETHOD.
  METHOD assert_finding.
    DATA(findings) = findings( ).
    cl_abap_unit_assert=>assert_equals( act = lines( findings ) exp = 1 ).
    READ TABLE findings INTO DATA(finding) INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = finding-item exp = '000010' ).
    cl_abap_unit_assert=>assert_equals( act = finding-rule exp = rule ).
    cl_abap_unit_assert=>assert_equals( act = finding-expected exp = expected ).
    cl_abap_unit_assert=>assert_equals( act = finding-actual exp = actual ).
    cl_abap_unit_assert=>assert_equals( act = finding-explanation exp = explanation ).
  ENDMETHOD.
  METHOD correct_invoice.
    cl_abap_unit_assert=>assert_initial( findings( ) ).
  ENDMETHOD.
  METHOD price_within_tolerance.
    item-netprice = '10.20'.
    cl_abap_unit_assert=>assert_initial( findings( ) ).
  ENDMETHOD.
  METHOD price_too_high.
    item-netprice = '10.21'.
    assert_finding( rule = `PRICE` expected = `10.00 EUR` actual = `10.21 EUR`
      explanation = `The invoice charges 10.21 EUR per piece, the purchase order says 10.00 EUR. `
                 && `Up to 2 percent more would be accepted. For 100 pieces the difference is 21.00 EUR.` ).
  ENDMETHOD.
  METHOD lower_price_is_fine.
    item-netprice = '8.00'.
    cl_abap_unit_assert=>assert_initial( findings( ) ).
  ENDMETHOD.
  METHOD other_currency.
    item-currency = 'USD'.
    item-netprice = '99.00'.
    assert_finding( rule = `CURRENCY` expected = `EUR` actual = `USD`
      explanation = `The invoice is in USD, the purchase order in EUR. The prices cannot be compared.` ).
  ENDMETHOD.
  METHOD more_than_received.
    purchase-receivedquantity = 60.
    assert_finding( rule = `QUANTITY` expected = `60` actual = `100`
      explanation = `60 pieces were received, so 60 pieces can be charged. `
                 && `This invoice charges 100, that is 40 too many.` ).
  ENDMETHOD.
  METHOD invoiced_twice.
    earlier = VALUE #( ( item ) ).
    earlier[ 1 ]-invoice = '0000000400'.
    assert_finding( rule = `QUANTITY` expected = `0` actual = `100`
      explanation = `100 pieces were received and 100 pieces were already charged by invoice 400 item 10, `
                 && `so 0 pieces can be charged. This invoice charges 100, that is 100 too many. `
                 && `The same delivery was probably invoiced twice.` ).
  ENDMETHOD.
  METHOD second_part_of_delivery.
    earlier = VALUE #( ( item ) ).
    earlier[ 1 ]-invoice = '0000000400'.
    earlier[ 1 ]-quantity = 40.
    item-quantity = 60.
    cl_abap_unit_assert=>assert_initial( findings( ) ).
  ENDMETHOD.
  METHOD later_invoice_does_not_count.
    earlier = VALUE #( ( item ) ).
    earlier[ 1 ]-invoice = '0000000600'.
    cl_abap_unit_assert=>assert_initial( findings( ) ).
  ENDMETHOD.
  METHOD same_order_item_twice.
    " Two items of one invoice charge the same purchase order item: only the second one is too much
    DATA(second) = item.
    second-item = '000020'.
    DATA(items) = VALUE lcl_invoice_rules=>tt_invoice_item( ( item ) ( second ) ).
    DATA(result) = NEW lcl_invoice_rules( )->check( items = items purchases = VALUE #( ( purchase ) ) all_items = items ).
    cl_abap_unit_assert=>assert_equals( act = lines( result ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = result[ 1 ]-item exp = '000020' ).
  ENDMETHOD.
  METHOD price_and_quantity.
    item-netprice = '11.00'.
    item-quantity = 101.
    cl_abap_unit_assert=>assert_equals( act = lines( findings( ) ) exp = 2 ).
  ENDMETHOD.
  METHOD unknown_purchase_order.
    item-purchaseorder = '4500009999'.
    assert_finding( rule = `PURCHASE_ORDER` expected = `an existing purchase order item` actual = `4500009999 item 10`
      explanation = `Purchase order 4500009999 item 10 was not found, so price and quantity cannot be compared.` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_tool DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    METHODS definition_is_valid_json FOR TESTING RAISING cx_static_check.
    METHODS unknown_source FOR TESTING.
ENDCLASS.
CLASS ltcl_tool IMPLEMENTATION.
  METHOD definition_is_valid_json.
    DATA(cut) = NEW zcl_aib_scenario_tools( ).
    cut->zif_aib_tool_config~configure( tool = 'demo_invoice_check' source = zcl_aib_scenario_tools=>source_of-invoice_check ).
    DATA(definition) = cut->zif_aib_tool~get_definition( ).
    cl_abap_unit_assert=>assert_equals( act = definition-activity exp = zif_aib_tool=>activity_read ).
    cl_abap_unit_assert=>assert_equals( act = definition-input_schema exp =
      `{"type":"object","additionalProperties":false,"required":["invoice"],"properties":{` &&
      `"invoice":{"type":"string","maxLength":10,"minLength":1,"description":"Number of the supplier invoice"}}}` ).
    zcl_aib_json=>parse_string( definition-output_schema ).
    NEW zcl_aib_schema( )->check( schema_json = definition-input_schema args_json = `{"invoice":"90001"}` ).
  ENDMETHOD.
  METHOD unknown_source.
    DATA(cut) = NEW zcl_aib_scenario_tools( ).
    cut->zif_aib_tool_config~configure( tool = 'demo_invoice_check' source = 'NOT_THERE' ).
    TRY.
        cut->zif_aib_tool~get_definition( ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool.
        RETURN.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
