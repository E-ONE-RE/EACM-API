CLASS /eacm/cl_api_acct_doc_read DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      mc_param_comm_scenario TYPE /eacm/params-parameter_id VALUE 'GC_COMM_SCEN_ACCT_DOC',
      mc_log_api_name        TYPE c LENGTH 40              VALUE 'ACCT_DOC_READ',
      "! Outbound service of the scenario to resolve; the scenario exposes two
      "! HTTP services (cube + BSEG line items) - without an explicit service_id
      "! destination resolution fails with "selection did not return distinct results".
      mc_service_id          TYPE if_com_management=>ty_cscn_outb_srv_id VALUE '/EACM/OBSV_ACCT_DOC_REST',
      mapp_service_id        TYPE if_com_management=>ty_cscn_outb_srv_id VALUE '/EACM/OBSV_ACCT_DOC_MAPP_REST'. "RC20260723

    TYPES ty_amount TYPE p LENGTH 13 DECIMALS 2.

    TYPES:
      BEGIN OF ty_item,
        company_code                  TYPE c LENGTH 4,
        fiscal_year                   TYPE c LENGTH 4,
        accounting_document           TYPE c LENGTH 10,
        accounting_document_item      TYPE c LENGTH 6,
        gl_account                    TYPE c LENGTH 10,
        debit_credit_code             TYPE c LENGTH 1,
        amount_in_company_curr        TYPE ty_amount,
        company_currency              TYPE c LENGTH 5,
        amount_in_trans_currency      TYPE ty_amount,
        transaction_currency          TYPE c LENGTH 5,
        document_type                 TYPE c LENGTH 2,
        posting_date                  TYPE d,
        document_date                 TYPE d,
        clearing_date                 TYPE d,
        clearing_document             TYPE c LENGTH 10,
        cost_center                   TYPE c LENGTH 10,
        profit_center                 TYPE c LENGTH 10,
        assignment_reference          TYPE c LENGTH 18,
        document_item_text            TYPE c LENGTH 50,
        document_reference_id         TYPE c LENGTH 16,
        accounting_doc_created_by     TYPE c LENGTH 12,
        creation_date                 TYPE d,
        financial_account_type        TYPE c LENGTH 1,
        due_calculation_base_date     TYPE d,
        payment_terms                 TYPE c LENGTH 4,
        customer                      TYPE c LENGTH 10,
        is_cleared                    TYPE c LENGTH 1,
        special_gl_code               TYPE c LENGTH 1,
        cash_discount_1_days          TYPE p LENGTH 3 DECIMALS 0,
        cash_discount_2_days          TYPE p LENGTH 3 DECIMALS 0,
        net_payment_days              TYPE p LENGTH 3 DECIMALS 0,
        payment_method                TYPE c LENGTH 1,
        invoice_reference             TYPE c LENGTH 10,
        invoice_reference_fiscal_year TYPE c LENGTH 4,
        invoice_item_reference        TYPE c LENGTH 3,
        posting_key                   TYPE c LENGTH 2,
        business_area                 TYPE c LENGTH 4,
      END OF ty_item.

    TYPES tt_item TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

    TYPES:  "/RC20260723
      BEGIN OF ty_document_map,
        SenderLogicalSystem       TYPE c LENGTH 10,
        SenderCompanyCode         TYPE c LENGTH 4,
        SenderAccountingDocument  TYPE c LENGTH 10,
        SenderFiscalYear          TYPE c LENGTH 4,
        CompanyCode               TYPE c LENGTH 4,
        AccountingDocument        TYPE c LENGTH 10,
        FiscalYear                TYPE c LENGTH 4,
        AccountingDocumentType    TYPE c LENGTH 2,
        PostingDate               TYPE d,
        DocumentDate              TYPE d,
        ReverseDocument           TYPE c LENGTH 10,
        ReverseDocumentFiscalYear TYPE c LENGTH 4,
        ReverseIndicator          TYPE abap_bool,
        ReferenceProcedure        TYPE c LENGTH 5,
        ReferenceDocumentID       TYPE c LENGTH 20,
      END OF ty_document_map.
    TYPES ts_document_map TYPE ty_document_map.  "\RC20260723

    METHODS constructor
      IMPORTING i_servide_id TYPE if_com_management=>ty_cscn_outb_srv_id OPTIONAL "RC20260723
      RAISING   /eacm/cx_api_error.

    METHODS read_by_key
      IMPORTING iv_company_code             TYPE csequence
                iv_fiscal_year              TYPE csequence
                iv_accounting_document      TYPE csequence
                iv_accounting_document_item TYPE csequence
      RETURNING VALUE(rs_result)            TYPE ty_item
      RAISING   /eacm/cx_api_error.

    METHODS read_document
      IMPORTING iv_company_code        TYPE csequence
                iv_fiscal_year         TYPE csequence
                iv_accounting_document TYPE csequence
      RETURNING VALUE(rt_result)       TYPE tt_item
      RAISING   /eacm/cx_api_error.

    METHODS read_by_custom_filter
      IMPORTING iv_filter        TYPE csequence
      RETURNING VALUE(rt_result) TYPE tt_item
      RAISING   /eacm/cx_api_error.

    "! Fetches the OData service $metadata XML. Useful for discovering property names.
    METHODS fetch_metadata
      RETURNING VALUE(rv_xml) TYPE string
      RAISING   /eacm/cx_api_error.

    METHODS read_document_map
      IMPORTING iv_sender_logical_system      TYPE csequence
                iv_sender_company_code        TYPE csequence
                iv_sender_accounting_document TYPE csequence
                iv_sender_fiscal_year         TYPE csequence
      RETURNING VALUE(rs_result)              TYPE ts_document_map.

    CLASS-METHODS close.

  PRIVATE SECTION.

    DATA mo_destination TYPE REF TO if_http_destination.
    DATA mo_log         TYPE REF TO /eacm/cl_api_log.
    DATA mv_comm_scen   TYPE if_com_management=>ty_cscn_id.

    TYPES:
      BEGIN OF ty_remote_item,
        CompanyCode                    TYPE string,
        FiscalYear                     TYPE string,
        AccountingDocument             TYPE string,
        AccountingDocumentItem         TYPE string,
        GLAccount                      TYPE string,
        DebitCreditCode                TYPE string,
        AmountInCompanyCodeCurrency    TYPE string,
        CompanyCodeCurrency            TYPE string,
        AmountInTransactionCurrency    TYPE string,
        TransactionCurrency            TYPE string,
        AccountingDocumentType         TYPE string,
        PostingDate                    TYPE string,
        DocumentDate                   TYPE string,
        ClearingDate                   TYPE string,
        ClearingAccountingDocument     TYPE string,
        CostCenter                     TYPE string,
        ProfitCenter                   TYPE string,
        AssignmentReference            TYPE string,
        DocumentItemText               TYPE string,
        DocumentReferenceID            TYPE string,
        AccountingDocCreatedByUser     TYPE string,
        AccountingDocumentCreationDate TYPE string,
        FinancialAccountType           TYPE string,
        DueCalculationBaseDate         TYPE string,
        PaymentTerms                   TYPE string,
        Customer                       TYPE string,
        IsCleared                      TYPE string,
        SpecialGLCode                  TYPE string,
        CashDiscount1Days              TYPE string,
        CashDiscount2Days              TYPE string,
        NetPaymentDays                 TYPE string,
        PaymentMethod                  TYPE string,
        InvoiceReference               TYPE string,
        InvoiceReferenceFiscalYear     TYPE string,
        InvoiceItemReference           TYPE string,
        PostingKey                     TYPE string,
        BusinessArea                   TYPE string,
      END OF ty_remote_item,

      tt_remote_item TYPE STANDARD TABLE OF ty_remote_item WITH EMPTY KEY,

      BEGIN OF ty_collection_response,
        BEGIN OF d,
          results TYPE tt_remote_item,
        END OF d,
      END OF ty_collection_response,

      BEGIN OF ty_single_response,
        d TYPE ty_remote_item,
      END OF ty_single_response.

    CLASS-METHODS select_clause
      RETURNING VALUE(rv_select) TYPE string.

    METHODS http_get
      IMPORTING iv_relative_uri TYPE string
      RETURNING VALUE(rv_body)  TYPE string
      RAISING   /eacm/cx_api_error.

    METHODS map_remote_to_local
      IMPORTING is_remote        TYPE ty_remote_item
      RETURNING VALUE(rs_result) TYPE ty_item.

    METHODS parse_v2_date
      IMPORTING iv_raw         TYPE string
      RETURNING VALUE(rv_date) TYPE d.

    METHODS parse_amount
      IMPORTING iv_raw           TYPE string
      RETURNING VALUE(rv_amount) TYPE ty_amount.

    "! Strips leading zeros — the A_OperationalAcctgDocItemCube view stores
    "! AccountingDocument and AccountingDocumentItem unpadded (e.g. "1" not "000001").
    "! This makes the facade accept both SAP-padded ("000001") and raw ("1") input.
    CLASS-METHODS strip_leading_zeros
      IMPORTING iv_raw           TYPE csequence
      RETURNING VALUE(rv_result) TYPE string.

    "/20.08.2026
    CLASS-DATA mo_http_client TYPE REF TO if_web_http_client.

    METHODS get_http_client
      RETURNING
        VALUE(ro_client) TYPE REF TO if_web_http_client
      RAISING
        cx_web_http_client_error.

    CLASS-METHODS close_http_client.
    "\20.08.2026
