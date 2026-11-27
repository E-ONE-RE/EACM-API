"! <p class="shorttext">eACM API - diagnostic logger</p>
"! Buffers log entries in memory. Persistence is opt-in via flush( ) — the
"! caller must invoke it from a non-restricted context (i.e. NOT from inside
"! a RAP behavior implementation), otherwise INSERT raises
"! BEHAVIOR_ILLEGAL_STATEMENT.
"!
"! Rationale: write( ) used to do an immediate INSERT + COMMIT WORK. When a
"! facade (e.g. /EACM/CL_API_JE_POST_SYNC) is called from a RAP action
"! handler, the BO contract for the calling entity forbids INSERT/COMMIT
"! anywhere in the call chain. Buffering decouples logging from the
"! transactional state of the caller.
CLASS /eacm/cl_api_log DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS mc_param_log_enabled TYPE /eacm/params-parameter_id VALUE 'GC_API_LOG_ENABLED'.

    METHODS constructor
      IMPORTING
        iv_api_name TYPE csequence.

    "! Appends one entry to the in-memory buffer. No DB write. Safe to call
    "! from any context, including RAP behavior implementations.
    METHODS write
      IMPORTING
        iv_step TYPE csequence
        iv_info TYPE csequence OPTIONAL
        iv_full TYPE csequence OPTIONAL.

    "! Persists the buffered entries to /EACM/API_LOG and clears the buffer.
    "! MUST NOT be called from inside a RAP behavior implementation —
    "! INSERT and COMMIT WORK are forbidden there (BEHAVIOR_ILLEGAL_STATEMENT).
    "! Typical caller: classrun, batch job, or HTTP handler after the RAP
    "! transaction has been saved/closed.
    CLASS-METHODS flush.

    "! Drops everything in the buffer without persisting. For cleanup paths
    "! where the caller deliberately discards diagnostic state.
    CLASS-METHODS discard.

    "! How many entries are currently buffered (across all logger instances
    "! in the current session/work process).
    CLASS-METHODS buffer_size
      RETURNING VALUE(rv_count) TYPE i.

protected section.
  PRIVATE SECTION.

    DATA mv_api_name TYPE /eacm/api_log-api_name.
    DATA mv_enabled  TYPE abap_bool.

    CLASS-DATA gt_buffer TYPE STANDARD TABLE OF /eacm/api_log WITH EMPTY KEY.

    METHODS resolve_enabled
      RETURNING VALUE(rv_enabled) TYPE abap_bool.

ENDCLASS.



CLASS /EACM/CL_API_LOG IMPLEMENTATION.


  METHOD constructor.
    mv_api_name = iv_api_name.
    mv_enabled  = resolve_enabled( ).
  ENDMETHOD.


  METHOD write.

    IF mv_enabled = abap_false.
      RETURN.
    ENDIF.

    DATA ls_log TYPE /eacm/api_log.

    TRY.
        ls_log-uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.

    ls_log-api_name  = mv_api_name.
    ls_log-step      = iv_step.
    ls_log-info      = iv_info.
    ls_log-full_text = iv_full.
    GET TIME STAMP FIELD ls_log-log_timestamp.

    " Buffer only — no DB write here. flush( ) does the actual INSERT.
    APPEND ls_log TO gt_buffer.

  ENDMETHOD.


  METHOD flush.

    IF gt_buffer IS INITIAL.
      RETURN.
    ENDIF.

    INSERT /eacm/api_log FROM TABLE @gt_buffer.
    COMMIT WORK AND WAIT.

    CLEAR gt_buffer.

  ENDMETHOD.


  METHOD discard.
    CLEAR gt_buffer.
  ENDMETHOD.


  METHOD buffer_size.
    rv_count = lines( gt_buffer ).
  ENDMETHOD.


  METHOD resolve_enabled.

    TRY.
        DATA(lv_value) = /eacm/cl_api_config=>value_of( mc_param_log_enabled ).
        rv_enabled = COND #( WHEN lv_value = 'X' THEN abap_true ELSE abap_false ).
      CATCH /eacm/cx_api_error.
        rv_enabled = abap_false.
    ENDTRY.

  ENDMETHOD.
ENDCLASS.
