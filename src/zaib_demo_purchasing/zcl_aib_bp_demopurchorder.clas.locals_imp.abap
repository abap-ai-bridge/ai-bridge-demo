"! ZAIB_DBO for this business object and a plant
CLASS lcl_plant DEFINITION FINAL.
  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF activity,
        create  TYPE c LENGTH 2 VALUE '01',
        change  TYPE c LENGTH 2 VALUE '02',
        release TYPE c LENGTH 2 VALUE '43',
      END OF activity,
      "! Value of ZAIB_DOBJ, the access controls of the views have the same one
      business_object TYPE c LENGTH 30 VALUE 'ZR_AIB_DEMOPURCHORDERTP'.
    "! Without a plant: is there any the user may do this for? The result has the form RAP needs
    CLASS-METHODS authorization
      IMPORTING activity      TYPE c
                plant         TYPE zaib_demo_po-plant OPTIONAL
      RETURNING VALUE(result) LIKE if_abap_behv=>auth-allowed.
ENDCLASS.
CLASS lcl_plant IMPLEMENTATION.
  METHOD authorization.
    IF plant IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_DBO'
        ID 'ZAIB_DOBJ'  FIELD business_object
        ID 'ZAIB_DWERK' DUMMY
        ID 'ACTVT'      FIELD activity.
    ELSE.
      AUTHORITY-CHECK OBJECT 'ZAIB_DBO'
        ID 'ZAIB_DOBJ'  FIELD business_object
        ID 'ZAIB_DWERK' FIELD plant
        ID 'ACTVT'      FIELD activity.
    ENDIF.
    result = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
  ENDMETHOD.
ENDCLASS.

CLASS lhc_purchaseorder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS:
      BEGIN OF order_status,
        new      TYPE zaib_demo_po-status VALUE 'N',
        released TYPE zaib_demo_po-status VALUE 'R',
      END OF order_status.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR purchaseorder RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR purchaseorder RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR purchaseorder RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE purchaseorder.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION purchaseorder~release RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR purchaseorder~setdefaults.
    METHODS validate_order FOR VALIDATE ON SAVE IMPORTING keys FOR purchaseorder~validateorder.
ENDCLASS.
CLASS lhc_purchaseorder IMPLEMENTATION.
  METHOD get_global_authorizations.
    result-%create = lcl_plant=>authorization( lcl_plant=>activity-create ).
    result-%update = lcl_plant=>authorization( lcl_plant=>activity-change ).
    result-%action-release = lcl_plant=>authorization( lcl_plant=>activity-release ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder FIELDS ( plant ) WITH CORRESPONDING #( keys ) RESULT DATA(orders)
      FAILED failed.
    LOOP AT orders INTO DATA(order).
      APPEND VALUE #(
        %tky            = order-%tky
        %update         = lcl_plant=>authorization( activity = lcl_plant=>activity-change plant = order-plant )
        %action-release = lcl_plant=>authorization( activity = lcl_plant=>activity-release plant = order-plant )
      ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(orders)
      FAILED failed.
    LOOP AT orders INTO DATA(order).
      " A released order is final
      DATA(is_open) = COND #( WHEN order-status = order_status-released
                              THEN if_abap_behv=>fc-o-disabled ELSE if_abap_behv=>fc-o-enabled ).
      APPEND VALUE #( %tky = order-%tky %update = is_open %action-release = is_open ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE plant IS NOT INITIAL.
      IF lcl_plant=>authorization( activity = lcl_plant=>activity-create
                                   plant    = entity-plant ) = if_abap_behv=>auth-allowed.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %cid = entity-%cid %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-purchaseorder.
      APPEND VALUE #( %cid = entity-%cid
                      %element-plant = if_abap_behv=>mk-on
                      %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = |You may not order for plant { entity-plant }.| ) )
        TO reported-purchaseorder.
    ENDLOOP.
  ENDMETHOD.

  METHOD release.
    " FAILED gets the keys that do not exist. Without it the caller would believe that they were released.
    READ ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(orders)
      FAILED failed.
    MODIFY ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder UPDATE FIELDS ( status )
      WITH VALUE #( FOR found IN orders ( %tky = found-%tky status = order_status-released ) ).
    READ ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder ALL FIELDS WITH CORRESPONDING #( orders ) RESULT DATA(released_orders).
    result = VALUE #( FOR order IN released_orders ( %tky = order-%tky %param = order ) ).
  ENDMETHOD.

  METHOD set_defaults.
    MODIFY ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder UPDATE FIELDS ( status )
      WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = order_status-new ) ).
  ENDMETHOD.

  METHOD validate_order.
    " RAP cuts these texts after 50 characters
    READ ENTITIES OF zr_aib_demopurchordertp IN LOCAL MODE
      ENTITY purchaseorder FIELDS ( quantity deliverydate ) WITH CORRESPONDING #( keys ) RESULT DATA(orders).
    LOOP AT orders INTO DATA(order).
      IF order-quantity < 1.
        APPEND VALUE #( %tky = order-%tky ) TO failed-purchaseorder.
        APPEND VALUE #( %tky              = order-%tky
                        %element-quantity = if_abap_behv=>mk-on
                        %msg              = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                                   text     = `The quantity must be at least 1.` ) )
          TO reported-purchaseorder.
      ENDIF.
      IF order-deliverydate < cl_abap_context_info=>get_system_date( ).
        APPEND VALUE #( %tky = order-%tky ) TO failed-purchaseorder.
        APPEND VALUE #( %tky                  = order-%tky
                        %element-deliverydate = if_abap_behv=>mk-on
                        %msg                  = new_message_with_text(
                                                  severity = if_abap_behv_message=>severity-error
                                                  text     = `The delivery date must not be in the past.` ) )
          TO reported-purchaseorder.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.

CLASS lsc_purchaseorder DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS adjust_numbers REDEFINITION.
ENDCLASS.
CLASS lsc_purchaseorder IMPLEMENTATION.
  METHOD adjust_numbers.
    " Good enough for a demo. Two users who save at the same moment would get the same number and one of them
    " an error, a real object uses a number range.
    DATA number TYPE int8 VALUE 4600000000.
    SELECT SINGLE FROM zaib_demo_po FIELDS MAX( purchase_order ) INTO @DATA(last_number).
    number = nmax( val1 = number val2 = CONV int8( last_number ) ).
    LOOP AT mapped-purchaseorder ASSIGNING FIELD-SYMBOL(<order>).
      number = number + 1.
      <order>-purchaseorder = |{ number }|.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
