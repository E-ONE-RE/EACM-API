CLASS /eacm/cl_api_je_post_sync DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_request  TYPE /eacm/journal_entry_bulk_crea2.
    TYPES ty_response TYPE /eacm/journal_entry_bulk_crea3.

    TYPES:
      BEGIN OF ty_rest_gl_item,
        gl_account        TYPE c LENGTH 10,
        amount            TYPE decfloat34,
        currency_code     TYPE c LENGTH 3,
        debit_credit_code TYPE c LENGTH 1,
        cost_center       TYPE c LENGTH 10,
        profit_center     TYPE c LENGTH 10,
        tax_code          TYPE mwskz,
        assignment_ref    TYPE c LENGTH 18,
        item_text         TYPE c LENGTH 50,
        supplier          TYPE c LENGTH 10,
        special_gl_code   TYPE c LENGTH 1,
      END OF ty_rest_gl_item,
      tt_rest_gl_item TYPE STANDARD TABLE OF ty_rest_gl_item WITH DEFAULT KEY,
      tt_rest_detail  TYPE STANDARD TABLE OF string WITH EMPTY KEY,
      BEGIN OF ty_rest_request,
        company_code                TYPE c LENGTH 4,
        document_date               TYPE d,
        posting_date                TYPE d,
        accounting_document_type    TYPE c LENGTH 2,
        original_reference_document TYPE c LENGTH 16,
        document_header_text        TYPE c LENGTH 25,
        created_by_user             TYPE syuname,
        items                       TYPE tt_rest_gl_item,
      END OF ty_rest_request,
      BEGIN OF ty_rest_response,
        success             TYPE abap_bool,
        http_status         TYPE i,
        accounting_document TYPE c LENGTH 10,
        fiscal_year         TYPE c LENGTH 4,
        error_category      TYPE string,
        correlation_id      TYPE string,
        message_text        TYPE string,
        message_details     TYPE tt_rest_detail,
      END OF ty_rest_response.

    METHODS constructor
      RAISING /eacm/cx_api_error.

    METHODS post_sync
      IMPORTING is_request         TYPE ty_request
      RETURNING VALUE(rs_response) TYPE ty_response
      RAISING   /eacm/cx_api_error.

    METHODS post_sync_rest
      IMPORTING is_request         TYPE ty_rest_request
      RETURNING VALUE(rs_response) TYPE ty_rest_response
      RAISING   /eacm/cx_api_error.

protected section.
  PRIVATE SECTION.

    " Communication scenario and outbound service are both configuration, so switching
    " SOAP <-> CPI never needs a transport. The legacy key GC_COMM_SCEN_JE_POST is still
    " honoured as a fallback until every system has been reseeded.
    CONSTANTS mc_param_scenario  TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_JE_POST_SOAP'.
    CONSTANTS mc_param_scen_old  TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_JE_POST'.
    CONSTANTS mc_param_obsv_soap TYPE /eacm/params-parameter_id VALUE 'GC_OBSV_JE_POST_SOAP'.
    CONSTANTS mc_service_id      TYPE if_com_management=>ty_cscn_outb_srv_id VALUE '/EACM/OBSV_JE_POST_SYNC_SPRX'.
    CONSTANTS mc_api_name       TYPE /eacm/api_log-api_name VALUE 'JE_POST_SYNC'.

    CONSTANTS mc_param_scen_rest TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_JE_POST_REST'.
    CONSTANTS mc_param_logsys    TYPE /eacm/params-parameter_id VALUE 'GC_CFIN_ORIG_REF_LOGSYS'.
    CONSTANTS mc_param_obsv_rest TYPE /eacm/params-parameter_id VALUE 'GC_OBSV_JE_POST_REST'.
    CONSTANTS mc_service_id_rest TYPE if_com_management=>ty_cscn_outb_srv_id VALUE '/EACM/OBSV_JE_POST_SYNC_REST'.
    CONSTANTS mc_orig_ref_type   TYPE string VALUE 'BKPFF'.
    CONSTANTS mc_bus_trans_type  TYPE string VALUE 'RFBU'.

    DATA mv_comm_scenario      TYPE if_com_management=>ty_cscn_id.
    DATA mv_comm_scenario_rest TYPE if_com_management=>ty_cscn_id.
    DATA mo_log                TYPE REF TO /eacm/cl_api_log.

    METHODS resolve_destination
      RETURNING VALUE(ro_destination) TYPE REF TO if_proxy_destination
      RAISING   /eacm/cx_api_error.

    METHODS resolve_http_destination
      RETURNING VALUE(ro_dest) TYPE REF TO if_http_destination
      RAISING   /eacm/cx_api_error.

    METHODS build_cpi_json
      IMPORTING is_request        TYPE ty_rest_request
                iv_correlation_id TYPE string
      RETURNING VALUE(rv_json)    TYPE string.

    METHODS map_success_response
      IMPORTING iv_body     TYPE string
      CHANGING  cs_response TYPE ty_rest_response.

    METHODS map_error_response
      IMPORTING iv_body     TYPE string
      CHANGING  cs_response TYPE ty_rest_response.

    CLASS-METHODS jstr        IMPORTING iv_in TYPE any            RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS escape_json IMPORTING iv_in TYPE string         RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS amount_json IMPORTING iv_amount TYPE decfloat34 RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS date_json   IMPORTING iv_date TYPE d            RETURNING VALUE(rv) TYPE string.

