"! <p class="shorttext">Smoke - JE Bulk Create + Clear (ZHL, no posting)</p>
"! Connectivity smoke for the async bulk services of GC_COMM_SCEN_JE_POST.
"! INTENTIONALLY does NOT create or clear anything - see the sync smoke for
"! the rationale. Proves destination resolution for both bulk services.
CLASS /eacm/cl_api_je_bulk_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

protected section.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CONSTANTS:
      mc_service_bulk  TYPE if_com_management=>ty_cscn_outb_srv_id
        VALUE '/EACM/OBSV_JE_POST_BULK_SPRX',
      mc_service_clear TYPE if_com_management=>ty_cscn_outb_srv_id
        VALUE '/EACM/OBSV_JE_CLEAR_BULK_SPRX'.

    "! SOAP destination for the bulk creation service resolves.
    "! @testing GENERAL
    METHODS t01_bulk_dest_resolves   FOR TESTING.
    "! SOAP destination for the bulk clearing service resolves.
    "! @testing GENERAL
    METHODS t02_clear_dest_resolves  FOR TESTING.
    "! Facade constructors work (read config, no call made).
    "! @testing GENERAL
    METHODS t03_facades_instantiate  FOR TESTING.

    METHODS resolve_service
      IMPORTING iv_service TYPE if_com_management=>ty_cscn_outb_srv_id.
    METHODS full_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_JE_BULK_SMOKE IMPLEMENTATION.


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


  METHOD resolve_service.
    TRY.
        DATA(lv_scen) = /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_JE_POST' ).
        DATA(lo_dest) = cl_soap_destination_provider=>create_by_comm_arrangement(
          comm_scenario = CONV #( lv_scen )
          service_id    = iv_service ).
        cl_abap_unit_assert=>assert_bound(
          act = lo_dest
          msg = |SOAP destination for { iv_service } not bound| ).
      CATCH cx_root INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |Destination resolution failed for { iv_service }:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t01_bulk_dest_resolves.
    resolve_service( mc_service_bulk ).
  ENDMETHOD.


  METHOD t02_clear_dest_resolves.
    resolve_service( mc_service_clear ).
  ENDMETHOD.


  METHOD t03_facades_instantiate.
    TRY.
        NEW /eacm/cl_api_je_post_bulk( ).
        NEW /eacm/cl_api_je_clear_bulk( ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |JE bulk facade constructor failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
