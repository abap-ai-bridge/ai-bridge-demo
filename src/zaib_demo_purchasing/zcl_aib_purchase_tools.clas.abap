"! Writing tools for the demo purchase orders, see docs/purchase-orders.md. Each one is a local class with the
"! name of its SOURCE in ZAIB_TOOL: ORDER_CREATE is LCL_ORDER_CREATE. Searching needs no code, that is a view tool.
CLASS zcl_aib_purchase_tools DEFINITION PUBLIC INHERITING FROM zcl_aib_toolset FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Values of SOURCE in ZAIB_TOOL
    CONSTANTS:
      BEGIN OF source_of,
        order_create  TYPE zaib_tool-source VALUE 'ORDER_CREATE',
        order_change  TYPE zaib_tool-source VALUE 'ORDER_CHANGE',
        order_release TYPE zaib_tool-source VALUE 'ORDER_RELEASE',
      END OF source_of.
  PROTECTED SECTION.
    METHODS create_tool REDEFINITION.
ENDCLASS.
CLASS zcl_aib_purchase_tools IMPLEMENTATION.
  METHOD create_tool.
    CASE source.
      WHEN source_of-order_create.
        result = NEW lcl_order_create( ).
      WHEN source_of-order_change.
        result = NEW lcl_order_change( ).
      WHEN source_of-order_release.
        result = NEW lcl_order_release( ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
