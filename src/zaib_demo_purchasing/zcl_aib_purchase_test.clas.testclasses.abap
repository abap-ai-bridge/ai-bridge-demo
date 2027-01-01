"! Everything around the tools that is not under test
CLASS ltd_surroundings DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_aib_authorizer.
    INTERFACES zif_aib_limiter.
    INTERFACES zif_aib_audit.
    DATA audit TYPE zaib_audit.
ENDCLASS.
CLASS ltd_surroundings IMPLEMENTATION.
  METHOD zif_aib_authorizer~may_use_tool.
    result = abap_true.
  ENDMETHOD.
  METHOD zif_aib_limiter~exceeded.
    result = abap_false.
  ENDMETHOD.
  METHOD zif_aib_audit~start.
    audit = entry.
  ENDMETHOD.
  METHOD zif_aib_audit~finish.
    audit-outcome = outcome.
    audit-message = message.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_purchase DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CONSTANTS new_order TYPE string VALUE
      `{"supplier":"5001","plant":"1000","material":"SEAL-20","quantity":10,"deliveryDate":"2099-12-31"}`.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA surroundings TYPE REF TO ltd_surroundings.
    DATA invoker TYPE REF TO zif_aib_invoker.
    DATA messages TYPE string_table.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS call
      IMPORTING tool          TYPE string
                args_json     TYPE string
      RETURNING VALUE(result) TYPE zif_aib_invoker=>ty_outcome.
    METHODS order
      IMPORTING number        TYPE zaib_demo_po-purchase_order
      RETURNING VALUE(result) TYPE zaib_demo_po.
    METHODS setup_without_errors FOR TESTING.
    METHODS search FOR TESTING.
    METHODS create_returns_number FOR TESTING.
    METHODS two_orders_in_one_session FOR TESTING.
    METHODS failed_save_is_reported FOR TESTING.
    METHODS nothing_left_after_failure FOR TESTING.
    METHODS change_one_field FOR TESTING.
    METHODS change_nothing FOR TESTING.
    METHODS release FOR TESTING.
    METHODS released_order_is_final FOR TESTING.
    METHODS unknown_order FOR TESTING.
