"! <p class="shorttext">Upsert default rows into /EACM/PARAMS</p>
"! F9 to (re)apply the parameter list. Idempotent — uses MODIFY so existing rows
"! are overwritten with the values declared here.
"!
"! Add a row by extending mc_seed below and re-running this class.
CLASS /eacm/cl_api_params_setup DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

protected section.
  PRIVATE SECTION.

    TYPES tt_params TYPE STANDARD TABLE OF /eacm/params WITH EMPTY KEY.

    CLASS-METHODS seed
      RETURNING VALUE(rt_seed) TYPE tt_params.

ENDCLASS.



CLASS /EACM/CL_API_PARAMS_SETUP IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    DATA(lt_seed) = seed( ).

    MODIFY /eacm/params FROM TABLE @lt_seed.
    COMMIT WORK AND WAIT.

    /eacm/cl_api_config=>clear_buffer( ).

    out->write( |Upserted { lines( lt_seed ) } row(s) into /EACM/PARAMS:| ).
    LOOP AT lt_seed INTO DATA(ls_row).
      out->write( |  { ls_row-parameter_id } = { ls_row-value } ({ ls_row-description })| ).
    ENDLOOP.

  ENDMETHOD.


  METHOD seed.

    rt_seed = VALUE #(
      ( parameter_id = 'GC_COMM_SCEN_BP'
        value        = '/EACM/CSCEN_BUSINESS_PARTNER'
        description  = 'Comm scenario for BP read API' )
      " Legacy key, kept seeded during the transition; the code reads it only as a
      " fallback and it can be dropped once every system runs the renamed key.
      ( parameter_id = 'GC_COMM_SCEN_JE_POST'
        value        = '/EACM/CSCEN_FINANCE_POSTING'
        description  = 'DEPRECATED - use GC_COMM_SCEN_JE_POST_SOAP' )
      ( parameter_id = 'GC_COMM_SCEN_JE_POST_SOAP'
        value        = '/EACM/CSCEN_FINANCE_POSTING'
        description  = 'Comm scenario for JE Post via SOAP (sync + async + clearing)' )
      ( parameter_id = 'GC_COMM_SCEN_ACCT_DOC'
        value        = '/EACM/CSCEN_ACCT_DOC'
        description  = 'Comm scenario for Operational Acctg Doc Item read' )
      ( parameter_id = 'GC_API_LOG_ENABLED'
        value        = 'X'
        description  = 'Diagnostic logging on/off (X = on)' )
      ( parameter_id = 'GC_JE_POST_MODE'
        value        = 'SOAP'
        description  = 'JE Post mode: SOAP (diretto) o CPI/REST (via iFlow)' )
      ( parameter_id = 'GC_COMM_SCEN_JE_POST_REST'
        value        = '/EACM/CSCN_JE_POST_REST'
        description  = 'Comm scenario JE Post via CPI (HTTP/REST)' )
      " Outbound service IDs are configuration too, so SOAP <-> CPI needs no transport.
      ( parameter_id = 'GC_OBSV_JE_POST_SOAP'
        value        = '/EACM/OBSV_JE_POST_SYNC_SPRX'
        description  = 'Outbound service - JE Post sync via SOAP' )
      ( parameter_id = 'GC_OBSV_JE_POST_REST'
        value        = '/EACM/OBSV_JE_POST_SYNC_REST'
        description  = 'Outbound service - JE Post sync via CPI/REST' )
      ( parameter_id = 'GC_OBSV_JE_POST_BULK'
        value        = '/EACM/OBSV_JE_POST_BULK_SPRX'
        description  = 'Outbound service - JE Post bulk (async)' )
      ( parameter_id = 'GC_OBSV_JE_CLEAR_BULK'
        value        = '/EACM/OBSV_JE_CLEAR_BULK_SPRX'
        description  = 'Outbound service - JE Clearing bulk (async)' )
      ( parameter_id = 'GC_CFIN_ORIG_REF_LOGSYS'
        value        = ''
        description  = 'CFIN logsys OriginalReferenceDocument (vuoto=ometti)' ) ).

  ENDMETHOD.
ENDCLASS.
