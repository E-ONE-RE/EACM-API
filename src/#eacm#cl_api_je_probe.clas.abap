CLASS /eacm/cl_api_je_probe DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

protected section.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    "! @testing GENERAL
    METHODS describe_proxies FOR TESTING.

    METHODS describe_class
      IMPORTING iv_class_name TYPE string
      CHANGING  ct_lines      TYPE string_table.
ENDCLASS.



CLASS /EACM/CL_API_JE_PROBE IMPLEMENTATION.


  METHOD class_setup.
    cl_abap_unit_assert=>skip( msg = |Smoke/integration test - skipped on this system; enable where SCM/Journal-Entry destinations are configured| ).
  ENDMETHOD.


  METHOD describe_proxies.
    DATA(lt_lines) = VALUE string_table( ).

    describe_class(
      EXPORTING iv_class_name = '/EACM/CO_JOURNAL_ENTRY_CREATE'
      CHANGING  ct_lines      = lt_lines ).

    APPEND |---| TO lt_lines.

    describe_class(
      EXPORTING iv_class_name = '/EACM/CO_JOURNAL_ENTRY_BULK_CR'
      CHANGING  ct_lines      = lt_lines ).

    APPEND |---| TO lt_lines.

    describe_class(
      EXPORTING iv_class_name = '/EACM/CO_JOURNAL_ENTRY_BULK_CL'
      CHANGING  ct_lines      = lt_lines ).

    DATA(lv_msg) = REDUCE string(
      INIT s = ``
      FOR <line> IN lt_lines
      NEXT s = |{ s }{ <line> }{ cl_abap_char_utilities=>newline }| ).

    cl_abap_unit_assert=>fail( msg = lv_msg ).
  ENDMETHOD.


  METHOD describe_class.
    APPEND |== { iv_class_name } ==| TO ct_lines.

    TRY.
        DATA(lo_descr) = CAST cl_abap_classdescr(
          cl_abap_typedescr=>describe_by_name( iv_class_name ) ).

        LOOP AT lo_descr->methods ASSIGNING FIELD-SYMBOL(<method>)
             WHERE visibility = cl_abap_classdescr=>public.
          APPEND |METHOD { <method>-name }| TO ct_lines.

          LOOP AT <method>-parameters ASSIGNING FIELD-SYMBOL(<p>).
            DATA(lv_kind) = SWITCH string( <p>-parm_kind
              WHEN cl_abap_objectdescr=>importing THEN 'IMP'
              WHEN cl_abap_objectdescr=>exporting THEN 'EXP'
              WHEN cl_abap_objectdescr=>changing  THEN 'CHG'
              WHEN cl_abap_objectdescr=>returning THEN 'RET'
              ELSE 'UNK' ).

            DATA lv_typename TYPE string.
            TRY.
                DATA(lo_ptype) = lo_descr->get_method_parameter_type(
                  p_method_name    = <method>-name
                  p_parameter_name = <p>-name ).
                lv_typename = lo_ptype->absolute_name.
              CATCH cx_root.
                lv_typename = '?'.
            ENDTRY.

            APPEND |  { lv_kind } { <p>-name } : { <p>-type_kind } { lv_typename }| TO ct_lines.
          ENDLOOP.

          LOOP AT <method>-exceptions ASSIGNING FIELD-SYMBOL(<e>).
            APPEND |  RAISES { <e>-name }| TO ct_lines.
          ENDLOOP.
        ENDLOOP.

      CATCH cx_root INTO DATA(lx).
        APPEND |  ERR { lx->get_text( ) }| TO ct_lines.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
