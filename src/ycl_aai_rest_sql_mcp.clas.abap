CLASS ycl_aai_rest_sql_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

    METHODS yif_aai_rest_resource~delete REDEFINITION.

    METHODS constructor.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " Whitelist, authorization, validation and escaping are handled there
    DATA _o_sql_executor TYPE REF TO ycl_aai_fc_sql_executor.

    METHODS _set_response
      IMPORTING
        i_o_response   TYPE REF TO if_http_response
        i_result       TYPE ycl_aai_fc_sql_executor=>ty_result
        i_content_type TYPE string DEFAULT 'text/plain'.

ENDCLASS.



CLASS ycl_aai_rest_sql_mcp IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).

    me->_o_sql_executor = NEW #( 'YAAI_MCP_SQL' ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~create.

    me->_set_response(
      i_o_response = i_o_response
      i_result     = me->_o_sql_executor->insert(
                       i_table  = i_o_request->get_form_field( name = 'table' )
                       i_values = i_o_request->get_cdata( ) )
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    me->_set_response(
      i_o_response   = i_o_response
      i_content_type = 'application/json'
      i_result       = me->_o_sql_executor->query(
                         i_table      = i_o_request->get_form_field( name = 'table' )
                         i_fieldlist  = i_o_request->get_form_field( name = 'fieldlist' )
                         i_conditions = i_o_request->get_form_field( name = 'where' )
                         i_max_rows   = i_o_request->get_form_field( name = 'max_rows' ) )
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    me->_set_response(
      i_o_response = i_o_response
      i_result     = me->_o_sql_executor->update(
                       i_table      = i_o_request->get_form_field( name = 'table' )
                       i_values     = i_o_request->get_form_field( name = 'values' )
                       i_conditions = i_o_request->get_form_field( name = 'where' ) )
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~delete.

    me->_set_response(
      i_o_response = i_o_response
      i_result     = me->_o_sql_executor->delete(
                       i_table      = i_o_request->get_form_field( name = 'table' )
                       i_conditions = i_o_request->get_form_field( name = 'where' ) )
    ).

  ENDMETHOD.

  METHOD _set_response.

    IF i_result-status <> ycl_aai_fc_sql_executor=>mc_status_ok.
      i_o_response->set_status( code = i_result-status reason = i_result-text ).
      RETURN.
    ENDIF.

    i_o_response->set_content_type( content_type = i_content_type ).

    i_o_response->set_cdata( data = i_result-text ).

  ENDMETHOD.

ENDCLASS.

