"! <p class="shorttext">eACM API - Business Partner read facade</p>
"! Wraps SAP OData service API_BUSINESS_PARTNER on ET8.
"! Consumers depend on this facade, never on raw HTTP.
CLASS /eacm/cl_api_business_partner DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      mc_param_comm_scenario TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_BP',
      mc_log_api_name        TYPE c LENGTH 40              VALUE 'BUSINESS_PARTNER'.

    "! Tipi di numero fiscale (tabella TFKTAXNUMTYPE / BPTaxType).
    "! Italia: IT0 = Partita IVA, IT1..IT3 = Codice Fiscale (dipende dalla
    "! configurazione del sistema). Altri paesi usano altri codici (es. DE0).
    "! Per un tipo diverso usare get_tax_number_by_type( ).
    CONSTANTS:
      mc_taxtype_vat  TYPE c LENGTH 4 VALUE 'IT0',
      mc_taxtype_cf_1 TYPE c LENGTH 4 VALUE 'IT1',
      mc_taxtype_cf_2 TYPE c LENGTH 4 VALUE 'IT2',
      mc_taxtype_cf_3 TYPE c LENGTH 4 VALUE 'IT3'.

    TYPES:
      BEGIN OF ty_business_partner,
        business_partner          TYPE c LENGTH 10,
        business_partner_category TYPE c LENGTH 1,
        business_partner_grouping TYPE c LENGTH 4,
        business_partner_type     TYPE c LENGTH 4,
        business_partner_name     TYPE c LENGTH 81,
        first_name                TYPE c LENGTH 40,
        middle_name               TYPE c LENGTH 40,
        last_name                 TYPE c LENGTH 40,
        academic_title            TYPE c LENGTH 4,
        organization_bp_name1     TYPE c LENGTH 40,
        organization_bp_name2     TYPE c LENGTH 40,
        industry                  TYPE c LENGTH 10,
        legal_form                TYPE c LENGTH 16,
        correspondence_language   TYPE c LENGTH 2,
        search_term1              TYPE c LENGTH 20,
        search_term2              TYPE c LENGTH 20,
        birth_date                TYPE d,
        creation_date             TYPE d,
        created_by_user           TYPE c LENGTH 12,
        last_change_date          TYPE d,
        last_changed_by_user      TYPE c LENGTH 12,
        is_blocked                TYPE abap_bool,
      END OF ty_business_partner,

      tt_business_partner TYPE STANDARD TABLE OF ty_business_partner WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_filter_criteria,
        last_name_pattern         TYPE string,
        organization_name_pattern TYPE string,
        category                  TYPE c LENGTH 1,
        grouping                  TYPE c LENGTH 4,
        is_blocked                TYPE abap_bool,
        top                       TYPE i,
        skip                      TYPE i,
      END OF ty_filter_criteria.

    TYPES:
      BEGIN OF ty_address,
        business_partner TYPE c LENGTH 10,
        address_id       TYPE c LENGTH 10,
        valid_from       TYPE d,
        valid_to         TYPE d,
        country          TYPE c LENGTH 3,
        region           TYPE c LENGTH 3,
        city_name        TYPE c LENGTH 40,
        postal_code      TYPE c LENGTH 10,
        street_name      TYPE c LENGTH 60,
        house_number     TYPE c LENGTH 10,
      END OF ty_address,

      tt_address TYPE STANDARD TABLE OF ty_address WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_role,
        business_partner      TYPE c LENGTH 10,
        business_partner_role TYPE c LENGTH 6,
        valid_from            TYPE d,
        valid_to              TYPE d,
      END OF ty_role,

      tt_role TYPE STANDARD TABLE OF ty_role WITH EMPTY KEY.

    "! Numero fiscale del business partner (entita A_BusinessPartnerTaxNumber,
    "! navigazione to_BusinessPartnerTax). Un BP puo averne piu di uno, uno per tipo.
    TYPES:
      BEGIN OF ty_tax_number,
        business_partner TYPE c LENGTH 10,
        tax_type         TYPE c LENGTH 4,
        tax_number       TYPE c LENGTH 20,
        tax_long_number  TYPE c LENGTH 60,
      END OF ty_tax_number,

      tt_tax_number TYPE STANDARD TABLE OF ty_tax_number WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_bp_with_addresses,
        bp        TYPE ty_business_partner,
        addresses TYPE tt_address,
      END OF ty_bp_with_addresses,

      BEGIN OF ty_bp_with_roles,
        bp    TYPE ty_business_partner,
        roles TYPE tt_role,
      END OF ty_bp_with_roles,

      "! bp + tutti i numeri fiscali; vat_number / tax_code sono scorciatoie
      "! valorizzate dai tipi IT0 (P.IVA) e IT1/IT2/IT3 (codice fiscale).
      BEGIN OF ty_bp_with_tax,
        bp          TYPE ty_business_partner,
        tax_numbers TYPE tt_tax_number,
        vat_number  TYPE c LENGTH 20,
        tax_code    TYPE c LENGTH 20,
      END OF ty_bp_with_tax.

    METHODS constructor
      RAISING /eacm/cx_api_error.

    METHODS read_by_id
      IMPORTING iv_business_partner TYPE csequence
      RETURNING VALUE(rs_result)    TYPE ty_business_partner
      RAISING   /eacm/cx_api_error.

    METHODS read_by_filter
      IMPORTING is_criteria      TYPE ty_filter_criteria
      RETURNING VALUE(rt_result) TYPE tt_business_partner
      RAISING   /eacm/cx_api_error.

    METHODS read_with_addresses
      IMPORTING iv_business_partner TYPE csequence
      RETURNING VALUE(rs_result)    TYPE ty_bp_with_addresses
      RAISING   /eacm/cx_api_error.

    METHODS read_with_roles
      IMPORTING iv_business_partner TYPE csequence
      RETURNING VALUE(rs_result)    TYPE ty_bp_with_roles
      RAISING   /eacm/cx_api_error.

    "! Legge il BP con i numeri fiscali (P.IVA / codice fiscale).
    "! @parameter iv_business_partner | chiave del business partner
    "! @parameter rs_result | bp + tabella numeri fiscali + vat_number / tax_code
    METHODS read_with_tax_numbers
      IMPORTING iv_business_partner TYPE csequence
      RETURNING VALUE(rs_result)    TYPE ty_bp_with_tax
      RAISING   /eacm/cx_api_error.

    "! Estrae dalla tabella il numero di un tipo specifico (es. 'IT0' = P.IVA).
    "! Ritorna vuoto se il tipo non e presente.
    CLASS-METHODS get_tax_number_by_type
      IMPORTING it_tax_numbers   TYPE tt_tax_number
                iv_tax_type      TYPE csequence
      RETURNING VALUE(rv_number) TYPE string.

    CLASS-METHODS close.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_destination TYPE REF TO if_http_destination.
    DATA mo_log         TYPE REF TO /eacm/cl_api_log.
    DATA mv_comm_scen   TYPE if_com_management=>ty_cscn_id.

    TYPES:
      BEGIN OF ty_remote_bp,
        BusinessPartner          TYPE string,
        BusinessPartnerCategory  TYPE string,
        BusinessPartnerGrouping  TYPE string,
        BusinessPartnerType      TYPE string,
        BusinessPartnerFullName  TYPE string,
        FirstName                TYPE string,
        MiddleName               TYPE string,
        LastName                 TYPE string,
        AcademicTitle            TYPE string,
        OrganizationBPName1      TYPE string,
        OrganizationBPName2      TYPE string,
        Industry                 TYPE string,
        LegalForm                TYPE string,
        CorrespondenceLanguage   TYPE string,
        SearchTerm1              TYPE string,
        SearchTerm2              TYPE string,
        BirthDate                TYPE string,
        CreationDate             TYPE string,
        CreatedByUser            TYPE string,
        LastChangeDate           TYPE string,
        LastChangedByUser        TYPE string,
        BusinessPartnerIsBlocked TYPE string,
      END OF ty_remote_bp,

      tt_remote_bp TYPE STANDARD TABLE OF ty_remote_bp WITH EMPTY KEY,

      BEGIN OF ty_remote_address,
        BusinessPartner   TYPE string,
        AddressID         TYPE string,
        ValidityStartDate TYPE string,
        ValidityEndDate   TYPE string,
        Country           TYPE string,
        Region            TYPE string,
        CityName          TYPE string,
        PostalCode        TYPE string,
        StreetName        TYPE string,
        HouseNumber       TYPE string,
      END OF ty_remote_address,

      tt_remote_address TYPE STANDARD TABLE OF ty_remote_address WITH EMPTY KEY,

      BEGIN OF ty_remote_role,
        BusinessPartner     TYPE string,
        BusinessPartnerRole TYPE string,
        ValidFrom           TYPE string,
        ValidTo             TYPE string,
      END OF ty_remote_role,

      tt_remote_role TYPE STANDARD TABLE OF ty_remote_role WITH EMPTY KEY,

      BEGIN OF ty_remote_tax,
        BusinessPartner TYPE string,
        BPTaxType       TYPE string,
        BPTaxNumber     TYPE string,
        BPTaxLongNumber TYPE string,
      END OF ty_remote_tax,

      tt_remote_tax TYPE STANDARD TABLE OF ty_remote_tax WITH EMPTY KEY,

      BEGIN OF ty_remote_addresses_nav,
        results TYPE tt_remote_address,
      END OF ty_remote_addresses_nav,

      BEGIN OF ty_remote_roles_nav,
        results TYPE tt_remote_role,
      END OF ty_remote_roles_nav,

      BEGIN OF ty_remote_tax_nav,
        results TYPE tt_remote_tax,
      END OF ty_remote_tax_nav,

      BEGIN OF ty_remote_bp_with_addr,
        BusinessPartner           TYPE string,
        BusinessPartnerCategory   TYPE string,
        BusinessPartnerGrouping   TYPE string,
        BusinessPartnerType       TYPE string,
        BusinessPartnerFullName   TYPE string,
        FirstName                 TYPE string,
        MiddleName                TYPE string,
        LastName                  TYPE string,
        AcademicTitle             TYPE string,
        OrganizationBPName1       TYPE string,
        OrganizationBPName2       TYPE string,
        Industry                  TYPE string,
        LegalForm                 TYPE string,
        CorrespondenceLanguage    TYPE string,
        SearchTerm1               TYPE string,
        SearchTerm2               TYPE string,
        BirthDate                 TYPE string,
        CreationDate              TYPE string,
        CreatedByUser             TYPE string,
        LastChangeDate            TYPE string,
        LastChangedByUser         TYPE string,
        BusinessPartnerIsBlocked  TYPE string,
        to_BusinessPartnerAddress TYPE ty_remote_addresses_nav,
      END OF ty_remote_bp_with_addr,

      BEGIN OF ty_remote_bp_with_role,
        BusinessPartner          TYPE string,
        BusinessPartnerCategory  TYPE string,
        BusinessPartnerGrouping  TYPE string,
        BusinessPartnerType      TYPE string,
        BusinessPartnerFullName  TYPE string,
        FirstName                TYPE string,
        MiddleName               TYPE string,
        LastName                 TYPE string,
        AcademicTitle            TYPE string,
        OrganizationBPName1      TYPE string,
        OrganizationBPName2      TYPE string,
        Industry                 TYPE string,
        LegalForm                TYPE string,
        CorrespondenceLanguage   TYPE string,
        SearchTerm1              TYPE string,
        SearchTerm2              TYPE string,
        BirthDate                TYPE string,
        CreationDate             TYPE string,
        CreatedByUser            TYPE string,
        LastChangeDate           TYPE string,
        LastChangedByUser        TYPE string,
        BusinessPartnerIsBlocked TYPE string,
        to_BusinessPartnerRole   TYPE ty_remote_roles_nav,
      END OF ty_remote_bp_with_role,

      BEGIN OF ty_remote_bp_with_tax,
        BusinessPartner          TYPE string,
        BusinessPartnerCategory  TYPE string,
        BusinessPartnerGrouping  TYPE string,
        BusinessPartnerType      TYPE string,
        BusinessPartnerFullName  TYPE string,
        FirstName                TYPE string,
        MiddleName               TYPE string,
        LastName                 TYPE string,
        AcademicTitle            TYPE string,
        OrganizationBPName1      TYPE string,
        OrganizationBPName2      TYPE string,
        Industry                 TYPE string,
        LegalForm                TYPE string,
        CorrespondenceLanguage   TYPE string,
        SearchTerm1              TYPE string,
        SearchTerm2              TYPE string,
        BirthDate                TYPE string,
        CreationDate             TYPE string,
        CreatedByUser            TYPE string,
        LastChangeDate           TYPE string,
        LastChangedByUser        TYPE string,
        BusinessPartnerIsBlocked TYPE string,
        to_BusinessPartnerTax    TYPE ty_remote_tax_nav,
      END OF ty_remote_bp_with_tax,

      BEGIN OF ty_single_response,
        d TYPE ty_remote_bp,
      END OF ty_single_response,

      BEGIN OF ty_collection_response,
        BEGIN OF d,
          results TYPE tt_remote_bp,
        END OF d,
      END OF ty_collection_response,

      BEGIN OF ty_single_resp_with_addr,
        d TYPE ty_remote_bp_with_addr,
      END OF ty_single_resp_with_addr,

      BEGIN OF ty_single_resp_with_role,
        d TYPE ty_remote_bp_with_role,
      END OF ty_single_resp_with_role,

      BEGIN OF ty_single_resp_with_tax,
        d TYPE ty_remote_bp_with_tax,
      END OF ty_single_resp_with_tax.

    CLASS-METHODS select_clause
      RETURNING VALUE(rv_select) TYPE string.

    METHODS build_filter_clause
      IMPORTING is_criteria      TYPE ty_filter_criteria
      RETURNING VALUE(rv_filter) TYPE string.

    METHODS http_get
      IMPORTING iv_relative_uri TYPE string
      RETURNING VALUE(rv_body)  TYPE string
      RAISING   /eacm/cx_api_error.

    METHODS map_remote_bp
      IMPORTING is_remote        TYPE ty_remote_bp
      RETURNING VALUE(rs_result) TYPE ty_business_partner.

    METHODS map_remote_address
      IMPORTING is_remote        TYPE ty_remote_address
      RETURNING VALUE(rs_result) TYPE ty_address.

    METHODS map_remote_role
      IMPORTING is_remote        TYPE ty_remote_role
      RETURNING VALUE(rs_result) TYPE ty_role.

    METHODS map_remote_tax
      IMPORTING is_remote        TYPE ty_remote_tax
      RETURNING VALUE(rs_result) TYPE ty_tax_number.

    METHODS parse_v2_date
      IMPORTING iv_raw         TYPE string
      RETURNING VALUE(rv_date) TYPE d.

    "/20.08.2026
    CLASS-DATA mo_http_client TYPE REF TO if_web_http_client.

    METHODS get_http_client
      RETURNING
        VALUE(ro_client) TYPE REF TO if_web_http_client
      RAISING
        cx_web_http_client_error.

    CLASS-METHODS close_http_client.
    "\20.08.2026

    CLASS-METHODS escape_filter_value
      IMPORTING iv_raw            TYPE csequence
      RETURNING VALUE(rv_escaped) TYPE string.