ENDCLASS.



CLASS /eacm/cl_api_acct_doc_read IMPLEMENTATION.


  METHOD constructor.

    mo_log = NEW /eacm/cl_api_log( mc_log_api_name ).
    mv_comm_scen = /eacm/cl_api_config=>value_of( mc_param_comm_scenario ).

    "/ RC20260723
    DATA lv_service_id TYPE if_com_management=>ty_cscn_outb_srv_id.
    lv_service_id = i_servide_id.
    IF lv_service_id IS INITIAL.
      lv_service_id = mc_service_id.
    ENDIF.
    "\ RC20260723

    TRY.
        mo_destination = cl_http_destination_provider=>create_by_comm_arrangement(
                           comm_scenario = mv_comm_scen
*                           service_id    = mc_service_id ). "RC20260723
                           service_id    = lv_service_id ). "RC20260723
      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_dest
            iv_context = |Cannot resolve destination for comm scenario { mv_comm_scen }|.
    ENDTRY.

  ENDMETHOD.


  METHOD select_clause.
    rv_select =
      `CompanyCode,FiscalYear,AccountingDocument,AccountingDocumentItem,` &&
      `GLAccount,DebitCreditCode,AmountInCompanyCodeCurrency,` &&
      `CompanyCodeCurrency,AmountInTransactionCurrency,TransactionCurrency,` &&
      `AccountingDocumentType,PostingDate,DocumentDate,ClearingDate,` &&
      `ClearingAccountingDocument,CostCenter,ProfitCenter,AssignmentReference,` &&
      `DocumentItemText,DocumentReferenceID,AccountingDocCreatedByUser,AccountingDocumentCreationDate,` &&
      `FinancialAccountType,DueCalculationBaseDate,PaymentTerms,Customer,` &&
      `SpecialGLCode,PostingKey,BusinessArea,CashDiscount1Days,CashDiscount2Days,` &&
      `NetPaymentDays,PaymentMethod,InvoiceReference,InvoiceReferenceFiscalYear,InvoiceItemReference,IsCleared`.
  ENDMETHOD.


  METHOD read_by_key.

    " A_OperationalAcctgDocItemCube is an analytical (#CUBE) view and does NOT
    " support compound-key direct addressing /Entity(key1='v1',key2='v2',...).
    " Use $filter on all 4 key fields + $top=1 instead.
    "
    " The cube stores AccountingDocument and AccountingDocumentItem without
    " leading zeros — normalize input so both "000001" and "1" work.

    DATA(lv_doc)  = strip_leading_zeros( iv_accounting_document ).
    DATA(lv_item) = strip_leading_zeros( iv_accounting_document_item ).

    DATA(lv_filter) =
         |CompanyCode eq '{ iv_company_code }' and |
      && |FiscalYear eq '{ iv_fiscal_year }' and |
      && |AccountingDocument eq '{ lv_doc }' and |
      && |AccountingDocumentItem eq '{ lv_item }'|.

    DATA(lv_uri) =
         |/A_OperationalAcctgDocItemCube?$filter={ lv_filter }|
      && |&$select={ select_clause( ) }&$top=1&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_by_key { iv_company_code }/{ iv_fiscal_year }/{ iv_accounting_document }/{ iv_accounting_document_item }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_collection_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    IF ls_response-d-results IS INITIAL.
      RAISE EXCEPTION TYPE /eacm/cx_api_error
        EXPORTING
          iv_context = |Item { iv_company_code }/{ iv_fiscal_year }/{ iv_accounting_document }/{ iv_accounting_document_item } not found|.
    ENDIF.

    READ TABLE ls_response-d-results INTO DATA(ls_first) INDEX 1.
    rs_result = map_remote_to_local( ls_first ).

    mo_log->write( iv_step = '99_DONE' iv_info = 'read_by_key ok' ).

  ENDMETHOD.


  METHOD read_document.

    DATA(lv_doc_n) = strip_leading_zeros( iv_accounting_document ).

    DATA(lv_filter) =
      |CompanyCode eq '{ iv_company_code }' and | &&
      |FiscalYear eq '{ iv_fiscal_year }' and | &&
      |AccountingDocument eq '{ lv_doc_n }'|.

    DATA(lv_uri) =
      |/A_OperationalAcctgDocItemCube?$filter={ lv_filter }| &&
      |&$select={ select_clause( ) }&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_document { iv_company_code }/{ iv_fiscal_year }/{ iv_accounting_document }| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_collection_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    LOOP AT ls_response-d-results ASSIGNING FIELD-SYMBOL(<r>).
      APPEND map_remote_to_local( <r> ) TO rt_result.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE' iv_info = |read_document ok ({ lines( rt_result ) } items)| ).

  ENDMETHOD.


  METHOD fetch_metadata.
    DATA(lv_uri) = `/$metadata`.
    mo_log->write( iv_step = '01_ENTRY' iv_info = 'fetch_metadata' ).

    TRY.
        DATA(lo_client)  = cl_web_http_client_manager=>create_by_http_destination( mo_destination ).
        DATA(lo_request) = lo_client->get_http_request( ).
        lo_request->set_uri_path( i_uri_path = lv_uri ).
        lo_request->set_header_field( i_name = 'Accept' i_value = 'application/xml' ).

        DATA(lo_response) = lo_client->execute( i_method = if_web_http_client=>get ).
        DATA(ls_status)   = lo_response->get_status( ).
        rv_xml            = lo_response->get_text( ).

        IF ls_status-code <> 200.
          RAISE EXCEPTION TYPE /eacm/cx_api_error
            EXPORTING
              iv_context      = |HTTP { ls_status-code } { ls_status-reason } on /$metadata|
              iv_http_status  = ls_status-code
              iv_body_excerpt = substring( val = rv_xml off = 0
                                           len = COND #( WHEN strlen( rv_xml ) > 500 THEN 500 ELSE strlen( rv_xml ) ) ).
        ENDIF.

      CATCH cx_web_http_client_error INTO DATA(lx_http).
        RAISE EXCEPTION TYPE /eacm/cx_api_error
          EXPORTING
            previous   = lx_http
            iv_context = `HTTP client error on /$metadata`.
    ENDTRY.

    mo_log->write( iv_step = '99_DONE' iv_info = |fetch_metadata ok ({ strlen( rv_xml ) } chars)| ).
  ENDMETHOD.


  METHOD http_get.

    TRY.
*        DATA(lo_client)  = cl_web_http_client_manager=>create_by_http_destination( mo_destination ).
        DATA(lo_client) = get_http_client( ).
        DATA(lo_request) = lo_client->get_http_request( ).
        lo_request->set_uri_path( i_uri_path = iv_relative_uri ).
        lo_request->set_header_field( i_name = 'Accept' i_value = 'application/json' ).

        DATA(lo_response) = lo_client->execute( i_method = if_web_http_client=>get ).
        DATA(ls_status)   = lo_response->get_status( ).
        rv_body           = lo_response->get_text( ).

        IF ls_status-code <> 200.
          RAISE EXCEPTION TYPE /eacm/cx_api_error
            EXPORTING
              iv_context      = |HTTP { ls_status-code } { ls_status-reason } on { iv_relative_uri }|
              iv_http_status  = ls_status-code
              iv_body_excerpt = substring( val = rv_body off = 0
                                           len = COND #( WHEN strlen( rv_body ) > 500 THEN 500 ELSE strlen( rv_body ) ) ).
        ENDIF.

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


  METHOD map_remote_to_local.
    rs_result = VALUE #(
      company_code              = is_remote-CompanyCode
      fiscal_year               = is_remote-FiscalYear
      accounting_document       = is_remote-AccountingDocument
      accounting_document_item  = is_remote-AccountingDocumentItem
      gl_account                = is_remote-GLAccount
      debit_credit_code         = is_remote-DebitCreditCode
      amount_in_company_curr    = parse_amount( is_remote-AmountInCompanyCodeCurrency )
      company_currency          = is_remote-CompanyCodeCurrency
      amount_in_trans_currency  = parse_amount( is_remote-AmountInTransactionCurrency )
      transaction_currency      = is_remote-TransactionCurrency
      document_type             = is_remote-AccountingDocumentType
      posting_date              = parse_v2_date( is_remote-PostingDate )
      document_date             = parse_v2_date( is_remote-DocumentDate )
      clearing_date             = parse_v2_date( is_remote-ClearingDate )
      clearing_document         = is_remote-ClearingAccountingDocument
      cost_center               = is_remote-CostCenter
      profit_center             = is_remote-ProfitCenter
      assignment_reference      = is_remote-AssignmentReference
      document_item_text        = is_remote-DocumentItemText
      document_reference_id     = is_remote-DocumentReferenceID
      accounting_doc_created_by = is_remote-AccountingDocCreatedByUser
      creation_date             = parse_v2_date( is_remote-AccountingDocumentCreationDate )
      financial_account_type    = is_remote-financialaccounttype
      due_calculation_base_date = parse_v2_date( is_remote-duecalculationbasedate )
      payment_terms             = is_remote-paymentterms
      customer                  = is_remote-customer
      is_cleared                = is_remote-iscleared
      special_gl_code           = is_remote-specialglcode
      cash_discount_1_days      = is_remote-cashdiscount1days
      cash_discount_2_days      = is_remote-cashdiscount2days
      net_payment_days          = is_remote-netpaymentdays
      payment_method            = is_remote-paymentmethod
      invoice_reference         = is_remote-invoicereference
      invoice_reference_fiscal_year = is_remote-invoicereferencefiscalyear
      invoice_item_reference    = is_remote-invoiceitemreference
      business_area             = is_remote-businessarea
      ).
  ENDMETHOD.


  METHOD parse_v2_date.
    CLEAR rv_date.
    IF iv_raw IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_str) = iv_raw.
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


  METHOD strip_leading_zeros.
    rv_result = iv_raw.
    SHIFT rv_result LEFT DELETING LEADING '0'.
    " '0' alone stays as '0' (empty after shift) — preserve at least one zero
    IF rv_result IS INITIAL AND iv_raw IS NOT INITIAL.
      rv_result = '0'.
    ENDIF.
  ENDMETHOD.


  METHOD parse_amount.
    CLEAR rv_amount.
    IF iv_raw IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        rv_amount = CONV decfloat34( iv_raw ).
      CATCH cx_root.
        CLEAR rv_amount.
    ENDTRY.
  ENDMETHOD.


  METHOD read_document_map.

    DATA(lv_doc_n) = strip_leading_zeros( iv_sender_accounting_document ).
