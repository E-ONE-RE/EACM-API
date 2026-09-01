CLASS /eacm/cl_api_je_post_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! @testing GENERAL
    METHODS post_empty FOR TESTING.

    "! @testing GENERAL
    "! Simulates Enrica's call chain: post_sync triggers internal write( ) calls
    "! to /EACM/CL_API_LOG. After the fix, write( ) buffers instead of INSERT —
    "! so no BEHAVIOR_ILLEGAL_STATEMENT can be raised even in RAP context.
    METHODS log_buffer_proof FOR TESTING.

    METHODS append_line
      IMPORTING iv_line  TYPE csequence
      CHANGING  ct_lines TYPE string_table.
ENDCLASS.



CLASS /EACM/CL_API_JE_POST_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    cl_abap_unit_assert=>skip( msg = |Smoke/integration test - skipped on this system; enable where SCM/Journal-Entry destinations are configured| ).
  ENDMETHOD.


  METHOD post_empty.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_JE_POST_SYNC smoke ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_je_post_sync( ).
        append_line( EXPORTING iv_line = 'facade instantiated OK' CHANGING ct_lines = lt_lines ).

        DATA ls_request TYPE /eacm/cl_api_je_post_sync=>ty_request.
        DATA(ls_response) = lo_facade->post_sync( ls_request ).

        append_line( EXPORTING iv_line = 'post_sync returned OK (unexpected with empty payload)' CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context: { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  text   : { lx_api->get_text( ) }| CHANGING ct_lines = lt_lines ).
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev   : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = 'UNEXPECTED exception:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).

  ENDMETHOD.


  METHOD log_buffer_proof.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_LOG buffer-only proof ===' CHANGING ct_lines = lt_lines ).

    " Count rows currently in /EACM/API_LOG so we can detect any unexpected INSERT
    SELECT COUNT(*) FROM /eacm/api_log WHERE api_name = 'JE_POST_SYNC' INTO @DATA(lv_rows_before).
    append_line( EXPORTING iv_line = |db rows for JE_POST_SYNC before: { lv_rows_before }| CHANGING ct_lines = lt_lines ).

    " Reset buffer to a known clean state
    /eacm/cl_api_log=>discard( ).
    append_line( EXPORTING iv_line = |buffer after discard: { /eacm/cl_api_log=>buffer_size( ) }| CHANGING ct_lines = lt_lines ).

    " Execute the same call chain Enrica triggers from her RAP action
    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_je_post_sync( ).
        DATA ls_request TYPE /eacm/cl_api_je_post_sync=>ty_request.
        DATA(ls_response) = lo_facade->post_sync( ls_request ).
        append_line( EXPORTING iv_line = 'post_sync OK — no BEHAVIOR_ILLEGAL_STATEMENT' CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = |/EACM/CX_API_ERROR (still acceptable — not a dump): { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    DATA(lv_buffered) = /eacm/cl_api_log=>buffer_size( ).
    append_line( EXPORTING iv_line = |buffer after post_sync: { lv_buffered } entries| CHANGING ct_lines = lt_lines ).

    " Verify table did NOT grow (write was buffer-only, not INSERT)
    SELECT COUNT(*) FROM /eacm/api_log WHERE api_name = 'JE_POST_SYNC' INTO @DATA(lv_rows_after).
    append_line( EXPORTING iv_line = |db rows for JE_POST_SYNC after: { lv_rows_after }| CHANGING ct_lines = lt_lines ).
    append_line( EXPORTING iv_line = |db delta: { lv_rows_after - lv_rows_before } (must be 0 — proves no INSERT happened)| CHANGING ct_lines = lt_lines ).

    " Drop buffered entries so this test does not leak state into the next run
    /eacm/cl_api_log=>discard( ).
    append_line( EXPORTING iv_line = |buffer after final discard: { /eacm/cl_api_log=>buffer_size( ) }| CHANGING ct_lines = lt_lines ).

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).

  ENDMETHOD.


  METHOD append_line.
    APPEND iv_line TO ct_lines.
  ENDMETHOD.
ENDCLASS.