ENDCLASS.



CLASS /EACM/CL_API_BUSINESS_PARTNER IMPLEMENTATION.


  METHOD constructor.

    mo_log = NEW /eacm/cl_api_log( mc_log_api_name ).
    mv_comm_scen = /eacm/cl_api_config=>value_of( mc_param_comm_scenario ).

    TRY.
        mo_destination = cl_http_destination_provider=>create_by_comm_arrangement(
                           comm_scenario = mv_comm_scen ).
      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_dest
            iv_context = |Cannot resolve destination for comm scenario { mv_comm_scen }|.
    ENDTRY.

  ENDMETHOD.


  METHOD build_filter_clause.

    DATA lt_parts TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    IF is_criteria-last_name_pattern IS NOT INITIAL.
      DATA(lv_ln) = escape_filter_value( is_criteria-last_name_pattern ).
      REPLACE ALL OCCURRENCES OF '*' IN lv_ln WITH '%'.
      APPEND |substringof('{ lv_ln }',tolower(LastName))| TO lt_parts.
    ENDIF.

    IF is_criteria-organization_name_pattern IS NOT INITIAL.
      DATA(lv_org) = escape_filter_value( is_criteria-organization_name_pattern ).
      REPLACE ALL OCCURRENCES OF '*' IN lv_org WITH '%'.
      APPEND |substringof('{ lv_org }',tolower(OrganizationBPName1))| TO lt_parts.
    ENDIF.

    IF is_criteria-category IS NOT INITIAL.
      APPEND |BusinessPartnerCategory eq '{ escape_filter_value( is_criteria-category ) }'| TO lt_parts.
    ENDIF.

    IF is_criteria-grouping IS NOT INITIAL.
      APPEND |BusinessPartnerGrouping eq '{ escape_filter_value( is_criteria-grouping ) }'| TO lt_parts.
    ENDIF.

    IF is_criteria-is_blocked = abap_true.
      APPEND `BusinessPartnerIsBlocked eq true` TO lt_parts.
    ENDIF.

    rv_filter = REDUCE string(
      INIT s = ``
      FOR <p> IN lt_parts
      NEXT s = COND #( WHEN s IS INITIAL THEN <p> ELSE |{ s } and { <p> }| ) ).

  ENDMETHOD.


  METHOD parse_v2_date.
    CLEAR rv_date.
    IF iv_raw IS INITIAL.
      RETURN.
    ENDIF.

    DATA lv_str TYPE string.
    lv_str = iv_raw.
    REPLACE FIRST OCCURRENCE OF '/Date(' IN lv_str WITH ''.
    REPLACE FIRST OCCURRENCE OF ')/'     IN lv_str WITH ''.
    FIND REGEX `[+\-]\d+$` IN lv_str MATCH OFFSET DATA(lv_off).
    IF sy-subrc = 0.
      lv_str = substring( val = lv_str off = 0 len = lv_off ).
    ENDIF.

    IF lv_str IS INITIAL OR lv_str CN ' 0123456789-'.
      RETURN.
    ENDIF.

    TRY.
        DATA(lv_ms)   = CONV decfloat34( lv_str ).
        DATA(lv_days) = CONV i( lv_ms / ( 1000 * 86400 ) ).
        rv_date = '19700101'.
        rv_date = rv_date + lv_days.
      CATCH cx_root.
        CLEAR rv_date.
    ENDTRY.
  ENDMETHOD.


  METHOD read_with_addresses.

    DATA(lv_uri) =
         |/A_BusinessPartner('{ iv_business_partner }')|
      && |?$select={ select_clause( ) }|
      && |,to_BusinessPartnerAddress/BusinessPartner|
      && |,to_BusinessPartnerAddress/AddressID|
      && |,to_BusinessPartnerAddress/ValidityStartDate|
      && |,to_BusinessPartnerAddress/ValidityEndDate|
      && |,to_BusinessPartnerAddress/Country|
      && |,to_BusinessPartnerAddress/Region|
      && |,to_BusinessPartnerAddress/CityName|
      && |,to_BusinessPartnerAddress/PostalCode|
      && |,to_BusinessPartnerAddress/StreetName|
      && |,to_BusinessPartnerAddress/HouseNumber|
      && |&$expand=to_BusinessPartnerAddress&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_with_addresses { iv_business_partner }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_single_resp_with_addr.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    IF ls_response-d-BusinessPartner IS INITIAL.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Business partner { iv_business_partner } not found|.
    ENDIF.

    DATA ls_bp_flat TYPE ty_remote_bp.
    MOVE-CORRESPONDING ls_response-d TO ls_bp_flat.
    rs_result-bp = map_remote_bp( ls_bp_flat ).

    LOOP AT ls_response-d-to_BusinessPartnerAddress-results ASSIGNING FIELD-SYMBOL(<addr>).
      APPEND map_remote_address( <addr> ) TO rs_result-addresses.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE' iv_info = |read_with_addresses ok ({ lines( rs_result-addresses ) } addresses)| ).

  ENDMETHOD.


  METHOD read_with_roles.

    DATA(lv_uri) =
         |/A_BusinessPartner('{ iv_business_partner }')|
      && |?$select={ select_clause( ) }|
      && |,to_BusinessPartnerRole/BusinessPartner|
      && |,to_BusinessPartnerRole/BusinessPartnerRole|
      && |,to_BusinessPartnerRole/ValidFrom|
      && |,to_BusinessPartnerRole/ValidTo|
      && |&$expand=to_BusinessPartnerRole&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_with_roles { iv_business_partner }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_single_resp_with_role.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    IF ls_response-d-BusinessPartner IS INITIAL.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Business partner { iv_business_partner } not found|.
    ENDIF.

    DATA ls_bp_flat TYPE ty_remote_bp.
    MOVE-CORRESPONDING ls_response-d TO ls_bp_flat.
    rs_result-bp = map_remote_bp( ls_bp_flat ).

    LOOP AT ls_response-d-to_BusinessPartnerRole-results ASSIGNING FIELD-SYMBOL(<role>).
      APPEND map_remote_role( <role> ) TO rs_result-roles.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE' iv_info = |read_with_roles ok ({ lines( rs_result-roles ) } roles)| ).

  ENDMETHOD.


  METHOD read_with_tax_numbers.

    " NB: sull'entita figlia NON si fa $select dei singoli campi (come invece per
    " indirizzi/ruoli): un nome di campo errato farebbe fallire l'intera chiamata
    " con HTTP 400. Con il solo $expand il servizio restituisce tutti i campi e il
    " deserializzatore prende quelli dichiarati in ty_remote_tax.
    DATA(lv_uri) =
         |/A_BusinessPartner('{ iv_business_partner }')|
      && |?$select={ select_clause( ) },to_BusinessPartnerTax|
      && |&$expand=to_BusinessPartnerTax&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_with_tax_numbers { iv_business_partner }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_single_resp_with_tax.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    IF ls_response-d-BusinessPartner IS INITIAL.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Business partner { iv_business_partner } not found|.
    ENDIF.

    DATA ls_bp_flat TYPE ty_remote_bp.
    MOVE-CORRESPONDING ls_response-d TO ls_bp_flat.
    rs_result-bp = map_remote_bp( ls_bp_flat ).

    LOOP AT ls_response-d-to_BusinessPartnerTax-results ASSIGNING FIELD-SYMBOL(<tax>).
      APPEND map_remote_tax( <tax> ) TO rs_result-tax_numbers.
    ENDLOOP.

    " Scorciatoie: P.IVA e codice fiscale
    rs_result-vat_number = get_tax_number_by_type( it_tax_numbers = rs_result-tax_numbers
                                                   iv_tax_type    = mc_taxtype_vat ).

    DATA(lt_cf_types) = VALUE string_table( ( CONV string( mc_taxtype_cf_1 ) )
                                            ( CONV string( mc_taxtype_cf_2 ) )
                                            ( CONV string( mc_taxtype_cf_3 ) ) ).
    LOOP AT lt_cf_types INTO DATA(lv_cf_type).
      rs_result-tax_code = get_tax_number_by_type( it_tax_numbers = rs_result-tax_numbers
                                                   iv_tax_type    = lv_cf_type ).
      IF rs_result-tax_code IS NOT INITIAL.
        EXIT.
      ENDIF.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE'
                   iv_info = |read_with_tax_numbers ok ({ lines( rs_result-tax_numbers ) } tax numbers)| ).

  ENDMETHOD.


  METHOD get_tax_number_by_type.

    CLEAR rv_number.

    LOOP AT it_tax_numbers ASSIGNING FIELD-SYMBOL(<tax>)
         WHERE tax_type = iv_tax_type.
      " BPTaxNumber e il campo standard; se vuoto si ripiega sul numero lungo
      rv_number = COND #( WHEN <tax>-tax_number IS NOT INITIAL
                          THEN <tax>-tax_number
                          ELSE <tax>-tax_long_number ).
      IF rv_number IS NOT INITIAL.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD map_remote_tax.
    rs_result = VALUE #(
      business_partner = is_remote-BusinessPartner
      tax_type         = is_remote-BPTaxType
      tax_number       = is_remote-BPTaxNumber
      tax_long_number  = is_remote-BPTaxLongNumber ).
  ENDMETHOD.


  METHOD escape_filter_value.
    rv_escaped = iv_raw.
    REPLACE ALL OCCURRENCES OF |'| IN rv_escaped WITH |''|.
  ENDMETHOD.


  METHOD close.
    close_http_client( ).
  ENDMETHOD.


  METHOD get_http_client.

    IF mo_http_client IS NOT BOUND.
      mo_http_client =
        cl_web_http_client_manager=>create_by_http_destination(
          mo_destination
        ).
    ENDIF.

    ro_client = mo_http_client.

  ENDMETHOD.


  METHOD http_get.

    TRY.

