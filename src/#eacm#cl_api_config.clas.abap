CLASS /eacm/cl_api_config DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    CLASS-METHODS value_of
      IMPORTING
        iv_parameter_id TYPE /eacm/params-parameter_id
      RETURNING
        VALUE(rv_value) TYPE /eacm/params-value
      RAISING
        /eacm/cx_api_error.

    "! Like value_of, but tolerant: returns the first non-empty of iv_primary /
    "! iv_fallback, else iv_default. A missing row is not an error. This is what lets
    "! parameters be renamed and new ones introduced without reseeding every system first.
    CLASS-METHODS value_or
      IMPORTING
        iv_primary      TYPE /eacm/params-parameter_id
        iv_fallback     TYPE /eacm/params-parameter_id OPTIONAL
        iv_default      TYPE /eacm/params-value        OPTIONAL
      RETURNING
        VALUE(rv_value) TYPE /eacm/params-value.

    CLASS-METHODS clear_buffer.

protected section.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_buffer_line,
        parameter_id TYPE /eacm/params-parameter_id,
        value        TYPE /eacm/params-value,
      END OF ty_buffer_line,
      tt_buffer TYPE HASHED TABLE OF ty_buffer_line WITH UNIQUE KEY parameter_id.

    CLASS-DATA st_buffer TYPE tt_buffer.

ENDCLASS.



CLASS /EACM/CL_API_CONFIG IMPLEMENTATION.


  METHOD value_of.

    ASSIGN st_buffer[ parameter_id = iv_parameter_id ] TO FIELD-SYMBOL(<ls_cached>).
    IF sy-subrc = 0.
      rv_value = <ls_cached>-value.
      RETURN.
    ENDIF.

    SELECT SINGLE value
      FROM /eacm/params
      WHERE parameter_id = @iv_parameter_id
      INTO @rv_value.

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Configuration parameter '{ iv_parameter_id }' not found in /EACM/PARAMS|.
    ENDIF.

    INSERT VALUE #( parameter_id = iv_parameter_id
                    value        = rv_value )
           INTO TABLE st_buffer.

  ENDMETHOD.


  METHOD value_or.

    TRY.
        rv_value = value_of( iv_primary ).
      CATCH /eacm/cx_api_error.
        CLEAR rv_value.
    ENDTRY.

    IF rv_value IS INITIAL AND iv_fallback IS NOT INITIAL.
      TRY.
          rv_value = value_of( iv_fallback ).
        CATCH /eacm/cx_api_error.
          CLEAR rv_value.
      ENDTRY.
    ENDIF.

    IF rv_value IS INITIAL.
      rv_value = iv_default.
    ENDIF.

  ENDMETHOD.


  METHOD clear_buffer.
    CLEAR st_buffer.
  ENDMETHOD.
ENDCLASS.