*
*    DATA(lv_filter) =
*      |SenderLogicalSystem='{ iv_sender_logical_system }',| &&
*      |SenderCompanyCode='{ iv_sender_company_code }',| &&
*      |SenderAccountingDocument='{ lv_doc_n }',| &&
*      |SenderFiscalYear='{ iv_sender_fiscal_year }'|.
*
*    DATA(lv_uri) = |/CentralFinanceDocumentMapping({ lv_filter })|.

    DATA(lv_filter) =
        |SenderCompanyCode eq '{ iv_sender_company_code }' and | &&
        |SenderAccountingDocument eq '{ lv_doc_n }' and | &&
        |SenderFiscalYear eq '{ iv_sender_fiscal_year }'|.

    DATA(lv_select) =
        'CompanyCode,' &&
        'AccountingDocument,' &&
        'FiscalYear,' &&
        'AccountingDocumentType,' &&
        'PostingDate,' &&
        'DocumentDate'.

    DATA(lv_uri) =
         |/CentralFinanceDocumentMapping?$filter={ lv_filter }| &&
         |&$select={ lv_select }&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_document_map { iv_sender_company_code }/{ iv_sender_fiscal_year }/{ iv_sender_accounting_document }| ).

    TRY.
        DATA(lv_body) = http_get( lv_uri ).
      CATCH /eacm/cx_api_error INTO DATA(lo_cx_api).
        "handle exception
        DATA(msg) = lo_cx_api->get_text( ).
        RETURN.
    ENDTRY.

    TYPES tt_document_map TYPE STANDARD TABLE OF ty_document_map WITH NON-UNIQUE DEFAULT KEY.
    TYPES BEGIN OF ty_result.
    TYPES value TYPE tt_document_map.
    TYPES END OF ty_result.
    DATA ls_result TYPE ty_result.

    DATA ls_response TYPE ty_collection_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING  data = ls_result ).

    IF ls_result-value[] IS NOT INITIAL.
      rs_result = CORRESPONDING #( ls_result-value[ 1 ] ).
    ENDIF.

    mo_log->write( iv_step = '99_DONE' iv_info = 'read_document_map ok' ).

  ENDMETHOD.


  METHOD read_by_custom_filter.

    DATA(lv_uri) =
      |/A_OperationalAcctgDocItemCube?$filter={ iv_filter }| &&
      |&$select={ select_clause( ) }&$format=json|.

    mo_log->write( iv_step = '01_ENTRY' iv_info = |read_by_filter| ).

    DATA(lv_body) = http_get( lv_uri ).

    DATA ls_response TYPE ty_collection_response.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = ls_response ).

    LOOP AT ls_response-d-results ASSIGNING FIELD-SYMBOL(<r>).
      APPEND map_remote_to_local( <r> ) TO rt_result.
    ENDLOOP.

    mo_log->write( iv_step = '99_DONE' iv_info = |read_document ok ({ lines( rt_result ) } items)| ).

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

  METHOD get_http_client.
    IF mo_http_client IS NOT BOUND.
      mo_http_client =
        cl_web_http_client_manager=>create_by_http_destination(
          mo_destination
        ).
    ENDIF.

    ro_client = mo_http_client.
  ENDMETHOD.

  METHOD close.
    close_http_client( ).
  ENDMETHOD.

ENDCLASS.
