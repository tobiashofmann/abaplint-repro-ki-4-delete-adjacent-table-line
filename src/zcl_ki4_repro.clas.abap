CLASS zcl_ki4_repro DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES ty_integers TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    TYPES: BEGIN OF ty_row,
             key TYPE i,
             val TYPE i,
           END OF ty_row.
    TYPES ty_rows TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.

    CLASS-METHODS elementary_rows RETURNING VALUE(rv_result) TYPE string.
    CLASS-METHODS structured_rows RETURNING VALUE(rv_result) TYPE string.
ENDCLASS.

CLASS zcl_ki4_repro IMPLEMENTATION.

  METHOD elementary_rows.
    DATA(lt_values) = VALUE ty_integers( ( 1 ) ( 1 ) ( 2 ) ( 3 ) ( 3 ) ).
    DELETE ADJACENT DUPLICATES FROM lt_values COMPARING table_line.
    rv_result = |sy-subrc = { sy-subrc }, lines = { lines( lt_values ) }|.
  ENDMETHOD.

  METHOD structured_rows.
    DATA(lt_rows) = VALUE ty_rows( ( key = 1 val = 1 ) ( key = 1 val = 1 ) ( key = 1 val = 2 ) ).
    DELETE ADJACENT DUPLICATES FROM lt_rows COMPARING table_line.
    rv_result = |sy-subrc = { sy-subrc }, lines = { lines( lt_rows ) }|.
  ENDMETHOD.

ENDCLASS.
