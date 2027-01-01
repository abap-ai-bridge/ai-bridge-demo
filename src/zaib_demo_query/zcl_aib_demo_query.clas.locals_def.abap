"! SAP's exception classes for query classes are abstract, so every query class brings its own
CLASS lcx_query DEFINITION INHERITING FROM cx_rap_query_provider FINAL.
ENDCLASS.
