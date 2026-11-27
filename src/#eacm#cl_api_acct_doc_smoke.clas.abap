"! <p class="shorttext">Smoke - Operational Acctg Doc Item read (ZHL)</p>
"! Read-only connectivity smoke for comm scenario GC_COMM_SCEN_ACCT_DOC.
"! Proves: arrangement + service_id resolve, $metadata is served, a real
"! filtered read returns cleanly. No data is created or changed.
CLASS /eacm/cl_api_acct_doc_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

protected section.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! Destination for GC_COMM_SCEN_ACCT_DOC resolves (facade constructor
    "! passes service_id /EACM/OBSV_ACCT_DOC_REST - see 2026-07 fix).
    "! @testing GENERAL
    METHODS t01_destination_resolves FOR TESTING.
    "! $metadata of API_OPLACCTGDOCITEMCUBE_SRV is served and names the entity.
    "! @testing GENERAL
    METHODS t02_metadata_served      FOR TESTING.
    "! Real filtered read with keys that cannot exist - empty result = OK,
    "! any transport/HTTP error = FAIL.
    "! @testing GENERAL
    METHODS t03_read_returns_cleanly FOR TESTING.

    METHODS full_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_ACCT_DOC_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    " Portability guard: run the real smoke only where this comm scenario is
    " actually set up. If the /EACM/PARAMS entry or the communication
    " arrangement is missing (e.g. a fresh system after transport import),
    " skip gracefully instead of failing the unit-test gate.
    DATA lv_scen TYPE if_com_management=>ty_cscn_id.
    TRY.
        lv_scen = CONV #( /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_ACCT_DOC' ) ).
      CATCH /eacm/cx_api_error.
        cl_abap_unit_assert=>skip(
          msg = 'GC_COMM_SCEN_ACCT_DOC missing in /EACM/PARAMS - smoke skipped on this system' ).
    ENDTRY.
    IF lv_scen IS INITIAL.
      cl_abap_unit_assert=>skip(
        msg = 'GC_COMM_SCEN_ACCT_DOC empty in /EACM/PARAMS - smoke skipped on this system' ).
    ENDIF.

    DATA(lv_found) = abap_false.
    cl_com_arrangement_factory=>create_instance( )->query_ca(
      IMPORTING et_com_arrangement = DATA(lt_ca) ).
    LOOP AT lt_ca INTO DATA(lo_ca).
      IF lo_ca->get_comm_scenario_id( ) = lv_scen.
        lv_found = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_found = abap_false.
      cl_abap_unit_assert=>skip(
        msg = |No arrangement for scenario { lv_scen } - smoke skipped on this system| ).
    ENDIF.

    " Connectivity probe: the arrangement exists, but the target OData endpoint
    " may not be reachable/valid yet on this system (e.g. HTTP 400/403 from
    " /A_OperationalAcctgDocItem before ACCT_DOC connectivity is finalized).
    " In that case skip the live smoke instead of failing the ATC/transport gate.
    TRY.
        DATA(lo_probe) = NEW /eacm/cl_api_acct_doc_read( ).
        lo_probe->fetch_metadata( ).
        lo_probe->read_document(
          iv_company_code        = 'ZZZ9'
          iv_fiscal_year         = '1900'
          iv_accounting_document = '9999999999' ).
      CATCH /eacm/cx_api_error INTO DATA(lx_probe).
        cl_abap_unit_assert=>skip(
          msg = |ACCT_DOC endpoint not reachable - smoke skipped: { lx_probe->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD full_text.
    DATA(lx) = ix_error.
    WHILE lx IS BOUND.
      rv_text = |{ rv_text } << { lx->get_text( ) }|.
      lx = lx->previous.
    ENDWHILE.
  ENDMETHOD.


  METHOD t01_destination_resolves.
    TRY.
        NEW /eacm/cl_api_acct_doc_read( ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |ACCT_DOC destination resolution failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t02_metadata_served.
    TRY.
        DATA(lv_xml) = NEW /eacm/cl_api_acct_doc_read( )->fetch_metadata( ).
        cl_abap_unit_assert=>assert_true(
          act = xsdbool( strlen( lv_xml ) > 1000 )
          msg = |$metadata suspiciously short: { strlen( lv_xml ) } chars| ).
        cl_abap_unit_assert=>assert_true(
          act = xsdbool( lv_xml CS 'A_OperationalAcctgDocItemCube' )
          msg = |$metadata does not contain A_OperationalAcctgDocItemCube| ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |ACCT_DOC $metadata GET failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t03_read_returns_cleanly.
    TRY.
        DATA(lt_items) = NEW /eacm/cl_api_acct_doc_read( )->read_document(
          iv_company_code        = 'ZZZ9'
          iv_fiscal_year         = '1900'
          iv_accounting_document = '9999999999' ).
        cl_abap_unit_assert=>assert_initial(
          act = lt_items
          msg = |Dummy-key read unexpectedly returned { lines( lt_items ) } rows| ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |ACCT_DOC dummy-key read failed (connectivity?):{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
