"! <p class="shorttext">Smoke - Journal Entry Post via CPI/REST (no posting)</p>
"! Connectivity smoke for comm scenario GC_COMM_SCEN_JE_POST_REST (HTTP -> CPI iFlow).
"! INTENTIONALLY does NOT post anything: a real post creates an accounting document
"! in the target system. The smoke proves configuration + OAuth2 HTTP destination
"! resolution; an actual post round-trip must be a manual, supervised step.
CLASS /eacm/cl_api_je_post_cpi_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CONSTANTS mc_service_rest TYPE if_com_management=>ty_cscn_outb_srv_id
      VALUE '/EACM/OBSV_JE_POST_SYNC_REST'.

    "! GC_COMM_SCEN_JE_POST_REST is configured in /EACM/PARAMS.
    "! @testing GENERAL
    METHODS t01_scenario_configured FOR TESTING.
    "! OAuth2 HTTP destination for the CPI outbound service resolves.
    "! @testing GENERAL
    METHODS t02_http_dest_resolves  FOR TESTING.
    "! Facade constructor works (reads config, no call made).
    "! @testing GENERAL
    METHODS t03_facade_instantiates FOR TESTING.

    METHODS full_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_JE_POST_CPI_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    " Portability guard: run the real smoke only where the REST/CPI scenario is
    " actually set up. On a system without the EACM_CPI communication arrangement
    " (e.g. before the CPI OAuth config exists), skip gracefully instead of
    " failing the unit-test / ATC gate.
    DATA lv_scen TYPE if_com_management=>ty_cscn_id.
    TRY.
        lv_scen = CONV #( /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST_REST' ) ).
      CATCH /eacm/cx_api_error.
        cl_abap_unit_assert=>skip(
          msg = 'GC_COMM_SCEN_JE_POST_REST missing in /EACM/PARAMS - smoke skipped on this system' ).
    ENDTRY.
    IF lv_scen IS INITIAL.
      cl_abap_unit_assert=>skip(
        msg = 'GC_COMM_SCEN_JE_POST_REST empty in /EACM/PARAMS - smoke skipped on this system' ).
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
        msg = |No arrangement for scenario { lv_scen } (CPI not configured yet) - smoke skipped| ).
    ENDIF.
  ENDMETHOD.


  METHOD full_text.
    DATA(lx) = ix_error.
    WHILE lx IS BOUND.
      rv_text = |{ rv_text } << { lx->get_text( ) }|.
      lx = lx->previous.
    ENDWHILE.
  ENDMETHOD.


  METHOD t01_scenario_configured.
    TRY.
        DATA(lv_scen) = /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST_REST' ).
        cl_abap_unit_assert=>assert_not_initial(
          act = lv_scen
          msg = |GC_COMM_SCEN_JE_POST_REST is empty in /EACM/PARAMS| ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |GC_COMM_SCEN_JE_POST_REST missing in /EACM/PARAMS:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t02_http_dest_resolves.
    TRY.
        DATA(lv_scen) = /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST_REST' ).
        DATA(lo_dest) = cl_http_destination_provider=>create_by_comm_arrangement(
          comm_scenario = CONV #( lv_scen )
          service_id    = mc_service_rest ).
        cl_abap_unit_assert=>assert_bound(
          act = lo_dest
          msg = |HTTP destination for { mc_service_rest } not bound| ).
      CATCH cx_root INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |JE REST/CPI destination resolution failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t03_facade_instantiates.
    TRY.
        NEW /eacm/cl_api_je_post_sync( ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |JE_POST_SYNC facade constructor failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