ENDCLASS.



CLASS /EACM/CL_API_JE_POST_SYNC IMPLEMENTATION.


  METHOD constructor.
    mv_comm_scenario = /eacm/cl_api_config=>value_or( iv_primary  = mc_param_scenario
                                      iv_fallback = mc_param_scen_old ).
    mo_log = NEW /eacm/cl_api_log( iv_api_name = mc_api_name ).
  ENDMETHOD.


  METHOD post_sync.

    mo_log->write( iv_step = 'POST_SYNC' iv_info = 'started' ).

    DATA(lo_destination) = resolve_destination( ).

    TRY.
        DATA(lo_proxy) = NEW /eacm/co_journal_entry_create1( destination = lo_destination ).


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
          service_id    = CONV #( /eacm/cl_api_config=>value_or( iv_primary = mc_param_obsv_soap
                                                 iv_default = CONV #( mc_service_id ) ) ) ).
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


  METHOD post_sync_rest.

    DATA lv_corr TYPE string.
    TRY.
        lv_corr = CONV string( cl_system_uuid=>create_uuid_c36_static( ) ).
      CATCH cx_uuid_error INTO DATA(lx_uuid).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING previous   = lx_uuid
                    iv_context = 'JE_POST_SYNC_REST: UUID generation failed'.
    ENDTRY.
    rs_response-correlation_id = lv_corr.

    mo_log->write( iv_step = 'POST_SYNC_REST' iv_info = |started corr={ lv_corr }| ).

    DATA(lv_json) = build_cpi_json( is_request = is_request iv_correlation_id = lv_corr ).
    DATA(lo_dest) = resolve_http_destination( ).

    TRY.
        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination( lo_dest ).
        DATA(lo_req)  = lo_http->get_http_request( ).

        lo_req->set_header_fields( VALUE #(
          ( name = 'Content-Type'          value = 'application/json' )
          ( name = 'Accept'                value = 'application/json' )
          ( name = 'X-EACM-Correlation-ID' value = lv_corr ) ) ).
        lo_req->set_text( lv_json ).

        DATA(lo_resp)  = lo_http->execute( if_web_http_client=>post ).
        DATA(lv_code)  = lo_resp->get_status( )-code.
        DATA(lv_ctype) = to_lower( lo_resp->get_header_field( 'content-type' ) ).
        DATA(lv_body)  = lo_resp->get_text( ).
        lo_http->close( ).

        rs_response-http_status = lv_code.
        mo_log->write( iv_step = 'POST_SYNC_REST'
                       iv_info = |HTTP { lv_code } ctype={ lv_ctype }|
                       iv_full = lv_body ).

        IF lv_code BETWEEN 200 AND 299 AND lv_ctype NS 'application/json'.
          map_success_response( EXPORTING iv_body = lv_body CHANGING cs_response = rs_response ).
        ELSE.
          map_error_response(   EXPORTING iv_body = lv_body CHANGING cs_response = rs_response ).
        ENDIF.

      CATCH cx_web_http_client_error cx_web_message_error INTO DATA(lx_http).
        mo_log->write( iv_step = 'POST_SYNC_REST' iv_info = 'http client error' iv_full = lx_http->get_text( ) ).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING previous   = lx_http
                    iv_context = |JE_POST_SYNC_REST: HTTP call failed - { lx_http->get_text( ) }|.
    ENDTRY.

    mo_log->write( iv_step = 'POST_SYNC_REST' iv_info = |completed success={ rs_response-success }| ).

  ENDMETHOD.


  METHOD resolve_http_destination.
    IF mv_comm_scenario_rest IS INITIAL.
      mv_comm_scenario_rest = /eacm/cl_api_config=>value_or( iv_primary = mc_param_scen_rest ).
    ENDIF.
    TRY.
        ro_dest = cl_http_destination_provider=>create_by_comm_arrangement(
                    comm_scenario = mv_comm_scenario_rest
                    service_id    = CONV #( /eacm/cl_api_config=>value_or( iv_primary = mc_param_obsv_rest
                                                           iv_default = CONV #( mc_service_id_rest ) ) ) ).
      CATCH cx_http_dest_provider_error INTO DATA(lx).
        mo_log->write( iv_step = 'POST_SYNC_REST' iv_info = 'destination error' iv_full = lx->get_text( ) ).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING previous   = lx
                    iv_context = |JE_POST_SYNC_REST: cannot resolve HTTP arrangement '{ mv_comm_scenario_rest }' / service '{ mc_service_id_rest }' - { lx->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.


  METHOD build_cpi_json.

    CONVERT UTCLONG utclong_current( ) INTO DATE DATA(lv_d) TIME DATA(lv_t) TIME ZONE 'UTC'.
    DATA(lv_now) = |{ lv_d+0(4) }-{ lv_d+4(2) }-{ lv_d+6(2) }T{ lv_t+0(2) }:{ lv_t+2(2) }:{ lv_t+4(2) }.000Z|.

    DATA lt_items TYPE string_table.
    LOOP AT is_request-items INTO DATA(ls_item).

      DATA(lv_amt) = amount_json(
        COND #( WHEN ls_item-debit_credit_code = 'H' THEN ls_item-amount * -1
                ELSE ls_item-amount ) ).

      " A row carrying a supplier is a vendor line: no G/L account, and the Special G/L
      " indicator travels in DownPaymentTerms, mirroring the SOAP payload.
      DATA(lv_key) = COND string(
        WHEN ls_item-supplier IS NOT INITIAL
        THEN |"Creditor":"{ jstr( ls_item-supplier ) }"|
        ELSE |"GLAccount":"{ jstr( ls_item-gl_account ) }"| ).

      DATA(lv_i) =
           |\{{ lv_key },|
        && |"AmountInTransactionCurrency":\{"@currencyCode":"{ jstr( ls_item-currency_code ) }","$":"{ lv_amt }"\},|
        && |"DebitCreditCode":"{ jstr( ls_item-debit_credit_code ) }"|.

      IF ls_item-item_text      IS NOT INITIAL. lv_i = lv_i && |,"DocumentItemText":"{ jstr( ls_item-item_text ) }"|.     ENDIF.
      IF ls_item-assignment_ref IS NOT INITIAL. lv_i = lv_i && |,"AssignmentReference":"{ jstr( ls_item-assignment_ref ) }"|. ENDIF.

      IF ls_item-cost_center IS NOT INITIAL OR ls_item-profit_center IS NOT INITIAL.
        DATA(lv_aa) = ||.
        IF ls_item-cost_center   IS NOT INITIAL. lv_aa = |"CostCenter":"{ jstr( ls_item-cost_center ) }"|. ENDIF.
        IF ls_item-profit_center IS NOT INITIAL.
          IF lv_aa IS NOT INITIAL. lv_aa = lv_aa && |,|. ENDIF.
          lv_aa = lv_aa && |"ProfitCenter":"{ jstr( ls_item-profit_center ) }"|.
        ENDIF.
        lv_i = lv_i && |,"AccountAssignment":\{{ lv_aa }\}|.
      ENDIF.

      IF ls_item-tax_code IS NOT INITIAL.
        lv_i = lv_i && |,"Tax":\{"TaxCode":"{ jstr( ls_item-tax_code ) }"\}|.
      ENDIF.

      IF ls_item-special_gl_code IS NOT INITIAL.
        lv_i = lv_i && |,"DownPaymentTerms":\{"SpecialGLCode":"{ jstr( ls_item-special_gl_code ) }"\}|.
      ENDIF.

      lv_i = lv_i && |\}|.
      APPEND lv_i TO lt_items.
    ENDLOOP.
    DATA(lv_items) = concat_lines_of( table = lt_items sep = |,| ).

    DATA(lv_orig) = ||.
    IF is_request-original_reference_document IS NOT INITIAL.
      DATA lv_logsys TYPE /eacm/params-value.
      TRY.
          lv_logsys = /eacm/cl_api_config=>value_of( mc_param_logsys ).
        CATCH /eacm/cx_api_error.
          CLEAR lv_logsys.
      ENDTRY.
      lv_orig = |"OriginalReferenceDocumentType":"{ mc_orig_ref_type }",|
             && |"OriginalReferenceDocument":"{ jstr( is_request-original_reference_document ) }",|.
      IF lv_logsys IS NOT INITIAL.
        lv_orig = lv_orig && |"OriginalReferenceDocumentLogicalSystem":"{ jstr( lv_logsys ) }",|.
      ENDIF.
    ENDIF.

    DATA(lv_hdrtxt) = COND string(
      WHEN is_request-document_header_text IS NOT INITIAL
      THEN |"DocumentHeaderText":"{ jstr( is_request-document_header_text ) }",| ELSE `` ).

    rv_json =
         |\{"sfin:JournalEntryBulkCreateRequest":\{|
      &&   |"MessageHeader":\{"ID":"{ escape_json( iv_correlation_id ) }","CreationDateTime":"{ lv_now }"\},|
      &&   |"JournalEntryCreateRequest":\{|
      &&     |"MessageHeader":\{"ID":"{ escape_json( iv_correlation_id ) }-SUB","CreationDateTime":"{ lv_now }"\},|
      &&     |"JournalEntry":\{|
      &&       lv_orig
      &&       |"BusinessTransactionType":"{ mc_bus_trans_type }",|
      &&       |"AccountingDocumentType":"{ jstr( is_request-accounting_document_type ) }",|
      &&       |"CreatedByUser":"{ jstr( is_request-created_by_user ) }",|
      &&       |"CompanyCode":"{ jstr( is_request-company_code ) }",|
      &&       lv_hdrtxt
      &&       |"DocumentDate":"{ date_json( is_request-document_date ) }",|
      &&       |"PostingDate":"{ date_json( is_request-posting_date ) }",|
      &&       |"Item":[{ lv_items }]|
      &&     |\}|
      &&   |\}|
      && |\}\}|.

  ENDMETHOD.


  METHOD map_success_response.
    DATA lv_doc  TYPE string.
    DATA lv_year TYPE string.

    FIND PCRE '<[^>]*?AccountingDocument>\s*([^<\s][^<]*?)\s*</' IN iv_body SUBMATCHES lv_doc.
    FIND PCRE '<[^>]*?FiscalYear>\s*([^<\s][^<]*?)\s*</'         IN iv_body SUBMATCHES lv_year.

    IF lv_doc IS NOT INITIAL AND lv_doc <> '0000000000'.
      cs_response-success             = abap_true.
      cs_response-accounting_document = lv_doc.
      cs_response-fiscal_year         = lv_year.
      cs_response-message_text        = |Documento contabile creato: { lv_doc }|.
    ELSE.
      cs_response-success      = abap_false.
      cs_response-message_text = 'Risposta 2xx senza AccountingDocument. Verificare MPL su CPI e log CFIN.'.
    ENDIF.
  ENDMETHOD.


  METHOD map_error_response.
    cs_response-success = abap_false.

    DATA lv_cat  TYPE string.
    DATA lv_code TYPE string.
    DATA lv_msg  TYPE string.
    FIND PCRE '"errorCategory"\s*:\s*"([^"]*)"' IN iv_body SUBMATCHES lv_cat.
    FIND PCRE '"errorCode"\s*:\s*"([^"]*)"'     IN iv_body SUBMATCHES lv_code.
    FIND PCRE '"message"\s*:\s*"([^"]*)"'       IN iv_body SUBMATCHES lv_msg.

    cs_response-error_category = lv_cat.
    cs_response-message_text   = COND string(
      WHEN lv_msg IS NOT INITIAL THEN |[{ lv_cat }/{ lv_code }] { lv_msg }|
      ELSE |Errore CPI/CFIN (HTTP { cs_response-http_status }): { substring( val = iv_body off = 0 len = COND #( WHEN strlen( iv_body ) > 200 THEN 200 ELSE strlen( iv_body ) ) ) }| ).

    DATA lt_matches TYPE match_result_tab.
    FIND ALL OCCURRENCES OF PCRE '"text"\s*:\s*"([^"]*)"' IN iv_body RESULTS lt_matches.
    LOOP AT lt_matches INTO DATA(ls_m).
      IF lines( ls_m-submatches ) >= 1.
        DATA(ls_sm)  = ls_m-submatches[ 1 ].
        DATA(lv_txt) = substring( val = iv_body off = ls_sm-offset len = ls_sm-length ).
        IF lv_txt IS NOT INITIAL.
          APPEND lv_txt TO cs_response-message_details.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD jstr.
    rv = escape_json( condense( CONV string( iv_in ) ) ).
  ENDMETHOD.


  METHOD escape_json.
    rv = iv_in.
    REPLACE ALL OCCURRENCES OF `\` IN rv WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN rv WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf          IN rv WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline        IN rv WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN rv WITH ` `.
  ENDMETHOD.


  METHOD amount_json.
    DATA lv_p TYPE p LENGTH 15 DECIMALS 2.
    lv_p = iv_amount.
    rv = |{ lv_p NUMBER = RAW }|.
  ENDMETHOD.


  METHOD date_json.
    DATA(lv) = iv_date.
    IF lv IS INITIAL. lv = cl_abap_context_info=>get_system_date( ). ENDIF.
    rv = |{ lv+0(4) }-{ lv+4(2) }-{ lv+6(2) }|.
  ENDMETHOD.
ENDCLASS.