*        TRY.
*            DATA(lo_client)  = cl_web_http_client_manager=>create_by_http_destination( mo_destination ).
        DATA(lo_client) = get_http_client( ).
        DATA(lo_request) = lo_client->get_http_request( ).
        lo_request->set_uri_path( i_uri_path = iv_relative_uri ).
        lo_request->set_header_field( i_name = 'Accept' i_value = 'application/json' ).

        DATA(lo_response) = lo_client->execute( i_method = if_web_http_client=>get ).
        DATA(ls_status)   = lo_response->get_status( ).
        rv_body           = lo_response->get_text( ).

*            " La connessione HTTP non serve più.
*            lo_client->close( ).
*            CLEAR lo_client.
        " NON chiudere qui: il client viene riusato

        IF ls_status-code <> 200.
          RAISE EXCEPTION TYPE /eacm/cx_api_error
            EXPORTING
              iv_context      = |HTTP { ls_status-code } { ls_status-reason } on { iv_relative_uri }|
              iv_http_status  = ls_status-code
              iv_body_excerpt = substring( val = rv_body off = 0
                                           len = COND #( WHEN strlen( rv_body ) > 500 THEN 500 ELSE strlen( rv_body ) ) ).
        ENDIF.

**          CLEANUP.
**            " Eseguito quando un'eccezione viene propagata
**            IF lo_client IS BOUND.
**              TRY.
**                  lo_client->close( ).
**                CATCH cx_web_http_client_error ##NO_HANDLER.
**                  " Non sostituire l'eccezione originale
**              ENDTRY.
**            ENDIF.
**        ENDTRY.
**        " Percorso senza eccezioni
**        IF lo_client IS BOUND.
**          lo_client->close( ).
**        ENDIF.>

      CATCH cx_web_http_client_error INTO DATA(lx_http).

        " Se il client è entrato in uno stato non valido,
        " chiudilo e ricrealo alla prossima chiamata.
        close_http_client( ).

        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_http
            iv_context = |HTTP client error on { iv_relative_uri }|.
    ENDTRY.

  ENDMETHOD.


  METHOD map_remote_role.
    rs_result = VALUE #(
      business_partner      = is_remote-BusinessPartner
      business_partner_role = is_remote-BusinessPartnerRole
      valid_from            = parse_v2_date( is_remote-ValidFrom )
      valid_to              = parse_v2_date( is_remote-ValidTo ) ).
  ENDMETHOD.


  METHOD map_remote_bp.
    rs_result = VALUE #(
      business_partner          = is_remote-BusinessPartner
      business_partner_category = is_remote-BusinessPartnerCategory
      business_partner_grouping = is_remote-BusinessPartnerGrouping
      business_partner_type     = is_remote-BusinessPartnerType
      business_partner_name     = is_remote-BusinessPartnerFullName
      first_name                = is_remote-FirstName
      middle_name               = is_remote-MiddleName
      last_name                 = is_remote-LastName
      academic_title            = is_remote-AcademicTitle
      organization_bp_name1     = is_remote-OrganizationBPName1
      organization_bp_name2     = is_remote-OrganizationBPName2
      industry                  = is_remote-Industry
      legal_form                = is_remote-LegalForm
      correspondence_language   = is_remote-CorrespondenceLanguage
      search_term1              = is_remote-SearchTerm1
      search_term2              = is_remote-SearchTerm2
      birth_date                = parse_v2_date( is_remote-BirthDate )
      creation_date             = parse_v2_date( is_remote-CreationDate )
      created_by_user           = is_remote-CreatedByUser
      last_change_date          = parse_v2_date( is_remote-LastChangeDate )
      last_changed_by_user      = is_remote-LastChangedByUser
      is_blocked                = COND #( WHEN is_remote-BusinessPartnerIsBlocked = 'true' OR
                                               is_remote-BusinessPartnerIsBlocked = 'X'
                                          THEN abap_true ELSE abap_false ) ).
  ENDMETHOD.


  METHOD read_by_filter.

    DATA(lv_filter) = build_filter_clause( is_criteria ).
    DATA(lv_top)    = COND i( WHEN is_criteria-top > 0 THEN is_criteria-top ELSE 50 ).
    DATA(lv_skip)   = COND i( WHEN is_criteria-skip > 0 THEN is_criteria-skip ELSE 0 ).

    DATA(lv_uri) = |/A_BusinessPartner?$select={ select_clause( ) }|
                && COND #( WHEN lv_filter IS NOT INITIAL THEN |&$filter={ lv_filter }| ELSE `` )
                && |&$top={ lv_top }&$skip={ lv_skip }&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_by_filter top={ lv_top } skip={ lv_skip }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_collection_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    LOOP AT ls_response-d-results ASSIGNING FIELD-SYMBOL(<r>).
      APPEND map_remote_bp( <r> ) TO rt_result.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE' iv_info = |read_by_filter ok ({ lines( rt_result ) } rows)| ).

  ENDMETHOD.


  METHOD select_clause.
    rv_select =
      `BusinessPartner,BusinessPartnerCategory,BusinessPartnerGrouping,` &&
      `BusinessPartnerType,BusinessPartnerFullName,FirstName,MiddleName,` &&
      `LastName,AcademicTitle,OrganizationBPName1,OrganizationBPName2,` &&
      `Industry,LegalForm,CorrespondenceLanguage,SearchTerm1,SearchTerm2,` &&
      `BirthDate,CreationDate,CreatedByUser,LastChangeDate,` &&
      `LastChangedByUser,BusinessPartnerIsBlocked`.
  ENDMETHOD.


  METHOD map_remote_address.
    rs_result = VALUE #(
      business_partner = is_remote-BusinessPartner
      address_id       = is_remote-AddressID
      valid_from       = parse_v2_date( is_remote-ValidityStartDate )
      valid_to         = parse_v2_date( is_remote-ValidityEndDate )
      country          = is_remote-Country
      region           = is_remote-Region
      city_name        = is_remote-CityName
      postal_code      = is_remote-PostalCode
      street_name      = is_remote-StreetName
      house_number     = is_remote-HouseNumber ).
  ENDMETHOD.


  METHOD read_by_id.

    DATA(lv_uri) = |/A_BusinessPartner('{ iv_business_partner }')?$select={ select_clause( ) }&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_by_id { iv_business_partner }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_single_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    IF ls_response-d-BusinessPartner IS INITIAL.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Business partner { iv_business_partner } not found|.
    ENDIF.

    rs_result = map_remote_bp( ls_response-d ).

    mo_log->write( iv_step = '99_DONE' iv_info = |read_by_id ok| ).

  ENDMETHOD.


  METHOD close_http_client.

    IF mo_http_client IS NOT BOUND.
      RETURN.
    ENDIF.

    TRY.
        mo_http_client->close( ).
      CATCH cx_web_http_client_error ##NO_HANDLER.
        " eventualmente log
    ENDTRY.

    CLEAR mo_http_client.

  ENDMETHOD.
ENDCLASS.
