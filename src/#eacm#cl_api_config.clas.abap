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

    CLASS-METHODS clear_buffer.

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


  METHOD clear_buffer.
    CLEAR st_buffer.
  ENDMETHOD.
ENDCLASS.
