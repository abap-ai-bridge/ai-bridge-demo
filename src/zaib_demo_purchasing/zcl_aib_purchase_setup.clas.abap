"! Sets up the demo of docs/purchase-orders.md: configuration and two sample orders. Start with F9 in ADT.
"! Running it again restores configuration and sample orders, orders created by the tools stay.
"! No COMMIT: the installation kit commits itself, in ADT the end of the program does it.
CLASS zcl_aib_purchase_setup DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
    "! Access point and toolset have the same name
    CONSTANTS name TYPE zaib_access-access_id VALUE 'DEMO_PURCHASE'.
    "! One line per tool, a line with ERROR if something is wrong
    METHODS write_config RETURNING VALUE(result) TYPE string_table.
    METHODS write_demo_data.
  PRIVATE SECTION.
    METHODS write_access_point.
    METHODS write_search RETURNING VALUE(result) TYPE string.
    "! A tool with its own code has no fields, so ZCL_AIB_VIEW_SETUP cannot write it
    METHODS write_tool
      IMPORTING tool_name     TYPE zaib_tool-tool_name
                source        TYPE zaib_tool-source
                description   TYPE zaib_tool-description
      RETURNING VALUE(result) TYPE string.
ENDCLASS.
CLASS zcl_aib_purchase_setup IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    write_demo_data( ).
    LOOP AT write_config( ) INTO DATA(line).
      out->write( line ).
    ENDLOOP.
    out->write( `Roles that users need: see docs/purchase-orders.md.` ).
  ENDMETHOD.

  METHOD write_config.
    write_access_point( ).
    APPEND write_search( ) TO result.
    APPEND write_tool(
      tool_name   = 'demo_po_create'
      source      = zcl_aib_purchase_tools=>source_of-order_create
      description = 'Creates a purchase order for one material and returns its number. It is not released yet.' ) TO result.
    APPEND write_tool(
      tool_name   = 'demo_po_change'
      source      = zcl_aib_purchase_tools=>source_of-order_change
      description = 'Changes quantity or delivery date of a purchase order that is not released yet.' ) TO result.
    APPEND write_tool(
      tool_name   = 'demo_po_release'
      source      = zcl_aib_purchase_tools=>source_of-order_release
      description = 'Releases a purchase order. This is final, a released order cannot be changed.' ) TO result.
  ENDMETHOD.

  METHOD write_access_point.
    MODIFY zaib_access FROM @( VALUE #(
      access_id     = name
      status        = zif_aib_catalog=>status-released
      langu         = 'E'
      calls_per_min = 30
      may_write     = abap_true
      description   = 'Demo: purchase orders, writes data'
      instructions  = `Searches, creates, changes and releases purchase orders. Ask for every missing value, never guess ` &&
                      `supplier, plant, material, quantity or date. Repeat the values before you create or change an ` &&
                      `order. Release an order only if the user asks for it, never on your own after creating it.` ) ).
    MODIFY zaib_toolset FROM @( VALUE #( toolset     = name
                                         status      = zif_aib_catalog=>status-released
                                         description = 'Demo: purchase orders' ) ).
    " INSERT, not MODIFY: the table has only key fields. An existing row just sets sy-subrc = 4.
    INSERT zaib_acc_toolset FROM @( VALUE #( access_id = name toolset = name ) ).
  ENDMETHOD.

  METHOD write_search.
    result = NEW zcl_aib_view_setup( )->write( VALUE #(
      access_id   = name
      toolset     = name
      tool_name   = 'demo_po_search'
      view        = 'ZC_AIB_DEMOPURCHORDER'
      description = 'Finds the purchase orders of a plant with supplier, material, quantity, delivery date and status.'
      fields      = VALUE #(
        ( field_name = 'Plant' json_name = 'plant' role = 'R' text = 'Plant that receives the goods' )
        ( field_name = 'PurchaseOrder' json_name = 'purchaseOrder' role = 'O' text = 'Purchase order number' )
        ( field_name = 'Supplier' json_name = 'supplier' role = 'O' is_alpha = 'X' text = 'Supplier number' )
        ( field_name = 'Material' json_name = 'material' role = 'O' text = 'Material number in upper case' )
        ( field_name = 'Quantity' json_name = 'quantity' text = 'Quantity in pieces' )
        ( field_name = 'DeliveryDate' json_name = 'deliveryDate' role = 'O' filter_kind = 'R'
          text = 'Requested delivery date' )
        ( field_name = 'Status' json_name = 'status' role = 'O' text = 'N not released, R released' ) ) ) ).
  ENDMETHOD.

  METHOD write_tool.
    DATA(tool) = VALUE zaib_tool( tool_name   = tool_name
                                  toolset     = name
                                  class_name  = 'ZCL_AIB_PURCHASE_TOOLS'
                                  source      = source
                                  status      = zif_aib_catalog=>status-released
                                  max_rows    = 1
                                  description = description ).
    TRY.
        NEW zcl_aib_tool_check( )->check( tool = tool fields = VALUE #( ) ).
      CATCH zcx_aib_tool INTO DATA(error).
        result = |ERROR, { tool_name } is not written: { error->get_text( ) }|.
        RETURN.
    ENDTRY.
    MODIFY zaib_tool FROM @tool.
    result = |{ tool_name } is registered at access point { name }.|.
  ENDMETHOD.

  METHOD write_demo_data.
    DATA orders TYPE STANDARD TABLE OF zaib_demo_po WITH EMPTY KEY.
    orders = VALUE #( plant = '1000' supplier = '0000005001'
      ( purchase_order = '4600000001' material = 'SEAL-20' quantity = 50 delivery_date = '20270301'
        status = 'N' )
      ( purchase_order = '4600000002' material = 'FILTER-4' quantity = 80 delivery_date = '20270305'
        status = 'R' ) ).
    MODIFY zaib_demo_po FROM TABLE @orders.
  ENDMETHOD.
ENDCLASS.
