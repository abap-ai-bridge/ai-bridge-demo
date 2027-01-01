"! Runs a tool the way the call chain does, with its configuration from the test doubles
CLASS lcl_call DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    CLASS-METHODS config_doubles RETURNING VALUE(result) TYPE REF TO if_osql_test_environment.
    "! Simulates a user with exactly one authorization
    CLASS-METHODS grant
      IMPORTING environment TYPE REF TO if_cds_test_environment
                object      TYPE string
                field       TYPE string
                value       TYPE string.
    CLASS-METHODS execute
      IMPORTING access_id     TYPE zaib_access-access_id
                tool          TYPE string
                args_json     TYPE string
      RETURNING VALUE(result) TYPE zif_aib_tool=>ty_result
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS lcl_call IMPLEMENTATION.
  METHOD config_doubles.
    result = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_TOOLSET' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_ACC_TOOL' ) ( 'ZAIB_TOOL' )
      ( 'ZAIB_TOOL_FIELD' ) ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' ) ) ).
  ENDMETHOD.
  METHOD grant.
    environment->get_access_control_double( )->enable_access_control(
      cl_cds_test_data=>create_access_control_data( VALUE #(
        ( object = object authorizations = VALUE #( ( VALUE #(
          ( fieldname = field   fieldvalues = VALUE #( ( lower_value = value ) ) )
          ( fieldname = 'ACTVT' fieldvalues = VALUE #( ( lower_value = '03' ) ) ) ) ) ) ) ) ) ).
  ENDMETHOD.
  METHOD execute.
    DATA catalog TYPE REF TO zif_aib_catalog.
    DATA factory TYPE REF TO zif_aib_factory.
    catalog = NEW zcl_aib_catalog( ).
    factory = NEW zcl_aib_factory( ).
    DATA(instance) = factory->create( catalog->read_one( access_id = access_id tool = tool ) ).
    NEW zcl_aib_schema( )->check( schema_json = instance->get_definition( )-input_schema args_json = args_json ).
    result = instance->execute( VALUE #( args_json = args_json ) ).
  ENDMETHOD.
ENDCLASS.

"! Scenarios with plants: delivery and invoice check
CLASS ltcl_plant DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA messages TYPE string_table.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS supply
      IMPORTING tool          TYPE string
                args_json     TYPE string
      RETURNING VALUE(result) TYPE zif_aib_tool=>ty_result
      RAISING   zcx_aib_tool.
    METHODS check_invoice
      IMPORTING invoice       TYPE string
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_aib_tool.
    METHODS setup_without_errors FOR TESTING.
    METHODS order_items FOR TESTING RAISING cx_static_check.
    METHODS stock_of_order FOR TESTING RAISING cx_static_check.
    METHODS purchase_orders_of_order FOR TESTING RAISING cx_static_check.
    METHODS partly_received FOR TESTING RAISING cx_static_check.
    METHODS order_of_other_plant FOR TESTING RAISING cx_static_check.
    METHODS stock_of_own_plant_only FOR TESTING RAISING cx_static_check.
    METHODS purchases_of_own_plant_only FOR TESTING RAISING cx_static_check.
    METHODS invoices_of_own_plant_only FOR TESTING RAISING cx_static_check.
    METHODS correct_invoice FOR TESTING RAISING cx_static_check.
    METHODS more_than_received FOR TESTING RAISING cx_static_check.
    METHODS price_too_high FOR TESTING RAISING cx_static_check.
    METHODS invoiced_twice FOR TESTING RAISING cx_static_check.
    METHODS unknown_purchase_order FOR TESTING RAISING cx_static_check.
    "! Same message as for an invoice that does not exist
    METHODS invoice_of_other_plant FOR TESTING.
ENDCLASS.
CLASS ltcl_plant IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create_for_multiple_cds( i_for_entities = VALUE #(
      ( i_for_entity = 'ZC_AIB_DEMOORDERITEM' ) ( i_for_entity = 'ZC_AIB_DEMOSTOCK' )
      ( i_for_entity = 'ZC_AIB_DEMOPURCHASE' ) ( i_for_entity = 'ZC_AIB_DEMOINVOICE' ) ) ).
    sql_environment = lcl_call=>config_doubles( ).
  ENDMETHOD.
  METHOD class_teardown.
    cds_environment->destroy( ).
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    DATA(sample) = NEW zcl_aib_scenario_setup( ).
    cds_environment->clear_doubles( ).
    cds_environment->get_access_control_double( )->disable_access_control( ).
    sql_environment->clear_doubles( ).
    DATA(order_items) = sample->order_items( ).
    DATA(stock) = sample->stock( ).
    DATA(purchases) = sample->purchases( ).
    DATA(invoices) = sample->invoices( ).
    cds_environment->insert_test_data( order_items ).
    cds_environment->insert_test_data( stock ).
    cds_environment->insert_test_data( purchases ).
    cds_environment->insert_test_data( invoices ).
    " Only now: rows written to the SQL doubles before the calls above are gone after them
    messages = sample->write_config( ).
  ENDMETHOD.
  METHOD teardown.
    cds_environment->get_access_control_double( )->disable_access_control( ).
  ENDMETHOD.
  METHOD supply.
    result = lcl_call=>execute( access_id = 'DEMO_SUPPLY' tool = tool args_json = args_json ).
  ENDMETHOD.
  METHOD check_invoice.
    result = lcl_call=>execute( access_id = 'DEMO_INVOICE' tool = `demo_invoice_check`
                                args_json = |\{"invoice":"{ invoice }"\}| )-json.
  ENDMETHOD.
  METHOD setup_without_errors.
    cl_abap_unit_assert=>assert_equals( act = lines( messages ) exp = 7 ).
    LOOP AT messages INTO DATA(message).
      cl_abap_unit_assert=>assert_char_cp( act = message exp = `demo_* is registered at access point DEMO_*` ).
    ENDLOOP.
  ENDMETHOD.
  METHOD order_items.
    DATA(result) = supply( tool = `demo_order_items` args_json = `{"salesOrder":"3001"}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json
      exp = `*"material":"SEAL-20","quantity":30,"requestedDate":"2027-02-12"*` ).
  ENDMETHOD.
  METHOD stock_of_order.
    DATA(result) = supply( tool = `demo_stock` args_json = `{"material":["PUMP-100","SEAL-20"],"plant":"1000"}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"freeQuantity":25*"freeQuantity":5}*` ).
  ENDMETHOD.
  METHOD purchase_orders_of_order.
    DATA(result) = supply( tool = `demo_purchase_orders` args_json = `{"material":["SEAL-20"],"plant":"1000"}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json
      exp = `*"purchaseOrder":"4500000011"*"openQuantity":100,"confirmedDate":"2027-02-18"*` ).
  ENDMETHOD.
  METHOD partly_received.
    DATA(result) = supply( tool = `demo_purchase_orders`
                           args_json = `{"material":["VALVE-3"],"confirmedDateFrom":"2027-01-01"}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"openQuantity":15,*` ).
  ENDMETHOD.
  METHOD order_of_other_plant.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DPLNT` field = `ZAIB_DWERK` value = `2000` ).
    cl_abap_unit_assert=>assert_equals(
      act = supply( tool = `demo_order_items` args_json = `{"salesOrder":"3001"}` )-row_count exp = 0 ).
    cl_abap_unit_assert=>assert_equals(
      act = supply( tool = `demo_order_items` args_json = `{"salesOrder":"3003"}` )-row_count exp = 2 ).
  ENDMETHOD.
  METHOD stock_of_own_plant_only.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DPLNT` field = `ZAIB_DWERK` value = `2000` ).
    DATA(result) = supply( tool = `demo_stock` args_json = `{"material":["PUMP-100"]}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"freeQuantity":3}*` ).
  ENDMETHOD.
  METHOD purchases_of_own_plant_only.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DPLNT` field = `ZAIB_DWERK` value = `2000` ).
    cl_abap_unit_assert=>assert_equals(
      act = supply( tool = `demo_purchase_orders` args_json = `{"material":["SEAL-20","VALVE-3"]}` )-row_count exp = 2 ).
  ENDMETHOD.
  METHOD invoices_of_own_plant_only.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DPLNT` field = `ZAIB_DWERK` value = `2000` ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = lcl_call=>execute(
      access_id = 'DEMO_INVOICE' tool = `demo_invoice_search` args_json = `{"supplier":"5001"}` )-row_count ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lcl_call=>execute(
      access_id = 'DEMO_INVOICE' tool = `demo_invoice_search` args_json = `{"supplier":"5003"}` )-row_count ).
  ENDMETHOD.
  METHOD correct_invoice.
    cl_abap_unit_assert=>assert_equals( act = check_invoice( `90001` )
      exp = `{"invoice":"90001","supplier":"5001","passed":true,"checkedItems":1,"findings":[]}` ).
  ENDMETHOD.
  METHOD more_than_received.
    cl_abap_unit_assert=>assert_char_cp( act = check_invoice( `90002` )
      exp = `*"passed":false*"rule":"QUANTITY","expected":"120","actual":"200"*80 too many*` ).
  ENDMETHOD.
  METHOD price_too_high.
    cl_abap_unit_assert=>assert_char_cp( act = check_invoice( `90003` )
      exp = `*"rule":"PRICE","expected":"420.00 EUR","actual":"462.00 EUR"*difference is 210.00 EUR*` ).
  ENDMETHOD.
  METHOD invoiced_twice.
    cl_abap_unit_assert=>assert_char_cp( act = check_invoice( `90004` ) exp = `*"passed":true*` ).
    cl_abap_unit_assert=>assert_char_cp( act = check_invoice( `90005` )
      exp = `*already charged by invoice 90004 item 10*probably invoiced twice*` ).
  ENDMETHOD.
  METHOD unknown_purchase_order.
    cl_abap_unit_assert=>assert_char_cp( act = check_invoice( `90006` ) exp = `*"rule":"PURCHASE_ORDER"*` ).
  ENDMETHOD.
  METHOD invoice_of_other_plant.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DPLNT` field = `ZAIB_DWERK` value = `2000` ).
    TRY.
        check_invoice( `90001` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( act = error->get_text( ) exp = `Invoice 90001 was not found.` ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

"! The totals read another view with DCL. That one does not count, only the DCL of the totals does.
CLASS ltcl_expense_totals DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS travel
      RETURNING VALUE(result) TYPE zif_aib_tool=>ty_result
      RAISING   zcx_aib_tool.
    METHODS all_cost_centers FOR TESTING RAISING cx_static_check.
    METHODS own_cost_center FOR TESTING RAISING cx_static_check.
    METHODS no_authorization FOR TESTING RAISING cx_static_check.
ENDCLASS.
CLASS ltcl_expense_totals IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZC_AIB_DEMOEXPENSETOTAL' ).
    sql_environment = lcl_call=>config_doubles( ).
  ENDMETHOD.
  METHOD class_teardown.
    cds_environment->destroy( ).
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    DATA postings TYPE STANDARD TABLE OF ZC_AIB_DemoExpense WITH EMPTY KEY.
    cds_environment->clear_doubles( ).
    cds_environment->get_access_control_double( )->disable_access_control( ).
    sql_environment->clear_doubles( ).
    LOOP AT NEW zcl_aib_scenario_setup( )->expenses( ) INTO DATA(expense).
      APPEND VALUE #( posting     = expense-posting
                      costcenter  = expense-cost_center
                      period      = expense-posting_period
                      expensetype = expense-expense_type
                      amount      = expense-amount
                      currency    = expense-currency
                      postingtext = expense-posting_text ) TO postings.
    ENDLOOP.
    cds_environment->insert_test_data( postings ).
    NEW zcl_aib_scenario_setup( )->write_config( ).
  ENDMETHOD.
  METHOD teardown.
    cds_environment->get_access_control_double( )->disable_access_control( ).
  ENDMETHOD.
  METHOD travel.
    result = lcl_call=>execute( access_id = 'DEMO_EXPENSE' tool = `demo_expense_totals`
      args_json = `{"periodFrom":"202610","periodTo":"202612","expenseType":"TRAVEL"}` ).
  ENDMETHOD.
  METHOD all_cost_centers.
    DATA(result) = travel( ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 6 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"4100"*"1240.00"*"4200"*"4300"*"700.00"*` ).
  ENDMETHOD.
  METHOD own_cost_center.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DCOST` field = `ZAIB_DKOST` value = `4100` ).
    DATA(result) = travel( ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 3 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"1240.00"*"860.50"*"399.50"*` ).
  ENDMETHOD.
  METHOD no_authorization.
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DCOST` field = `ZAIB_DKOST` value = `9999` ).
    cl_abap_unit_assert=>assert_equals( act = travel( )-row_count exp = 0 ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_expense_postings DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS row_count
      IMPORTING cost_center   TYPE string
      RETURNING VALUE(result) TYPE i
      RAISING   zcx_aib_tool.
    METHODS own_cost_center_only FOR TESTING RAISING cx_static_check.
ENDCLASS.
CLASS ltcl_expense_postings IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZC_AIB_DEMOEXPENSE' ).
    sql_environment = lcl_call=>config_doubles( ).
  ENDMETHOD.
  METHOD class_teardown.
    cds_environment->destroy( ).
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    cds_environment->clear_doubles( ).
    cds_environment->get_access_control_double( )->disable_access_control( ).
    sql_environment->clear_doubles( ).
    DATA(expenses) = NEW zcl_aib_scenario_setup( )->expenses( ).
    cds_environment->insert_test_data( expenses ).
    NEW zcl_aib_scenario_setup( )->write_config( ).
  ENDMETHOD.
  METHOD teardown.
    cds_environment->get_access_control_double( )->disable_access_control( ).
  ENDMETHOD.
  METHOD row_count.
    result = lcl_call=>execute( access_id = 'DEMO_EXPENSE' tool = `demo_expense_postings`
      args_json = |\{"costCenter":"{ cost_center }","periodFrom":"202610","periodTo":"202612"\}| )-row_count.
  ENDMETHOD.
  METHOD own_cost_center_only.
    cl_abap_unit_assert=>assert_equals( act = row_count( `4200` ) exp = 3 ).
    lcl_call=>grant( environment = cds_environment object = `ZAIB_DCOST` field = `ZAIB_DKOST` value = `4100` ).
    cl_abap_unit_assert=>assert_equals( act = row_count( `4100` ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = row_count( `4200` ) exp = 0 ).
  ENDMETHOD.
ENDCLASS.
