CLASS /eacm/cl_api_acct_doc_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! @testing GENERAL
    METHODS instantiate_facade FOR TESTING.

    "! @testing GENERAL
    "! Tries a real HTTP call against ET8.
    METHODS read_smoke FOR TESTING.

    "! @testing GENERAL
    "! Fetches $metadata and dumps property names of A_OperationalAcctgDocItemCube entity type.
    METHODS metadata_smoke FOR TESTING.

    "! @testing GENERAL
    "! Real-key smoke: S100 / 2025 / 10000005 / 000001 (ET8 test document).
    METHODS read_real_smoke FOR TESTING.

    METHODS append_line
      IMPORTING iv_line  TYPE csequence
      CHANGING  ct_lines TYPE string_table.
ENDCLASS.



CLASS /EACM/CL_API_ACCT_DOC_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    cl_abap_unit_assert=>skip( msg = |Smoke/integration test - skipped on this system; enable where SCM/Journal-Entry destinations are configured| ).
  ENDMETHOD.


  METHOD instantiate_facade.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_ACCT_DOC_READ smoke ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_acct_doc_read( ).
        append_line( EXPORTING iv_line = 'facade instantiated OK' CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context: { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev   : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).

  ENDMETHOD.


  METHOD read_smoke.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_ACCT_DOC_READ — real HTTP smoke ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_acct_doc_read( ).
        append_line( EXPORTING iv_line = 'facade instantiated' CHANGING ct_lines = lt_lines ).

        DATA(lt_items) = lo_facade->read_document(
          iv_company_code        = '0001'
          iv_fiscal_year         = '2024'
          iv_accounting_document = '0000000001' ).

        append_line( EXPORTING iv_line = |HTTP 200 — read_document returned { lines( lt_items ) } row(s)| CHANGING ct_lines = lt_lines ).
        IF lines( lt_items ) > 0.
          READ TABLE lt_items INTO DATA(ls_first) INDEX 1.
          append_line( EXPORTING iv_line = |first row: { ls_first-company_code }/{ ls_first-fiscal_year }/{ ls_first-accounting_document }/{ ls_first-accounting_document_item }| CHANGING ct_lines = lt_lines ).
          append_line( EXPORTING iv_line = |  gl_account = { ls_first-gl_account } amount = { ls_first-amount_in_company_curr } { ls_first-company_currency }| CHANGING ct_lines = lt_lines ).
          append_line( EXPORTING iv_line = |  doc_type   = { ls_first-document_type } posting_date = { ls_first-posting_date }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context     : { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  http_status : { lx_api->mv_http_status }| CHANGING ct_lines = lt_lines ).
        IF lx_api->mv_body_excerpt IS NOT INITIAL.
          append_line( EXPORTING iv_line = |  body excerpt:| CHANGING ct_lines = lt_lines ).
          append_line( EXPORTING iv_line = lx_api->mv_body_excerpt CHANGING ct_lines = lt_lines ).
        ENDIF.
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev        : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).

  ENDMETHOD.


  METHOD metadata_smoke.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_ACCT_DOC_READ — $metadata probe ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_acct_doc_read( ).
        DATA(lv_xml)    = lo_facade->fetch_metadata( ).
        append_line( EXPORTING iv_line = |metadata fetched: { strlen( lv_xml ) } chars| CHANGING ct_lines = lt_lines ).

        FIND `Name="A_OperationalAcctgDocItemCubeType"` IN lv_xml MATCH OFFSET DATA(lv_start).
        IF sy-subrc <> 0.
          FIND `Name="A_OperationalAcctgDocItemCube"` IN lv_xml MATCH OFFSET lv_start.
        ENDIF.
        IF sy-subrc <> 0.
          append_line( EXPORTING iv_line = '[entity type not found in metadata — dumping first 800 chars]' CHANGING ct_lines = lt_lines ).
          append_line( EXPORTING iv_line = substring( val = lv_xml off = 0
                                                     len = COND #( WHEN strlen( lv_xml ) > 800 THEN 800 ELSE strlen( lv_xml ) ) )
                       CHANGING ct_lines = lt_lines ).
        ELSE.
          DATA(lv_remaining) = substring( val = lv_xml off = lv_start ).
          FIND `</EntityType>` IN lv_remaining MATCH OFFSET DATA(lv_end).
          IF sy-subrc = 0.
            DATA(lv_block) = substring( val = lv_remaining off = 0 len = lv_end ).
            append_line( EXPORTING iv_line = |EntityType block ({ strlen( lv_block ) } chars):| CHANGING ct_lines = lt_lines ).

            FIND ALL OCCURRENCES OF REGEX `Property Name="([^"]+)"`
                 IN lv_block RESULTS DATA(lt_matches).
            LOOP AT lt_matches INTO DATA(ls_match).
              DATA(ls_sub) = ls_match-submatches[ 1 ].
              DATA(lv_prop) = substring( val = lv_block off = ls_sub-offset len = ls_sub-length ).
              append_line( EXPORTING iv_line = |  { lv_prop }| CHANGING ct_lines = lt_lines ).
            ENDLOOP.
          ELSE.
            append_line( EXPORTING iv_line = '[</EntityType> close tag not found after start match]' CHANGING ct_lines = lt_lines ).
          ENDIF.
        ENDIF.

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context: { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        IF lx_api->mv_body_excerpt IS NOT INITIAL.
          append_line( EXPORTING iv_line = lx_api->mv_body_excerpt CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).

  ENDMETHOD.


  METHOD read_real_smoke.

    DATA(lt_lines) = VALUE string_table( ).
    append_line( EXPORTING iv_line = '=== /EACM/CL_API_ACCT_DOC_READ - real key probe ===' CHANGING ct_lines = lt_lines ).

    TRY.
        DATA(lo_facade) = NEW /eacm/cl_api_acct_doc_read( ).

        " Probe 1: S100/2025 — how many docs are there at all?
        append_line( EXPORTING iv_line = 'Probe 1: read_document S100/2025/10000005 (raw)' CHANGING ct_lines = lt_lines ).
        TRY.
            DATA(lt1) = lo_facade->read_document(
              iv_company_code        = 'S100'
              iv_fiscal_year         = '2025'
              iv_accounting_document = '10000005' ).
            append_line( EXPORTING iv_line = |  -> { lines( lt1 ) } row(s)| CHANGING ct_lines = lt_lines ).
          CATCH /eacm/cx_api_error INTO DATA(lx1).
            append_line( EXPORTING iv_line = |  -> ERROR: { lx1->mv_context }| CHANGING ct_lines = lt_lines ).
        ENDTRY.

        " Probe 2: padded with leading zeros (BELNR = CHAR(10))
        append_line( EXPORTING iv_line = 'Probe 2: read_document S100/2025/0010000005 (padded)' CHANGING ct_lines = lt_lines ).
        TRY.
            DATA(lt2) = lo_facade->read_document(
              iv_company_code        = 'S100'
              iv_fiscal_year         = '2025'
              iv_accounting_document = '0010000005' ).
            append_line( EXPORTING iv_line = |  -> { lines( lt2 ) } row(s)| CHANGING ct_lines = lt_lines ).
            IF lines( lt2 ) > 0.
              LOOP AT lt2 INTO DATA(ls_lt2).
                append_line( EXPORTING iv_line = |     item { ls_lt2-accounting_document_item } GL { ls_lt2-gl_account } { ls_lt2-debit_credit_code } { ls_lt2-amount_in_company_curr } { ls_lt2-company_currency }| CHANGING ct_lines = lt_lines ).
              ENDLOOP.
            ENDIF.
          CATCH /eacm/cx_api_error INTO DATA(lx2).
            append_line( EXPORTING iv_line = |  -> ERROR: { lx2->mv_context }| CHANGING ct_lines = lt_lines ).
        ENDTRY.

        " Probe 3: read_by_key with SAP-padded values (000001) — should now work after normalization
        append_line( EXPORTING iv_line = 'Probe 3: read_by_key S100/2025/0010000005/000001 (SAP-padded, normalized internally)' CHANGING ct_lines = lt_lines ).
        DATA(ls_item) = lo_facade->read_by_key(
          iv_company_code             = 'S100'
          iv_fiscal_year              = '2025'
          iv_accounting_document      = '0010000005'
          iv_accounting_document_item = '000001' ).

        append_line( EXPORTING iv_line = 'HTTP 200 - read_by_key returned 1 row' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  Key: { ls_item-company_code }/{ ls_item-fiscal_year }/{ ls_item-accounting_document }/{ ls_item-accounting_document_item }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  GL Account: { ls_item-gl_account }  D/C: { ls_item-debit_credit_code }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  Amount (CoCd): { ls_item-amount_in_company_curr } { ls_item-company_currency }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  Amount (Txn):  { ls_item-amount_in_trans_currency } { ls_item-transaction_currency }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  DocType: { ls_item-document_type }  Posting: { ls_item-posting_date }  DocDate: { ls_item-document_date }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  CostCenter: { ls_item-cost_center }  ProfitCenter: { ls_item-profit_center }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  Assignment: { ls_item-assignment_reference }  Text: { ls_item-document_item_text }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  DocRef: { ls_item-document_reference_id }  Clearing: { ls_item-clearing_document } @ { ls_item-clearing_date }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  CreatedBy: { ls_item-accounting_doc_created_by }  CreatedOn: { ls_item-creation_date }| CHANGING ct_lines = lt_lines ).

      CATCH /eacm/cx_api_error INTO DATA(lx_api).
        append_line( EXPORTING iv_line = '/EACM/CX_API_ERROR caught:' CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  context     : { lx_api->mv_context }| CHANGING ct_lines = lt_lines ).
        append_line( EXPORTING iv_line = |  http_status : { lx_api->mv_http_status }| CHANGING ct_lines = lt_lines ).
        IF lx_api->mv_body_excerpt IS NOT INITIAL.
          append_line( EXPORTING iv_line = '  body excerpt:' CHANGING ct_lines = lt_lines ).
          append_line( EXPORTING iv_line = lx_api->mv_body_excerpt CHANGING ct_lines = lt_lines ).
        ENDIF.
        IF lx_api->previous IS BOUND.
          append_line( EXPORTING iv_line = |  prev        : { lx_api->previous->get_text( ) }| CHANGING ct_lines = lt_lines ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_other).
        append_line( EXPORTING iv_line = |UNEXPECTED: { lx_other->get_text( ) }| CHANGING ct_lines = lt_lines ).
    ENDTRY.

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
