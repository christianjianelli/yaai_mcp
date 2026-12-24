CLASS ycl_aai_rest_atc_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "The values are strings, so that invalid values are refused instead of truncated
    TYPES: BEGIN OF ty_request_s,
             transport_request TYPE string,
             check_variant     TYPE string,
           END OF ty_request_s.

    "Executes an ATC check
    METHODS yif_aai_rest_resource~create REDEFINITION.

    "Returns the results of the latest ATC check
    METHODS yif_aai_rest_resource~read REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_max_length_request TYPE i VALUE 20,
               mc_max_length_variant TYPE i VALUE 30.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _check_length
      IMPORTING
                i_name         TYPE string
                i_value        TYPE string
                i_max_length   TYPE i
      RETURNING VALUE(r_error) TYPE string.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _set_response
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_response   TYPE string.

ENDCLASS.



CLASS ycl_aai_rest_atc_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

    DATA ls_request TYPE ty_request_s.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(l_body) = i_o_request->get_cdata( ).

    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = l_body
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING
        data        = ls_request
    ).

    IF ls_request IS INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = `Empty or invalid payload received` ).

      RETURN.

    ENDIF.

    ls_request-transport_request = condense( ls_request-transport_request ).
    ls_request-check_variant = condense( ls_request-check_variant ).

    DATA(l_response) = me->_check_length( i_name       = `transport request`
                                          i_value      = ls_request-transport_request
                                          i_max_length = mc_max_length_request ).

    IF l_response IS INITIAL.
      l_response = me->_check_length( i_name       = `check variant`
                                      i_value      = ls_request-check_variant
                                      i_max_length = mc_max_length_variant ).
    ENDIF.

    IF l_response IS INITIAL.
      l_response = NEW ycl_aai_fc_atc_tools( )->run( i_transport_request = CONV #( ls_request-transport_request )
                                                     i_check_variant     = CONV #( ls_request-check_variant ) ).
    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(l_transport_request) = condense( i_o_request->get_form_field( name = 'transport_request' ) ).

    DATA(l_response) = me->_check_length( i_name       = `transport request`
                                          i_value      = l_transport_request
                                          i_max_length = mc_max_length_request ).

    IF l_response IS INITIAL.
      l_response = NEW ycl_aai_fc_atc_tools( )->get_results( i_transport_request = CONV #( l_transport_request ) ).
    ENDIF.

    me->_set_response( i_o_response = i_o_response
                       i_response   = l_response ).

  ENDMETHOD.

  METHOD _get_action.

    DATA lt_path_info TYPE string_table.

    CLEAR r_action.

    DATA(l_path_info) = i_o_request->get_header_field( name = '~path_info' ).

    SHIFT l_path_info LEFT BY 1 PLACES.

    SPLIT l_path_info AT '/' INTO TABLE lt_path_info.

    IF lines( lt_path_info ) > 1.

      "The second URL parameter is expected to be the action identifier
      r_action = to_upper( lt_path_info[ 2 ] ).

    ENDIF.

  ENDMETHOD.

  METHOD _check_length.

    CLEAR r_error.

    IF strlen( i_value ) > i_max_length.
      r_error = |The { i_name } { i_value } is too long ({ strlen( i_value ) } characters). Maximum: { i_max_length } characters.|.
    ENDIF.

  ENDMETHOD.

  METHOD _set_bad_request.

    i_o_response->set_status(
      EXPORTING
        code   = '400'
        reason = i_reason
    ).

  ENDMETHOD.

  METHOD _set_response.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = i_response
    ).

  ENDMETHOD.

ENDCLASS.

