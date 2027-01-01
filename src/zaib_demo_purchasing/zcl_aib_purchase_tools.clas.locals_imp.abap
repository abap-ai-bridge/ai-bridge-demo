"! SOURCE = ORDER_CREATE
"! The business object assigns the number while saving, so it is read after the save.
CLASS lcl_order_create DEFINITION INHERITING FROM zcl_aib_rap_tool FINAL.
  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS run REDEFINITION.
    METHODS after_save REDEFINITION.
  PRIVATE SECTION.
    DATA mapped TYPE RESPONSE FOR MAPPED EARLY zr_aib_demopurchordertp.
    DATA:
      BEGIN OF input,
        supplier      TYPE zaib_demo_po-supplier,
        plant         TYPE zaib_demo_po-plant,
        material      TYPE zaib_demo_po-material,
        quantity      TYPE zaib_demo_po-quantity,
        delivery_date TYPE zaib_demo_po-delivery_date,
      END OF input,
      BEGIN OF output,
        purchase_order TYPE string,
      END OF output.
ENDCLASS.
CLASS lcl_order_create IMPLEMENTATION.
  METHOD define.
    result = VALUE #(
      activity = zif_aib_tool=>activity_create
      input    = REF #( input )
      output   = REF #( output )
      fields   = VALUE #(
        ( name = `INPUT-SUPPLIER`        text = `Supplier number` )
        ( name = `INPUT-PLANT`           text = `Plant that receives the goods` )
        ( name = `INPUT-MATERIAL`        text = `Material number in upper case` )
        ( name = `INPUT-QUANTITY`        text = `Quantity in pieces, at least 1` )
        ( name = `INPUT-DELIVERY_DATE`   text = `Requested delivery date, not in the past` )
        ( name = `OUTPUT-PURCHASE_ORDER` text = `Number of the new purchase order. It is not released yet` ) ) ).
  ENDMETHOD.

  METHOD run.
    MODIFY ENTITIES OF zr_aib_demopurchordertp
      ENTITY purchaseorder
      CREATE FIELDS ( supplier plant material quantity deliverydate )
      WITH VALUE #( ( %cid         = 'NEW'
                      supplier     = |{ input-supplier ALPHA = IN }|
                      plant        = input-plant
                      material     = input-material
                      quantity     = input-quantity
                      deliverydate = input-delivery_date ) )
      MAPPED mapped FAILED DATA(failed) REPORTED DATA(reported).
    check_response( failed = failed reported = reported ).
  ENDMETHOD.

  METHOD after_save.
    LOOP AT mapped-purchaseorder ASSIGNING FIELD-SYMBOL(<order>).
      CONVERT KEY OF zr_aib_demopurchordertp FROM <order>-%pid TO <order>-%key.
      output-purchase_order = <order>-purchaseorder.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.

"! SOURCE = ORDER_CHANGE
CLASS lcl_order_change DEFINITION INHERITING FROM zcl_aib_rap_tool FINAL.
  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS run REDEFINITION.
  PRIVATE SECTION.
    DATA:
      BEGIN OF input,
        purchase_order TYPE zaib_demo_po-purchase_order,
        quantity       TYPE zaib_demo_po-quantity,
        delivery_date  TYPE zaib_demo_po-delivery_date,
      END OF input,
      BEGIN OF output,
        purchase_order TYPE string,
      END OF output.
ENDCLASS.
CLASS lcl_order_change IMPLEMENTATION.
  METHOD define.
    result = VALUE #(
      activity = zif_aib_tool=>activity_change
      input    = REF #( input )
      output   = REF #( output )
      fields   = VALUE #(
        ( name = `INPUT-PURCHASE_ORDER`  text = `Number of a purchase order that is not released yet` )
        ( name = `INPUT-QUANTITY`        text = `New quantity in pieces. Leave it out to keep the old one` optional = abap_true )
        ( name = `INPUT-DELIVERY_DATE`   text = `New delivery date. Leave it out to keep the old one` optional = abap_true )
        ( name = `OUTPUT-PURCHASE_ORDER` text = `Number of the changed purchase order` ) ) ).
  ENDMETHOD.

  METHOD run.
    IF input-quantity IS INITIAL AND input-delivery_date IS INITIAL.
      RAISE EXCEPTION NEW zcx_aib_tool( message = `Nothing to change: quantity or deliveryDate is needed.` ).
    ENDIF.
    " Only the fields marked in %CONTROL are changed
    MODIFY ENTITIES OF zr_aib_demopurchordertp
      ENTITY purchaseorder
      UPDATE FROM VALUE #( (
        purchaseorder         = input-purchase_order
        quantity              = input-quantity
        deliverydate          = input-delivery_date
        %control-quantity     = COND #( WHEN input-quantity IS NOT INITIAL THEN if_abap_behv=>mk-on )
        %control-deliverydate = COND #( WHEN input-delivery_date IS NOT INITIAL THEN if_abap_behv=>mk-on ) ) )
      FAILED DATA(failed) REPORTED DATA(reported).
    check_response( failed = failed reported = reported ).
    output-purchase_order = input-purchase_order.
  ENDMETHOD.
ENDCLASS.

"! SOURCE = ORDER_RELEASE
CLASS lcl_order_release DEFINITION INHERITING FROM zcl_aib_rap_tool FINAL.
  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS run REDEFINITION.
  PRIVATE SECTION.
    DATA:
      BEGIN OF input,
        purchase_order TYPE zaib_demo_po-purchase_order,
      END OF input,
      BEGIN OF output,
        purchase_order TYPE string,
      END OF output.
ENDCLASS.
CLASS lcl_order_release IMPLEMENTATION.
  METHOD define.
    result = VALUE #(
      activity = zif_aib_tool=>activity_execute
      input    = REF #( input )
      output   = REF #( output )
      fields   = VALUE #(
        ( name = `INPUT-PURCHASE_ORDER`  text = `Number of the purchase order` )
        ( name = `OUTPUT-PURCHASE_ORDER` text = `Number of the released purchase order` ) ) ).
  ENDMETHOD.

  METHOD run.
    MODIFY ENTITIES OF zr_aib_demopurchordertp
      ENTITY purchaseorder EXECUTE release FROM VALUE #( ( purchaseorder = input-purchase_order ) )
      FAILED DATA(failed) REPORTED DATA(reported).
    check_response( failed = failed reported = reported ).
    output-purchase_order = input-purchase_order.
  ENDMETHOD.
ENDCLASS.
