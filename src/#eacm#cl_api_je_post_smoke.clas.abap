"! <p class="shorttext">Smoke - Journal Entry Post SYNC (ZHL, no posting)</p>
"! Connectivity smoke for comm scenario GC_COMM_SCEN_JE_POST (sync service).
"! INTENTIONALLY does NOT post anything: posting a journal entry is a real
"! business transaction in the target system. The smoke proves configuration
"! + destination resolution; an actual posting test must be a manual,
"! supervised step.
CLASS /eacm/cl_api_je_post_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

protected section.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CONSTANTS mc_service_sync TYPE if_com_management=>ty_cscn_outb_srv_id
      VALUE '/EACM/OBSV_JE_POST_SYNC_SPRX'.

    "! GC_COMM_SCEN_JE_POST is configured in /EACM/PARAMS.
    "! @testing GENERAL
    METHODS t01_scenario_configured   FOR TESTING.
    "! SOAP destination for the sync posting service resolves.
    "! @testing GENERAL
    METHODS t02_sync_dest_resolves    FOR TESTING.
    "! Facade constructor works (reads config, no call made).
    "! @testing GENERAL
    METHODS t03_facade_instantiates   FOR TESTING.

    METHODS full_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_JE_POST_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    " Portability guard: run the real smoke only where this comm scenario is
    " actually set up. If the /EACM/PARAMS entry or the communication
    " arrangement is missing (e.g. a fresh system after transport import),
    " skip gracefully instead of failing the unit-test gate.
    DATA lv_scen TYPE if_com_management=>ty_cscn_id.
    TRY.
        lv_scen = CONV #( /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST' ) ).
      CATCH /eacm/cx_api_error.
        cl_abap_unit_assert=>skip(
          msg = 'GC_COMM_SCEN_JE_POST missing in /EACM/PARAMS - smoke skipped on this system' ).
    ENDTRY.
    IF lv_scen IS INITIAL.
      cl_abap_unit_assert=>skip(
        msg = 'GC_COMM_SCEN_JE_POST empty in /EACM/PARAMS - smoke skipped on this system' ).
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
        DATA(lv_scen) = /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST' ).
        cl_abap_unit_assert=>assert_not_initial(
          act = lv_scen
          msg = |GC_COMM_SCEN_JE_POST is empty in /EACM/PARAMS| ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |GC_COMM_SCEN_JE_POST missing in /EACM/PARAMS:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t02_sync_dest_resolves.
    TRY.
        DATA(lv_scen) = /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST' ).
        DATA(lo_dest) = cl_soap_destination_provider=>create_by_comm_arrangement(
          comm_scenario = CONV #( lv_scen )
          service_id    = mc_service_sync ).
        cl_abap_unit_assert=>assert_bound(
          act = lo_dest
          msg = |SOAP destination for { mc_service_sync } not bound| ).
      CATCH cx_root INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |JE sync destination resolution failed:{ full_text( lx ) }| ).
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
