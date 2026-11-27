CLASS /eacm/cx_api_error DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_t100_dyn_msg.
    INTERFACES if_t100_message.

    CONSTANTS:
      BEGIN OF mc_unspecified,
        msgid TYPE symsgid VALUE '/EACM/API',
        msgno TYPE symsgno VALUE '000',
        attr1 TYPE scx_attrname VALUE 'MV_CONTEXT',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mc_unspecified.

    DATA mv_context  TYPE string READ-ONLY.
    DATA mv_http_status TYPE i  READ-ONLY.
    DATA mv_body_excerpt TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        textid         LIKE if_t100_message=>t100key OPTIONAL
        previous       LIKE previous OPTIONAL
        iv_context     TYPE string OPTIONAL
        iv_http_status TYPE i OPTIONAL
        iv_body_excerpt TYPE string OPTIONAL.

protected section.
private section.
ENDCLASS.



CLASS /EACM/CX_API_ERROR IMPLEMENTATION.


  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).
    CLEAR me->textid.
    IF textid IS INITIAL.
      if_t100_message~t100key = mc_unspecified.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
    mv_context       = iv_context.
    mv_http_status   = iv_http_status.
    mv_body_excerpt  = iv_body_excerpt.
  ENDMETHOD.
ENDCLASS.
