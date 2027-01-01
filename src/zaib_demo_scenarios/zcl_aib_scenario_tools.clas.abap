"! Tools of the demo scenarios that need their own code. Each one is a local class that has the name of its
"! SOURCE in ZAIB_TOOL: INVOICE_CHECK is local class LCL_INVOICE_CHECK. CREATE_TOOL connects the two.
CLASS zcl_aib_scenario_tools DEFINITION PUBLIC INHERITING FROM zcl_aib_toolset FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Values of SOURCE in ZAIB_TOOL
    CONSTANTS:
      BEGIN OF source_of,
        invoice_check TYPE zaib_tool-source VALUE 'INVOICE_CHECK',
      END OF source_of.
  PROTECTED SECTION.
    METHODS create_tool REDEFINITION.
ENDCLASS.
CLASS zcl_aib_scenario_tools IMPLEMENTATION.
  METHOD create_tool.
    CASE source.
      WHEN source_of-invoice_check.
        result = NEW lcl_invoice_check( ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
