"! Query class of the custom entity ZI_AIB_DemoCustomerTotal.
"! It reads the orders through a view with access control, so a user only gets totals of orders that they may see.
"! Written like any other query class: nothing here knows the AI Bridge.
CLASS zcl_aib_demo_query DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
ENDCLASS.
CLASS zcl_aib_demo_query IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA parties TYPE RANGE OF zc_aib_demoorder-soldtoparty.
    DATA currencies TYPE RANGE OF zc_aib_demoorder-currency.
    DATA totals TYPE STANDARD TABLE OF zi_aib_democustomertotal WITH EMPTY KEY.
    TRY.
        LOOP AT io_request->get_filter( )->get_as_ranges( ) INTO DATA(filter).
          CASE filter-name.
            WHEN 'SOLDTOPARTY'.
              parties = CORRESPONDING #( filter-range ).
            WHEN 'CURRENCY'.
              currencies = CORRESPONDING #( filter-range ).
            WHEN OTHERS.
              " Ignoring a filter would return wrong data
              RAISE EXCEPTION TYPE lcx_query.
          ENDCASE.
        ENDLOOP.
      CATCH cx_rap_query_filter_no_range INTO DATA(error).
        RAISE EXCEPTION TYPE lcx_query EXPORTING previous = error.
    ENDTRY.

    SELECT FROM zc_aib_demoorder
      FIELDS soldtoparty, currency, COUNT( * ) AS numberoforders, SUM( netamount ) AS netamount
      WHERE soldtoparty IN @parties AND currency IN @currencies
      GROUP BY soldtoparty, currency
      ORDER BY soldtoparty, currency
      INTO CORRESPONDING FIELDS OF TABLE @totals.

    " An app may ask for an order. SAP refuses the request if the class does not read it.
    DATA(order) = VALUE abap_sortorder_tab( FOR element IN io_request->get_sort_elements( )
                                            ( name = to_upper( element-element_name ) descending = element-descending ) ).
    IF order IS NOT INITIAL.
      SORT totals BY (order).
    ENDIF.

    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( totals ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(paging) = io_request->get_paging( ).
    DATA(offset) = CONV i( paging->get_offset( ) ).
    DATA(size) = paging->get_page_size( ).
    IF offset > 0.
      DELETE totals TO offset.
    ENDIF.
    IF size <> if_rap_query_paging=>page_size_unlimited.
      DELETE totals FROM CONV i( size ) + 1.
    ENDIF.
    io_response->set_data( totals ).
  ENDMETHOD.
ENDCLASS.
