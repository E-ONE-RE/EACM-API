CLASS /eacm/cl_api_je_bulk_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! @testing GENERAL
    METHODS post_bulk_empty FOR TESTING.
    "! @testing GENERAL
    METHODS clear_bulk_empty FOR TESTING.

    METHODS run_smoke
      IMPORTING iv_label TYPE csequence
                ix_block TYPE REF TO cl_abap_unit_assert OPTIONAL.

    METHODS append_line
      IMPORTING iv_line  TYPE csequence
      CHANGING  ct_lines TYPE string_table.

    METHODS lines_to_string
      IMPORTING it_lines       TYPE string_table
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_JE_BULK_SMOKE IMPLEMENTATION.

  METHOD class_setup.
    cl_abap_unit_assert=>skip( msg = |Smoke/integration test - skipped on this system; enable where SCM/Journal-Entry destinations are configured| ).
  ENDMETHOD.



  METHOD post_bulk_empty.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_JE_POST_BULK smoke ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_je_post_bulk( ).
        append_line( EXPORTING iv_line = 'facade instantiated OK' CHANGING ct_lines = lt_lines ).

        DATA ls_request TYPE /eacm/cl_api_je_post_bulk=>ty_request.
        lo_facade->post_bulk( ls_request ).

        append_line( EXPORTING iv_line = 'post_bulk returned OK (async dispatch)' CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context: { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev   : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    cl_abap_unit_assert=>fail( msg = lines_to_string( lt_lines ) ).

  ENDMETHOD.


  METHOD clear_bulk_empty.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_JE_CLEAR_BULK smoke ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_je_clear_bulk( ).
        append_line( EXPORTING iv_line = 'facade instantiated OK' CHANGING ct_lines = lt_lines ).

        DATA ls_request TYPE /eacm/cl_api_je_clear_bulk=>ty_request.
        lo_facade->clear_bulk( ls_request ).

        append_line( EXPORTING iv_line = 'clear_bulk returned OK (async dispatch)' CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context: { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev   : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    cl_abap_unit_assert=>fail( msg = lines_to_string( lt_lines ) ).

  ENDMETHOD.


  METHOD run_smoke.
    " unused helper kept for future shared logic
  ENDMETHOD.


  METHOD append_line.
    APPEND iv_line TO ct_lines.
  ENDMETHOD.


  METHOD lines_to_string.
    rv_text = REDUCE string(
      INIT s = ``
      FOR <line> IN it_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).
  ENDMETHOD.
ENDCLASS.