ENDCLASS.
CLASS ltcl_purchase IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create_for_multiple_cds( VALUE #(
      ( i_for_entity = 'ZR_AIB_DEMOPURCHORDERTP' ) ( i_for_entity = 'ZC_AIB_DEMOPURCHORDER' ) ) ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_TOOLSET' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_ACC_TOOL' ) ( 'ZAIB_TOOL' )
      ( 'ZAIB_TOOL_FIELD' ) ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    cds_environment->clear_doubles( ).
    cds_environment->get_access_control_double( )->disable_access_control( ).
    sql_environment->clear_doubles( ).
    DATA(sample) = NEW zcl_aib_purchase_setup( ).
    sample->write_demo_data( ).
    messages = sample->write_config( ).
    surroundings = NEW #( ).
    invoker = NEW zcl_aib_invoker( catalog    = NEW zcl_aib_catalog( )
                                   authorizer = surroundings
                                   factory    = NEW zcl_aib_factory( )
                                   limiter    = surroundings
                                   audit      = surroundings
                                   tx         = NEW zcl_aib_rap_tx( ) ).
  ENDMETHOD.
  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD call.
    result = invoker->call( context   = VALUE #( direction = zif_aib_invoker=>direction-inbound
                                                 access_id = zcl_aib_purchase_setup=>name )
                            tool      = tool
                            args_json = args_json ).
  ENDMETHOD.
  METHOD order.
    SELECT SINGLE FROM zaib_demo_po FIELDS * WHERE purchase_order = @number INTO @result.
  ENDMETHOD.

  METHOD setup_without_errors.
    cl_abap_unit_assert=>assert_equals( act = lines( messages ) exp = 4 ).
    LOOP AT messages INTO DATA(message).
      cl_abap_unit_assert=>assert_char_cp( act = message exp = `demo_po_* is registered at access point DEMO_PURCHASE*` ).
    ENDLOOP.
  ENDMETHOD.
  METHOD search.
    DATA(outcome) = call( tool = `demo_po_search` args_json = `{"plant":"1000","status":"N"}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-success msg = outcome-message ).
    cl_abap_unit_assert=>assert_char_cp( act = outcome-json exp = `*"4600000001"*"quantity":50*` ).
  ENDMETHOD.
  METHOD create_returns_number.
    DATA(outcome) = call( tool = `demo_po_create` args_json = new_order ).
    cl_abap_unit_assert=>assert_equals( act = outcome-message exp = `` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-json exp = `{"purchaseOrder":"4600000003"}` ).
    DATA(order) = order( '4600000003' ).
    cl_abap_unit_assert=>assert_equals( act = order-supplier exp = '0000005001' ).
    cl_abap_unit_assert=>assert_equals( act = order-quantity exp = 10 ).
    cl_abap_unit_assert=>assert_equals( act = order-status exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = surroundings->audit-outcome exp = zif_aib_invoker=>status-success ).
  ENDMETHOD.
  METHOD two_orders_in_one_session.
    call( tool = `demo_po_create` args_json = new_order ).
    cl_abap_unit_assert=>assert_equals( act = call( tool = `demo_po_create` args_json = new_order )-json
                                        exp = `{"purchaseOrder":"4600000004"}` ).
  ENDMETHOD.
  METHOD failed_save_is_reported.
    " The validation runs while saving, so the tool itself has already finished without an error
    DATA(outcome) = call( tool = `demo_po_create` args_json =
      `{"supplier":"5001","plant":"1000","material":"SEAL-20","quantity":0,"deliveryDate":"2020-01-01"}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-error ).
    cl_abap_unit_assert=>assert_equals( act = outcome-message
      exp = `The quantity must be at least 1. The delivery date must not be in the past.` ).
    cl_abap_unit_assert=>assert_initial( outcome-json ).
    cl_abap_unit_assert=>assert_equals( act = surroundings->audit-outcome exp = zif_aib_invoker=>status-error ).
    cl_abap_unit_assert=>assert_initial( order( '4600000003' ) ).
  ENDMETHOD.
  METHOD nothing_left_after_failure.
    " The refused order must not come back with the next save
    call( tool = `demo_po_create` args_json =
      `{"supplier":"5001","plant":"1000","material":"SEAL-20","quantity":0,"deliveryDate":"2099-12-31"}` ).
    DATA(outcome) = call( tool = `demo_po_create` args_json = new_order ).
    cl_abap_unit_assert=>assert_equals( act = outcome-json exp = `{"purchaseOrder":"4600000003"}` msg = outcome-message ).
    SELECT FROM zaib_demo_po FIELDS COUNT( * ) INTO @DATA(order_count).
    cl_abap_unit_assert=>assert_equals( act = order_count exp = 3 ).
  ENDMETHOD.
  METHOD change_one_field.
    DATA(outcome) = call( tool = `demo_po_change` args_json = `{"purchaseOrder":"4600000001","quantity":70,` &&
                                                              `"deliveryDate":"2099-12-31"}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-success msg = outcome-message ).
    outcome = call( tool = `demo_po_change` args_json = `{"purchaseOrder":"4600000001","quantity":75}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-success msg = outcome-message ).
    DATA(order) = order( '4600000001' ).
    cl_abap_unit_assert=>assert_equals( act = order-quantity exp = 75 ).
    cl_abap_unit_assert=>assert_equals( act = order-delivery_date exp = '20991231' ).
  ENDMETHOD.
  METHOD change_nothing.
    cl_abap_unit_assert=>assert_equals(
      act = call( tool = `demo_po_change` args_json = `{"purchaseOrder":"4600000001"}` )-message
      exp = `Nothing to change: quantity or deliveryDate is needed.` ).
  ENDMETHOD.
  METHOD release.
    DATA(outcome) = call( tool = `demo_po_release` args_json = `{"purchaseOrder":"4600000001"}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-json exp = `{"purchaseOrder":"4600000001"}` msg = outcome-message ).
    cl_abap_unit_assert=>assert_equals( act = order( '4600000001' )-status exp = 'R' ).
  ENDMETHOD.
  METHOD released_order_is_final.
    DATA(expected) = `This is not possible in the current state of the object.`.
    cl_abap_unit_assert=>assert_equals(
      act = call( tool = `demo_po_change` args_json = `{"purchaseOrder":"4600000002","quantity":1}` )-message
      exp = expected ).
    cl_abap_unit_assert=>assert_equals(
      act = call( tool = `demo_po_release` args_json = `{"purchaseOrder":"4600000002"}` )-message
      exp = expected ).
    cl_abap_unit_assert=>assert_equals( act = order( '4600000002' )-quantity exp = 80 ).
  ENDMETHOD.
  METHOD unknown_order.
    DATA(outcome) = call( tool = `demo_po_release` args_json = `{"purchaseOrder":"4699999999"}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-error ).
    cl_abap_unit_assert=>assert_equals( act = outcome-message exp = `The object was not found.` ).
    outcome = call( tool = `demo_po_change` args_json = `{"purchaseOrder":"4699999999","quantity":1}` ).
    cl_abap_unit_assert=>assert_equals( act = outcome-status exp = zif_aib_invoker=>status-error ).
  ENDMETHOD.
ENDCLASS.
