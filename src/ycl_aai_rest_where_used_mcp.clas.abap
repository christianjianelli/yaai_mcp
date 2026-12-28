CLASS ycl_aai_rest_where_used_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "Returns the usages of an object
    METHODS yif_aai_rest_resource~read REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    METHODS _search
      IMPORTING
                i_o_request       TYPE REF TO if_http_request
      RETURNING VALUE(r_response) TYPE string.

ENDCLASS.



CLASS ycl_aai_rest_where_used_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~read.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = me->_search( i_o_request )
    ).

  ENDMETHOD.

  METHOD _search.

    DATA l_max_results TYPE i.

    DATA(l_max_results_text) = condense( i_o_request->get_form_field( name = 'max_results' ) ).

    IF l_max_results_text IS INITIAL.

      l_max_results = ycl_aai_fc_where_used_tools=>mc_default_max_results.

    ELSEIF l_max_results_text CO '0123456789' AND l_max_results_text CN '0' AND strlen( l_max_results_text ) <= 5.

      l_max_results = l_max_results_text.

    ELSE.

      r_response = |The maximum number of results { l_max_results_text } is invalid. Use a number from 1 to { ycl_aai_fc_where_used_tools=>mc_max_results }.|.

      RETURN.

    ENDIF.

    r_response = NEW ycl_aai_fc_where_used_tools( )->search(
      i_object_type         = i_o_request->get_form_field( name = 'object_type' )
      i_object_name         = i_o_request->get_form_field( name = 'object_name' )
      i_component           = i_o_request->get_form_field( name = 'component' )
      i_max_results         = l_max_results
      i_without_source_code = xsdbool( to_lower( i_o_request->get_form_field( name = 'source_code' ) ) = 'false' ) ).

  ENDMETHOD.

ENDCLASS.
