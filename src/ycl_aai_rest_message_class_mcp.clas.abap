CLASS ycl_aai_rest_message_class_mcp DEFINITION INHERITING FROM ycl_aai_rest_base
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "Name and description are strings, so that values that are too long are refused instead of truncated
    TYPES: BEGIN OF ty_request_create_s,
             name              TYPE string,
             short_description TYPE string,
             package           TYPE packname,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_create_s,

           BEGIN OF ty_request_update_s,
             name              TYPE string,
             short_description TYPE string,
             transport_request TYPE yde_aai_fc_transport_request,
           END OF ty_request_update_s.

    METHODS yif_aai_rest_resource~create REDEFINITION.

    METHODS yif_aai_rest_resource~read REDEFINITION.

    METHODS yif_aai_rest_resource~update REDEFINITION.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_max_length_name        TYPE i VALUE 20,
               mc_max_length_description TYPE i VALUE 60.

    METHODS _get_action
      IMPORTING
                i_o_request     TYPE REF TO if_http_request
      RETURNING VALUE(r_action) TYPE string.

    METHODS _set_bad_request
      IMPORTING
        i_o_response TYPE REF TO if_http_response
        i_reason     TYPE string.

    METHODS _check_lengths
      IMPORTING
                i_name          TYPE string
                i_description   TYPE string OPTIONAL
      RETURNING VALUE(r_error) TYPE string.

ENDCLASS.



CLASS ycl_aai_rest_message_class_mcp IMPLEMENTATION.

  METHOD yif_aai_rest_resource~create.

    DATA ls_request TYPE ty_request_create_s.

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

    DATA(l_response) = me->_check_lengths( i_name        = ls_request-name
                                           i_description = ls_request-short_description ).

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_message_class_tools( )->create( i_message_class     = CONV #( condense( ls_request-name ) )
                                                                  i_description       = CONV #( ls_request-short_description )
                                                                  i_package           = ls_request-package
                                                                  i_transport_request = ls_request-transport_request ).

    ENDIF.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~read.

    DATA(l_action) = me->_get_action( i_o_request ).

    IF l_action IS NOT INITIAL.

      me->_set_bad_request( i_o_response = i_o_response
                            i_reason     = |Unknown action { l_action }| ).

      RETURN.

    ENDIF.

    DATA(l_name) = to_upper( condense( i_o_request->get_form_field( name = 'name' ) ) ).

    DATA(l_package) = to_upper( condense( i_o_request->get_form_field( name = 'package' ) ) ).

    DATA(l_description) = i_o_request->get_form_field( name = 'description' ).

    DATA(l_response) = me->_check_lengths( i_name        = l_name
                                           i_description = l_description ).

    IF l_response IS INITIAL.

      IF l_package IS INITIAL.

        l_response = NEW ycl_aai_fc_message_class_tools( )->read( i_message_class = CONV #( l_name ) ).

      ELSE.

        l_response = NEW ycl_aai_fc_message_class_tools( )->search( i_package = CONV #( l_package )
                                                                    i_message_class = CONV #( l_name )
                                                                    i_short_description = CONV #( l_description ) ).

      ENDIF.

    ENDIF.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

  ENDMETHOD.

  METHOD yif_aai_rest_resource~update.

    DATA ls_request TYPE ty_request_update_s.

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

    DATA(l_response) = me->_check_lengths( i_name        = ls_request-name
                                           i_description = ls_request-short_description ).

    IF l_response IS INITIAL.

      l_response = NEW ycl_aai_fc_message_class_tools( )->update( i_message_class     = CONV #( condense( ls_request-name ) )
                                                                  i_description       = CONV #( ls_request-short_description )
                                                                  i_transport_request = ls_request-transport_request ).

    ENDIF.

    i_o_response->set_content_type( content_type = 'text/plain' ).

    i_o_response->set_cdata(
      EXPORTING
        data = l_response
    ).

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

  METHOD _set_bad_request.

    i_o_response->set_status(
      EXPORTING
        code   = '400'
        reason = i_reason
    ).

  ENDMETHOD.

  METHOD _check_lengths.

    CLEAR r_error.

    IF strlen( condense( i_name ) ) > mc_max_length_name.
      r_error = |The message class name { condense( i_name ) } is too long. Maximum: { mc_max_length_name } characters.|.
      RETURN.
    ENDIF.

    IF strlen( i_description ) > mc_max_length_description.
      r_error = |The description is too long ({ strlen( i_description ) } characters). Maximum: { mc_max_length_description } characters.|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
