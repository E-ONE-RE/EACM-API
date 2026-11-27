"! <p class="shorttext">How to use /EACM/CL_API_BUSINESS_PARTNER</p>
"! Press F9 in ADT. The class shows the canonical pattern for any consumer:
"! 1. Instantiate the facade (resolves comm scenario from /EACM/PARAMS).
"! 2. Call read_by_id with a real BP key (set mc_demo_bp below).
"! 3. Catch /EACM/CX_API_ERROR for any failure (HTTP, deserialization, missing).
"!
"! Reads from ET8 via comm scenario /EACM/CSCEN_BUSINESS_PARTNER.
CLASS /eacm/cl_api_bp_example DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

protected section.
  PRIVATE SECTION.

    "! Change to any BP that exists on ET8.
    "! Useful starter values from this tenant: '1', '2', '3'.
    CONSTANTS mc_demo_bp TYPE c LENGTH 10 VALUE '4000022'.

    METHODS print_record
      IMPORTING
        is_bp  TYPE /eacm/cl_api_business_partner=>ty_business_partner
        io_out TYPE REF TO if_oo_adt_classrun_out.

ENDCLASS.



CLASS /EACM/CL_API_BP_EXAMPLE IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    out->write( |Example: read business partner '{ mc_demo_bp }' from ET8| ).
    out->write( '' ).

    TRY.
        DATA(lo_api) = NEW /eacm/cl_api_business_partner( ).
        DATA(ls_bp)  = lo_api->read_by_id( mc_demo_bp ).
        data(ls_address) = lo_api->read_with_addresses( mc_demo_bp ). "aggiunto...
        print_record( is_bp = ls_bp io_out = out ).

      CATCH /eacm/cx_api_error INTO DATA(lx).
        out->write( |API ERROR: { lx->get_text( ) }| ).
        out->write( |  context     : { lx->mv_context }| ).
        IF lx->mv_http_status > 0.
          out->write( |  http status : { lx->mv_http_status }| ).
          out->write( |  body excerpt: { lx->mv_body_excerpt }| ).
        ENDIF.
    ENDTRY.

  ENDMETHOD.


  METHOD print_record.
    io_out->write( '--- Business Partner ---' ).
    io_out->write( |Id           : { is_bp-business_partner }| ).
    io_out->write( |Category     : { is_bp-business_partner_category } (1=Person, 2=Organization, 3=Group)| ).
    io_out->write( |Grouping     : { is_bp-business_partner_grouping }| ).
    io_out->write( |Type         : { is_bp-business_partner_type }| ).
    io_out->write( |Full name    : { is_bp-business_partner_name }| ).
    io_out->write( |Person       : { is_bp-first_name } { is_bp-middle_name } { is_bp-last_name }| ).
    io_out->write( |Title        : { is_bp-academic_title }| ).
    io_out->write( |Org name 1   : { is_bp-organization_bp_name1 }| ).
    io_out->write( |Org name 2   : { is_bp-organization_bp_name2 }| ).
    io_out->write( |Industry     : { is_bp-industry }| ).
    io_out->write( |Legal form   : { is_bp-legal_form }| ).
    io_out->write( |Language     : { is_bp-correspondence_language }| ).
    io_out->write( |Search 1/2   : { is_bp-search_term1 } / { is_bp-search_term2 }| ).
    io_out->write( |Birth date   : { is_bp-birth_date DATE = ISO }| ).
    io_out->write( |Created      : { is_bp-creation_date DATE = ISO } by { is_bp-created_by_user }| ).
    io_out->write( |Last changed : { is_bp-last_change_date DATE = ISO } by { is_bp-last_changed_by_user }| ).
    io_out->write( |Blocked      : { is_bp-is_blocked }| ).
  ENDMETHOD.
ENDCLASS.
