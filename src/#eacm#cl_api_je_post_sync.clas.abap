CLASS /eacm/cl_api_je_post_sync DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_request  TYPE /eacm/journal_entry_bulk_creat.
    TYPES ty_response TYPE /eacm/journal_entry_bulk_crea1.

    METHODS constructor
      RAISING /eacm/cx_api_error.

    METHODS post_sync
      IMPORTING is_request         TYPE ty_request
      RETURNING VALUE(rs_response) TYPE ty_response
      RAISING   /eacm/cx_api_error.

  PRIVATE SECTION.

    CONSTANTS mc_param_scenario TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_JE_POST'.
    CONSTANTS mc_service_id     TYPE if_com_management=>ty_cscn_outb_srv_id VALUE '/EACM/OBSV_JE_POST_SYNC_SPRX'.
    CONSTANTS mc_api_name       TYPE /eacm/api_log-api_name VALUE 'JE_POST_SYNC'.

    DATA mv_comm_scenario TYPE if_com_management=>ty_cscn_id.
    DATA mo_log           TYPE REF TO /eacm/cl_api_log.

    METHODS resolve_destination
      RETURNING VALUE(ro_destination) TYPE REF TO if_proxy_destination
      RAISING   /eacm/cx_api_error.

ENDCLASS.



CLASS /EACM/CL_API_JE_POST_SYNC IMPLEMENTATION.


  METHOD constructor.
    mv_comm_scenario = /eacm/cl_api_config=>value_of( mc_param_scenario ).
    mo_log = NEW /eacm/cl_api_log( iv_api_name = mc_api_name ).
  ENDMETHOD.


  METHOD post_sync.

    mo_log->write( iv_step = 'POST_SYNC' iv_info = 'started' ).

    DATA(lo_destination) = resolve_destination( ).

    TRY.
        DATA(lo_proxy) = NEW /eacm/co_journal_entry_create( destination = lo_destination ).


        lo_proxy->journal_entry_create_request_c(
          EXPORTING input  = is_request
          IMPORTING output = rs_response ).

      CATCH cx_ai_system_fault INTO DATA(lx_sys).
        mo_log->write(
          iv_step = 'POST_SYNC'
          iv_info = 'cx_ai_system_fault'
          iv_full = lx_sys->get_text( ) ).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_sys
            iv_context = |JE_POST_SYNC: SOAP system fault - { lx_sys->get_text( ) }|.

      CATCH cx_ai_application_fault INTO DATA(lx_app).
        mo_log->write(
          iv_step = 'POST_SYNC'
          iv_info = 'cx_ai_application_fault'
          iv_full = lx_app->get_text( ) ).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_app
            iv_context = |JE_POST_SYNC: SOAP application fault - { lx_app->get_text( ) }|.
    ENDTRY.

    mo_log->write( iv_step = 'POST_SYNC' iv_info = 'completed' ).

  ENDMETHOD.


  METHOD resolve_destination.
    TRY.
        ro_destination = cl_soap_destination_provider=>create_by_comm_arrangement(
          comm_scenario = mv_comm_scenario
          service_id    = mc_service_id ).
      CATCH cx_soap_destination_error INTO DATA(lx_dest).
        mo_log->write(
          iv_step = 'POST_SYNC'
          iv_info = 'destination error'
          iv_full = lx_dest->get_text( ) ).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_dest
            iv_context = |JE_POST_SYNC: cannot resolve comm arrangement '{ mv_comm_scenario }' - { lx_dest->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
