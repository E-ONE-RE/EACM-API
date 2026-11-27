"! <p class="shorttext">Smoke - Business Partner read (ZHL)</p>
"! Read-only connectivity smoke for comm scenario GC_COMM_SCEN_BP.
"! Proves: arrangement resolves + HTTP/auth works + OData responds.
"! No data is created or changed in the target system.
CLASS /eacm/cl_api_bp_smoke DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! Destination for GC_COMM_SCEN_BP resolves (facade constructor).
    "! @testing GENERAL
    METHODS t01_destination_resolves FOR TESTING.
    "! Real OData GET with $top=1 - any row count proves the channel.
    "! @testing GENERAL
    METHODS t02_read_by_filter_top1  FOR TESTING.

    METHODS full_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.



CLASS /EACM/CL_API_BP_SMOKE IMPLEMENTATION.


  METHOD class_setup.
    " Portability guard: run the real smoke only where this comm scenario is
    " actually set up. If the /EACM/PARAMS entry or the communication
    " arrangement is missing (e.g. a fresh system after transport import),
    " skip gracefully instead of failing the unit-test gate.
    DATA lv_scen TYPE if_com_management=>ty_cscn_id.
    TRY.
        lv_scen = CONV #( /eacm/cl_api_config=>value_of( 'GC_COMM_SCEN_BP' ) ).
      CATCH /eacm/cx_api_error.
        cl_abap_unit_assert=>skip(
          msg = 'GC_COMM_SCEN_BP missing in /EACM/PARAMS - smoke skipped on this system' ).
    ENDTRY.
    IF lv_scen IS INITIAL.
      cl_abap_unit_assert=>skip(
        msg = 'GC_COMM_SCEN_BP empty in /EACM/PARAMS - smoke skipped on this system' ).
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


  METHOD t01_destination_resolves.
    TRY.
        NEW /eacm/cl_api_business_partner( ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |BP destination resolution failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD t02_read_by_filter_top1.
    TRY.
        DATA(lo_bp) = NEW /eacm/cl_api_business_partner( ).
        DATA(lt_result) = lo_bp->read_by_filter( VALUE #( top = 1 ) ).
        " 0 or 1 rows are both fine - the HTTP roundtrip is what we test.
        cl_abap_unit_assert=>assert_true(
          act = xsdbool( lines( lt_result ) <= 1 )
          msg = |Unexpected result set size { lines( lt_result ) }| ).
      CATCH /eacm/cx_api_error INTO DATA(lx).
        cl_abap_unit_assert=>fail(
          msg = |BP read_by_filter($top=1) failed:{ full_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
